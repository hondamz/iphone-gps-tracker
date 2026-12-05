import Foundation
import Observation
import SwiftData

/// Inhalt einer Backup-Datei (JSON).
nonisolated struct BackupFile: Codable, Sendable {
    var formatVersion = 3
    var createdAt: Date
    var appVersion: String
    var settings: SettingsSnapshot
    var points: [TrackPointRecord]
    /// Fahrzeuge und Tankvorgänge (seit Format 3 / App 0.12.0; fehlen in älteren Backups).
    var vehicles: [VehicleRecord]?
    var fuelEntries: [FuelEntryRecord]?
}

/// Sichert Einstellungen und GPS-Daten in einen frei wählbaren Ordner (Dateien-App:
/// iCloud Drive, lokal, SMB-Server, …) und stellt sie wieder her.
@Observable
final class BackupService {
    private(set) var isWorking = false
    private(set) var lastMessage: String?
    private(set) var lastError: String?
    /// Fortschritt eines laufenden Backups oder einer Wiederherstellung (`nil` = keins).
    private(set) var progress: BackupProgress?

    @ObservationIgnored private let context: ModelContext
    @ObservationIgnored private let settings: SettingsStore

    init(context: ModelContext, settings: SettingsStore) {
        self.context = context
        self.settings = settings
    }

    /// Merkt sich den gewählten Ordner als Security-Scoped Bookmark.
    func setFolder(_ url: URL) {
        let accessing = url.startAccessingSecurityScopedResource()
        defer { if accessing { url.stopAccessingSecurityScopedResource() } }
        do {
            settings.backupFolderBookmark = try url.bookmarkData()
            settings.backupFolderName = url.lastPathComponent
            lastError = nil
        } catch {
            lastError = "Ordner konnte nicht gemerkt werden: \(error.localizedDescription)"
        }
    }

    /// Erstellt ein Backup. Punkte lesen (eigener Hintergrund-Kontext), JSON kodieren und Datei schreiben laufen
    /// im Hintergrund; die Oberfläche zeigt währenddessen `progress`.
    func createBackup() async {
        guard progress == nil else { return }
        guard let bookmark = settings.backupFolderBookmark else {
            lastError = "Bitte zuerst ein Speicherziel wählen."
            return
        }
        isWorking = true
        progress = BackupProgress(operation: .create, phase: .reading)
        defer {
            isWorking = false
            progress = nil
        }
        let started = Date.now
        do {
            var stale = false
            let folder = try URL(resolvingBookmarkData: bookmark, bookmarkDataIsStale: &stale)
            let accessing = folder.startAccessingSecurityScopedResource()
            defer { if accessing { folder.stopAccessingSecurityScopedResource() } }
            if stale { settings.backupFolderBookmark = try? folder.bookmarkData() }

            // Fahrzeuge und Tankvorgänge sind wenige – direkt im Hauptkontext
            let vehicles = try context.fetch(FetchDescriptor<Vehicle>(predicate: Vehicle.visible))
                .map(VehicleRecord.init)
            let fuel = try context.fetch(FetchDescriptor<FuelEntry>(predicate: FuelEntry.visible,
                                                                     sortBy: [SortDescriptor(\.date)]))
                .map(FuelEntryRecord.init)
            let snapshot = settings.snapshot

            let exporter = PointExporter(modelContainer: context.container)
            let points = try await exporter.allRecords { [weak self] done, total in
                Task { @MainActor in
                    guard let self, self.progress?.operation == .create else { return }
                    self.progress = BackupProgress(operation: .create, phase: .points, done: done, total: total)
                }
            }

            progress = BackupProgress(operation: .create, phase: .writing)
            let backup = BackupFile(createdAt: .now, appVersion: AppInfo.fullVersion, settings: snapshot,
                                    points: points, vehicles: vehicles, fuelEntries: fuel)
            let file = folder.appending(path: "GPSTracker-Backup-\(Self.fileStamp.string(from: .now)).json")
            try await Task.detached(priority: .userInitiated) {
                let encoder = JSONEncoder()
                encoder.dateEncodingStrategy = .iso8601
                encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
                try encoder.encode(backup).write(to: file)
            }.value

            settings.lastBackupAt = .now
            let seconds = Date.now.timeIntervalSince(started)
            lastMessage = "\(points.count) Punkte, \(vehicles.count) Fahrzeuge und \(fuel.count) Tankvorgänge gesichert in "
                + "\(file.lastPathComponent) – in \(seconds.formatted(.number.precision(.fractionLength(1)))) s"
            lastError = nil
        } catch {
            lastError = "Backup fehlgeschlagen: \(error.localizedDescription)"
        }
    }

