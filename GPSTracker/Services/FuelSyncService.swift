import Foundation
import Network
import Observation
import SwiftData

/// Abgleich von Fahrzeugen und Tankvorgängen mit dem Positions-Tracking-Viewer (`POST /api/v1/sync`,
/// siehe docs/server-schnittstelle.md). Ist der Abgleich ausgeschaltet, arbeitet alles nur lokal.
///
/// Ablauf: lokal geänderte Einträge (`dirty`) und lokale Löschungen (`deletedAt`) senden, die Antwort enthält alles,
/// was sich seit dem letzten Abgleich auf dem Server geändert hat. Konflikte: die zuletzt bearbeitete Fassung gewinnt.
@Observable
final class FuelSyncService {
    private(set) var isSyncing = false
    private(set) var lastError: String?
    /// Anzahl lokal geänderter, noch nicht abgeglichener Einträge.
    private(set) var pendingCount = 0

    @ObservationIgnored private let context: ModelContext
    @ObservationIgnored private let settings: SettingsStore
    @ObservationIgnored private let monitor = NWPathMonitor()
    @ObservationIgnored private var debounceTask: Task<Void, Never>?
    @ObservationIgnored private var online = true

    init(context: ModelContext, settings: SettingsStore) {
        self.context = context
        self.settings = settings
        refreshPending()
        // Sobald wieder Netz da ist: offene Änderungen abgleichen.
        monitor.pathUpdateHandler = { [weak self] path in
            let ok = path.status == .satisfied
            Task { @MainActor [weak self] in
                guard let self else { return }
                let cameBack = ok && !self.online
                self.online = ok
                if cameBack && self.pendingCount > 0 { await self.sync() }
            }
        }
        monitor.start(queue: DispatchQueue(label: "fuel-sync-netz"))
    }

    /// Ausgewähltes Serverziel, falls der Abgleich eingeschaltet ist und das Ziel eine Adresse hat.
    var target: ServerTarget? {
        guard settings.fuelSyncEnabled, let t = settings.target(settings.fuelSyncTarget), t.hasValidURL else { return nil }
        return t
    }

    func refreshPending() {
        let v = (try? context.fetchCount(FetchDescriptor<Vehicle>(predicate: #Predicate { $0.dirty }))) ?? 0
        let f = (try? context.fetchCount(FetchDescriptor<FuelEntry>(predicate: #Predicate { $0.dirty }))) ?? 0
        pendingCount = v + f
    }

    /// Nach einer lokalen Änderung: kurz bündeln, dann abgleichen.
    func changed() {
        refreshPending()
        guard target != nil else { return }
        debounceTask?.cancel()
        debounceTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(2))
            guard !Task.isCancelled else { return }
            await self?.sync()
        }
    }

    /// Nach Wechsel des Serverziels oder Einschalten: beim nächsten Abgleich alles neu holen und alles senden.
    func resetCursor() {
        settings.fuelSyncSince = nil
        for v in (try? context.fetch(FetchDescriptor<Vehicle>())) ?? [] { v.dirty = true }
        for e in (try? context.fetch(FetchDescriptor<FuelEntry>())) ?? [] { e.dirty = true }
        try? context.save()
        refreshPending()
    }

    /// Abgleich jetzt. `false`, wenn ausgeschaltet, kein Ziel oder ein Fehler auftrat.
    @discardableResult
    func sync() async -> Bool {
        guard let target, !isSyncing else { return false }
        guard let config = settings.serverConfig(for: target) else { return false }
        isSyncing = true
        defer { isSyncing = false; refreshPending() }

        // 1. Zu sendende Einträge (mit Stand, damit während des Abgleichs Bearbeitetes nicht verloren geht)
        let vehicles = (try? context.fetch(FetchDescriptor<Vehicle>(predicate: #Predicate { $0.dirty }))) ?? []
        let entries = (try? context.fetch(FetchDescriptor<FuelEntry>(predicate: #Predicate { $0.dirty }))) ?? []
        let sentVehicles = Dictionary(uniqueKeysWithValues: vehicles.map { ($0.uid, $0.updatedAt) })
        let sentEntries = Dictionary(uniqueKeysWithValues: entries.map { ($0.uid, $0.updatedAt) })
        var deleted: [SyncDTO.Deleted] = []
        deleted += vehicles.compactMap { v in v.deletedAt.map { .init(kind: "vehicle", uid: v.uid, deleted_at: $0) } }
        deleted += entries.compactMap { e in e.deletedAt.map { .init(kind: "fuel", uid: e.uid, deleted_at: $0) } }
        let request = SyncDTO.Request(
            since: settings.fuelSyncSince,
            vehicles: vehicles.filter { $0.deletedAt == nil }.map(SyncDTO.Vehicle.init),
            fuel: entries.filter { $0.deletedAt == nil }.map(SyncDTO.Fuel.init),
            deleted: deleted)

        // 2. Senden
        let response: SyncDTO.Response
        do {
            response = try await Self.post(request, to: Self.syncURL(from: config.url), config: config)
        } catch {
            lastError = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
            return false
        }

        // 3. Gesendetes als erledigt markieren (außer es wurde inzwischen erneut bearbeitet); Gelöschtes entfernen
        let rejected = Set(response.rejected.map(\.uid))
        for v in vehicles where sentVehicles[v.uid] == v.updatedAt && !rejected.contains(v.uid) {
            if v.deletedAt != nil { context.delete(v) } else { v.dirty = false }
        }
        for e in entries where sentEntries[e.uid] == e.updatedAt && !rejected.contains(e.uid) {
            if e.deletedAt != nil { context.delete(e) } else { e.dirty = false }
        }

        // 4. Änderungen vom Server übernehmen (neuere Bearbeitung gewinnt)
        for dto in response.vehicles {
            let uid = dto.uid
            let local = try? context.fetch(FetchDescriptor<Vehicle>(predicate: #Predicate { $0.uid == uid })).first
            if let local {
                if local.dirty && local.updatedAt > dto.updated_at { continue }
                local.apply(dto.record)
                local.deletedAt = nil
                local.dirty = false
            } else {
                context.insert(Vehicle(record: dto.record))
            }
        }
        for dto in response.fuel {
            let uid = dto.uid
            let local = try? context.fetch(FetchDescriptor<FuelEntry>(predicate: #Predicate { $0.uid == uid })).first
            if let local {
                if local.dirty && local.updatedAt > dto.updated_at { continue }
                local.apply(dto.record, extrasKnown: dto.extrasKnown)
                local.deletedAt = nil
                // Server ohne Nebenkosten (vor Viewer 0.23.0): lokale Nebenkosten später erneut senden
                local.dirty = !dto.extrasKnown && !local.extras.isEmpty
            } else {
                context.insert(FuelEntry(record: dto.record))
            }
        }
        for d in response.deleted {
            let uid = d.uid
            if d.kind == "vehicle",
               let local = try? context.fetch(FetchDescriptor<Vehicle>(predicate: #Predicate { $0.uid == uid })).first,
               !(local.dirty && local.deletedAt == nil && local.updatedAt > d.deleted_at) {
                context.delete(local)
            }
            if d.kind == "fuel",
               let local = try? context.fetch(FetchDescriptor<FuelEntry>(predicate: #Predicate { $0.uid == uid })).first,
               !(local.dirty && local.deletedAt == nil && local.updatedAt > d.deleted_at) {
                context.delete(local)
            }
        }
        do {
            try context.save()
        } catch {
            lastError = "Speichern nach dem Abgleich fehlgeschlagen: \(error.localizedDescription)"
            return false
        }
        settings.fuelSyncSince = response.server_time
        settings.lastFuelSyncAt = .now
        lastError = response.rejected.isEmpty ? nil
            : "Vom Server abgelehnt: " + response.rejected.map(\.reason).joined(separator: ", ")
        return response.rejected.isEmpty
    }

    /// Abgleich-Adresse aus der Übertragungs-Adresse des Ziels: …/api/v1/ingest → …/api/v1/sync.
    nonisolated static func syncURL(from ingest: URL) -> URL {
        if ingest.lastPathComponent == "ingest" {
            return ingest.deletingLastPathComponent().appending(path: "sync")
        }
        var c = URLComponents(url: ingest, resolvingAgainstBaseURL: false) ?? URLComponents()
        c.path = "/api/v1/sync"
        c.query = nil
        return c.url ?? ingest
    }

    private static func post(_ body: SyncDTO.Request, to url: URL, config: ServerConfig) async throws -> SyncDTO.Response {
        var request = URLRequest(url: url, timeoutInterval: 30)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        if !config.account.isEmpty {
            let token = Data("\(config.account):\(config.password)".utf8).base64EncodedString()
            request.setValue("Basic \(token)", forHTTPHeaderField: "Authorization")
        }
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        request.httpBody = try encoder.encode(body)
        let data: Data, response: URLResponse
        do {
            (data, response) = try await URLSession.shared.data(for: request)
        } catch let error as URLError where error.code == .appTransportSecurityRequiresSecureConnection {
            throw UploadError.insecureHTTP(url.host() ?? url.absoluteString)
        }
        guard let http = response as? HTTPURLResponse else { throw UploadError.invalidResponse }
        guard (200..<300).contains(http.statusCode) else {
            // Meldung des Servers anzeigen, wenn vorhanden ({"detail": "…"})
            if let detail = (try? JSONSerialization.jsonObject(with: data) as? [String: Any])?["detail"] as? String {
                throw SyncError.server(http.statusCode, detail)
            }
            throw UploadError.http(http.statusCode)
        }
        return try SyncDTO.decoder.decode(SyncDTO.Response.self, from: data)
    }
}

nonisolated enum SyncError: LocalizedError {
    case server(Int, String)
    var errorDescription: String? {
        switch self {
        case .server(let status, let detail): "Server (HTTP \(status)): \(detail)"
        }
    }
}

/// Übertragungsformat des Abgleichs (Feldnamen wie beim Server).
nonisolated enum SyncDTO {
    struct Request: Encodable, Sendable {
        let since: String?
        let vehicles: [Vehicle]
        let fuel: [Fuel]
        let deleted: [Deleted]
    }

    struct Vehicle: Codable, Sendable {
        let uid: UUID
        let name: String
        let plate: String?
        let kind: String
        let fuel: String?
        let active: Bool
        let note: String?
        let updated_at: Date

        init(_ v: GPSTracker.Vehicle) {
            uid = v.uid
            name = v.name
            plate = v.plate.isEmpty ? nil : v.plate
            kind = v.kind
            fuel = v.fuel.isEmpty ? nil : v.fuel
            active = v.active
            note = v.note
            updated_at = v.updatedAt
        }

        var record: VehicleRecord {
            VehicleRecord(uid: uid, name: name, plate: plate ?? "", fuel: fuel ?? "", kind: kind, active: active,
                          note: note, updatedAt: updated_at, dirty: false)
        }
    }

    struct Fuel: Codable, Sendable {
        let uid: UUID
        let vehicle_uid: UUID
        let ts: Date
        let amount: Double
        let unit: String
        let price_total: Double?
        let odometer_km: Double?
        let full_tank: Bool
        let note: String?
        let wash_cost: Double?
        let washer_fluid_cost: Double?
        let other_cost: Double?
        let other_note: String?
        let updated_at: Date
        /// Kennt der Server die Nebenkosten (Viewer ab 0.23.0)? Sonst bleiben die lokalen erhalten.
        let extrasKnown: Bool

        private enum CodingKeys: String, CodingKey {
            case uid, vehicle_uid, ts, amount, unit, price_total, odometer_km, full_tank, note
            case wash_cost, washer_fluid_cost, other_cost, other_note, updated_at
        }

        init(from decoder: any Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            uid = try c.decode(UUID.self, forKey: .uid)
            vehicle_uid = try c.decode(UUID.self, forKey: .vehicle_uid)
            ts = try c.decode(Date.self, forKey: .ts)
            amount = try c.decode(Double.self, forKey: .amount)
            unit = try c.decode(String.self, forKey: .unit)
            price_total = try c.decodeIfPresent(Double.self, forKey: .price_total)
            odometer_km = try c.decodeIfPresent(Double.self, forKey: .odometer_km)
            full_tank = try c.decode(Bool.self, forKey: .full_tank)
            note = try c.decodeIfPresent(String.self, forKey: .note)
            wash_cost = try c.decodeIfPresent(Double.self, forKey: .wash_cost)
            washer_fluid_cost = try c.decodeIfPresent(Double.self, forKey: .washer_fluid_cost)
            other_cost = try c.decodeIfPresent(Double.self, forKey: .other_cost)
            other_note = try c.decodeIfPresent(String.self, forKey: .other_note)
            updated_at = try c.decode(Date.self, forKey: .updated_at)
            extrasKnown = c.contains(.wash_cost)
        }

        init(_ e: FuelEntry) {
            uid = e.uid
            vehicle_uid = e.vehicleUID
            ts = e.date
            amount = e.amount
            unit = e.unit
            price_total = e.priceTotal
            odometer_km = e.odometerKm
            full_tank = e.fullTank
            note = e.note
            wash_cost = e.washCost
            washer_fluid_cost = e.washerFluidCost
            other_cost = e.otherCost
            other_note = e.otherNote
            updated_at = e.updatedAt
            extrasKnown = true
        }

        var record: FuelEntryRecord {
            FuelEntryRecord(uid: uid, vehicleUID: vehicle_uid, date: ts, amount: amount, unit: unit,
                            priceTotal: price_total, odometerKm: odometer_km, fullTank: full_tank, note: note,
                            updatedAt: updated_at, dirty: false, washCost: wash_cost,
                            washerFluidCost: washer_fluid_cost, otherCost: other_cost, otherNote: other_note)
        }
    }

    struct Deleted: Codable, Sendable {
        let kind: String
        let uid: UUID
        let deleted_at: Date
    }

    struct Rejected: Decodable, Sendable {
        let kind: String
        let uid: UUID
        let reason: String
    }

    struct Response: Decodable, Sendable {
        let server_time: String
        let vehicles: [Vehicle]
        let fuel: [Fuel]
        let deleted: [Deleted]
        let rejected: [Rejected]
    }

    /// Der Server liefert Zeiten mit Mikrosekunden und Zeitzone („2026-12-05T10:03:12.456789+00:00“).
    static let decoder: JSONDecoder = {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .custom { decoder in
            let text = try decoder.singleValueContainer().decode(String.self)
            if let date = parseISO(text) { return date }
            throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath,
                                                    debugDescription: "Zeitangabe nicht lesbar: \(text)"))
        }
        return d
    }()

    static func parseISO(_ text: String) -> Date? {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let d = f.date(from: text) { return d }
        f.formatOptions = [.withInternetDateTime]
        if let d = f.date(from: text) { return d }
        // Mikrosekunden (6 Stellen) auf Millisekunden kürzen, das versteht ISO8601DateFormatter
        if let dot = text.firstIndex(of: "."), let zone = text[dot...].firstIndex(where: { $0 == "+" || $0 == "-" || $0 == "Z" }) {
            let frac = text[text.index(after: dot)..<zone].prefix(3)
            f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
            return f.date(from: String(text[..<dot]) + "." + frac + String(text[zone...]))
        }
        return nil
    }
}