    /// Spielt ein Backup ein. Datei lesen und Punkte einfügen laufen im Hintergrund, die Oberfläche bleibt bedienbar
    /// und zeigt `progress`. Punkte, deren ID schon vorhanden ist, bleiben unverändert (lokaler Stand gilt).
    func restore(from url: URL, includeSettings: Bool) async {
        guard progress == nil else { return }
        isWorking = true
        progress = BackupProgress(operation: .restore, phase: .reading)
        defer {
            isWorking = false
            progress = nil
        }
        let started = Date.now
        let accessing = url.startAccessingSecurityScopedResource()
        defer { if accessing { url.stopAccessingSecurityScopedResource() } }
        do {
            let backup = try await Task.detached(priority: .userInitiated) {
                let decoder = JSONDecoder()
                decoder.dateDecodingStrategy = .iso8601
                return try decoder.decode(BackupFile.self, from: Data(contentsOf: url))
            }.value

            let total = backup.points.count
            progress = BackupProgress(operation: .restore, phase: .points, done: 0, total: total)
            let importer = PointImporter(modelContainer: context.container)
            let inserted = try await importer.insertMissing(backup.points) { [weak self] done in
                Task { @MainActor in self?.progress?.done = done }
            }

            progress = BackupProgress(operation: .restore, phase: .fuel)
            let (vehicles, fuel) = try mergeFuel(backup)
            try context.save()
            if includeSettings { settings.apply(backup.settings) }
            let seconds = Date.now.timeIntervalSince(started)
            lastMessage = "Backup vom \(backup.createdAt.formatted(date: .abbreviated, time: .shortened)): "
                + "\(inserted) von \(total) Punkten neu übernommen (\(total - inserted) waren schon vorhanden), "
                + "\(vehicles) Fahrzeuge und \(fuel) Tankvorgänge – in \(seconds.formatted(.number.precision(.fractionLength(1)))) s"
            lastError = nil
        } catch {
            lastError = "Wiederherstellung fehlgeschlagen: \(error.localizedDescription)"
        }
    }

    /// Fahrzeuge und Tankvorgänge über ihre `uid` zusammenführen: fehlende anlegen, vorhandene nur ersetzen,
    /// wenn die Fassung im Backup neuer ist. Liefert die Anzahl übernommener Fahrzeuge und Tankvorgänge.
    private func mergeFuel(_ backup: BackupFile) throws -> (Int, Int) {
        var nv = 0, nf = 0
        for r in backup.vehicles ?? [] {
            let uid = r.uid
            if let local = try context.fetch(FetchDescriptor<Vehicle>(predicate: #Predicate { $0.uid == uid })).first {
                if local.deletedAt != nil {
                    // Lokal gelöscht: das Backup holt es bewusst zurück – als neue Bearbeitung, damit die
                    // Wiederherstellung beim Abgleich auch eine schon gesendete Löschung überstimmt.
                    local.apply(r)
                    local.deletedAt = nil
                    local.touch()
                } else {
                    guard r.updatedAt > local.updatedAt else { continue }
                    local.apply(r)
                    local.dirty = true      // wiederhergestellte Fassung beim nächsten Abgleich senden
                }
            } else {
                let v = Vehicle(record: r)
                v.dirty = true              // Server ignoriert Fassungen, die er schon hat
                context.insert(v)
            }
            nv += 1
        }
        for r in backup.fuelEntries ?? [] {
            let uid = r.uid
            if let local = try context.fetch(FetchDescriptor<FuelEntry>(predicate: #Predicate { $0.uid == uid })).first {
                if local.deletedAt != nil {
                    local.apply(r)
                    local.deletedAt = nil
                    local.touch()
                } else {
                    guard r.updatedAt > local.updatedAt else { continue }
                    local.apply(r)
                    local.dirty = true
                }
            } else {
                let e = FuelEntry(record: r)
                e.dirty = true
                context.insert(e)
            }
            nf += 1
        }
        return (nv, nf)
    }

    private static let fileStamp: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyyMMdd-HHmmss"
        return f
    }()
}

/// Stand eines laufenden Backups bzw. einer Wiederherstellung für die Fortschrittsanzeige.
nonisolated struct BackupProgress: Sendable, Equatable {
    enum Operation: Sendable { case create, restore }
    enum Phase: Sendable { case reading, points, fuel, writing }
    var operation: Operation
    var phase: Phase
    var done = 0
    var total = 0

    var headline: String {
        operation == .create ? "Backup wird erstellt" : "Backup wird wiederhergestellt"
    }

    var title: String {
        switch (operation, phase) {
        case (.create, .reading): "Daten werden gesammelt …"
        case (.create, .points): "GPS-Punkte werden gelesen …"
        case (.create, _): "Backup-Datei wird geschrieben …"
        case (.restore, .reading): "Backup-Datei wird gelesen …"
        case (.restore, .points): "GPS-Punkte werden übernommen …"
        case (.restore, _): "Fahrzeuge und Tankvorgänge …"
        }
    }

    /// Anteil 0…1, `nil` solange unbestimmt.
    var fraction: Double? { phase == .points && total > 0 ? Double(done) / Double(total) : nil }
}

/// Liest alle Punkte in einem eigenen Hintergrund-Kontext blockweise als `TrackPointRecord` aus – so bleibt die
/// Oberfläche beim Erstellen eines Backups bedienbar und der Speicher hält nie alle Modellobjekte gleichzeitig.
@ModelActor
actor PointExporter {
    static let batchSize = 5000

    func allRecords(progress: @Sendable (Int, Int) -> Void) throws -> [TrackPointRecord] {
        let total = try modelContext.fetchCount(FetchDescriptor<TrackPoint>())
        var records: [TrackPointRecord] = []
        records.reserveCapacity(total)
        progress(0, total)
        while true {
            var descriptor = FetchDescriptor<TrackPoint>(sortBy: [SortDescriptor(\.timestamp), SortDescriptor(\.id)])
            descriptor.fetchOffset = records.count
            descriptor.fetchLimit = Self.batchSize
            let batch = try modelContext.fetch(descriptor)
            if batch.isEmpty { break }
            records.append(contentsOf: batch.map(TrackPointRecord.init))
            progress(records.count, max(total, records.count))
            if batch.count < Self.batchSize { break }
        }
        return records
    }
}

/// Fügt Backup-Punkte in einem eigenen Hintergrund-Kontext ein. Statt jeden Punkt als „einfügen oder ersetzen“
/// prüfen zu lassen (sehr langsam bei `@Attribute(.unique)`), werden die vorhandenen IDs einmal geladen und nur
/// fehlende Punkte eingefügt – blockweise gespeichert, damit Speicher und Oberfläche nicht leiden.
@ModelActor
actor PointImporter {
    static let batchSize = 5000

    func insertMissing(_ records: [TrackPointRecord],
                       progress: @Sendable (Int) -> Void) throws -> Int {
        var descriptor = FetchDescriptor<TrackPoint>()
        descriptor.propertiesToFetch = [\.id]
        let existing = Set(try modelContext.fetch(descriptor).map(\.id))
        modelContext.autosaveEnabled = false

        var inserted = 0
        for (index, record) in records.enumerated() {
            if !existing.contains(record.id) {
                modelContext.insert(TrackPoint(record: record))
                inserted += 1
            }
            if (index + 1) % Self.batchSize == 0 {
                try modelContext.save()
                progress(index + 1)
            }
        }
        try modelContext.save()
        progress(records.count)
        return inserted
    }
}
