import Foundation
import SwiftData

/// Treibstoff eines Fahrzeugs. Der Text (rawValue) wird so auch an den Tracking-Viewer übertragen.
nonisolated enum FuelKind: String, CaseIterable, Identifiable, Codable, Sendable {
    case superE5 = "Super E5"
    case superE10 = "Super E10"
    case superPlus = "Super Plus"
    case diesel = "Diesel"
    case electric = "Strom"
    case lpg = "Autogas (LPG)"
    case cng = "Erdgas (CNG)"

    var id: Self { self }

    /// Einheit, in der getankt bzw. geladen wird.
    var unit: FuelUnit { self == .electric ? .kWh : .liter }

    /// Treibstoff aus dem gespeicherten Text; unbekannte Angaben (z. B. aus der Weboberfläche) bleiben Text.
    static func from(_ text: String?) -> FuelKind? {
        guard let text else { return nil }
        return allCases.first { $0.rawValue.caseInsensitiveCompare(text) == .orderedSame }
    }
}

/// Einheit einer Tankmenge.
nonisolated enum FuelUnit: String, CaseIterable, Identifiable, Codable, Sendable {
    case liter = "l"
    case kWh

    var id: Self { self }

    var title: String { self == .liter ? "Liter" : "kWh" }
    var short: String { self == .liter ? "l" : "kWh" }
}

/// Art eines Fahrzeugs (wie im Tracking-Viewer).
nonisolated enum VehicleKind: String, CaseIterable, Identifiable, Codable, Sendable {
    case auto, motorrad, sonstiges

    var id: Self { self }

    var title: String {
        switch self {
        case .auto: "Auto"
        case .motorrad: "Motorrad"
        case .sonstiges: "Sonstiges"
        }
    }

    var systemImage: String {
        switch self {
        case .auto: "car.fill"
        case .motorrad: "motorcycle"
        case .sonstiges: "bus.fill"
        }
    }
}

/// Ein Fahrzeug. `uid` ist geräteübergreifend gleich (Abgleich mit dem Tracking-Viewer).
///
/// Abgleich: `updatedAt` = letzte Bearbeitung (bei Konflikten gewinnt die neuere), `dirty` = lokal geändert und noch
/// nicht übertragen, `deletedAt` = lokal gelöscht, aber die Löschung ist noch nicht beim Server (danach wird der
/// Eintrag endgültig entfernt). Ohne Abgleich bleiben `dirty`/`deletedAt` einfach stehen.
@Model
final class Vehicle {
    @Attribute(.unique) var uid: UUID
    var name: String
    /// Kennzeichen, z. B. „MZ AB 1234“.
    var plate: String
    /// Treibstoff als Text (siehe `FuelKind`).
    var fuel: String
    var kind: String = VehicleKind.auto.rawValue
    var active: Bool = true
    var note: String?
    var updatedAt: Date
    var dirty: Bool = true
    var deletedAt: Date?

    init(name: String, plate: String, fuel: FuelKind, kind: VehicleKind = .auto) {
        uid = UUID()
        self.name = name
        self.plate = plate
        self.fuel = fuel.rawValue
        self.kind = kind.rawValue
        updatedAt = .now
    }

    init(record r: VehicleRecord) {
        uid = r.uid
        name = r.name
        plate = r.plate
        fuel = r.fuel
        kind = r.kind
        active = r.active
        note = r.note
        updatedAt = r.updatedAt
        dirty = r.dirty
    }

    var fuelKind: FuelKind? { FuelKind.from(fuel) }
    var vehicleKind: VehicleKind { VehicleKind(rawValue: kind) ?? .auto }
    /// Standard-Einheit beim Tanken: kWh bei Strom, sonst Liter.
    var defaultUnit: FuelUnit { fuelKind?.unit ?? .liter }

    /// Lokale Änderung vermerken (für den Abgleich).
    func touch() {
        updatedAt = .now
        dirty = true
    }

    func apply(_ r: VehicleRecord) {
        name = r.name
        plate = r.plate
        fuel = r.fuel
        kind = r.kind
        active = r.active
        note = r.note
        updatedAt = r.updatedAt
    }

    /// Alle sichtbaren (nicht gelöschten) Fahrzeuge.
    static var visible: Predicate<Vehicle> { #Predicate { $0.deletedAt == nil } }
}

/// Ein Tankbeleg: Tankvorgang (oder Ladevorgang bei Strom) und/oder Nebenkosten (Waschen, Scheibenreiniger,
/// Sonstiges). Ein Beleg nur mit Nebenkosten hat die Menge 0 und zählt nie als Volltankung.
@Model
final class FuelEntry {
    #Index<FuelEntry>([\.date])

    @Attribute(.unique) var uid: UUID
    var vehicleUID: UUID
    var date: Date
    /// Menge in `unit`.
    var amount: Double
    /// "l" oder "kWh".
    var unit: String
    /// Preis des Tankvorgangs in Euro.
    var priceTotal: Double?
    var odometerKm: Double?
    var fullTank: Bool = true
    var note: String?
    /// Nebenkosten in Euro (seit 0.13.0).
    var washCost: Double?
    var washerFluidCost: Double?
    var otherCost: Double?
    /// Bezeichnung zu „Sonstiges“, z. B. „Öl“, „Parken“.
    var otherNote: String?
    var updatedAt: Date
    var dirty: Bool = true
    var deletedAt: Date?

    init(vehicleUID: UUID, date: Date, amount: Double, unit: FuelUnit, priceTotal: Double?,
         odometerKm: Double? = nil, fullTank: Bool = true, extras: FuelExtras = FuelExtras()) {
        uid = UUID()
        self.vehicleUID = vehicleUID
        self.date = date
        self.amount = amount
        self.unit = unit.rawValue
        self.priceTotal = priceTotal
        self.odometerKm = odometerKm
        self.fullTank = amount > 0 && fullTank
        washCost = extras.wash
        washerFluidCost = extras.washerFluid
        otherCost = extras.other
        otherNote = extras.otherNote
        updatedAt = .now
    }

    init(record r: FuelEntryRecord) {
        uid = r.uid
        vehicleUID = r.vehicleUID
        date = r.date
        amount = r.amount
        unit = r.unit
        priceTotal = r.priceTotal
        odometerKm = r.odometerKm
        fullTank = r.fullTank
        note = r.note
        washCost = r.washCost
        washerFluidCost = r.washerFluidCost
        otherCost = r.otherCost
        otherNote = r.otherNote
        updatedAt = r.updatedAt
        dirty = r.dirty
    }

    var fuelUnit: FuelUnit { FuelUnit(rawValue: unit) ?? .liter }
    /// Wurde getankt (sonst nur Nebenkosten)?
    var hasFuel: Bool { amount > 0 }

    var extras: FuelExtras {
        get { FuelExtras(wash: washCost, washerFluid: washerFluidCost, other: otherCost, otherNote: otherNote) }
        set {
            washCost = newValue.wash
            washerFluidCost = newValue.washerFluid
            otherCost = newValue.other
            otherNote = newValue.otherNote
        }
    }

    /// Preis je Liter bzw. kWh.
    var pricePerUnit: Double? {
        guard let priceTotal, amount > 0 else { return nil }
        return priceTotal / amount
    }

    func touch() {
        updatedAt = .now
        dirty = true
    }

    /// Fassung vom Server übernehmen. `extrasKnown = false` (Server vor Viewer 0.23.0 kennt keine Nebenkosten):
    /// lokale Nebenkosten bleiben erhalten.
    func apply(_ r: FuelEntryRecord, extrasKnown: Bool = true) {
        if extrasKnown { extras = r.extras }
        vehicleUID = r.vehicleUID
        date = r.date
        amount = r.amount
        unit = r.unit
        priceTotal = r.priceTotal
        odometerKm = r.odometerKm
        fullTank = r.fullTank
        note = r.note
        updatedAt = r.updatedAt
    }

    static var visible: Predicate<FuelEntry> { #Predicate { $0.deletedAt == nil } }
}

/// Austauschformat eines Fahrzeugs für Backup (entkoppelt vom SwiftData-Modell).
nonisolated struct VehicleRecord: Codable, Sendable, Hashable {
    var uid: UUID
    var name: String
    var plate: String
    var fuel: String
    var kind: String
    var active: Bool
    var note: String?
    var updatedAt: Date
    /// Noch nicht mit dem Server abgeglichen.
    var dirty: Bool
}

extension VehicleRecord {
    init(_ v: Vehicle) {
        self.init(uid: v.uid, name: v.name, plate: v.plate, fuel: v.fuel, kind: v.kind, active: v.active,
                  note: v.note, updatedAt: v.updatedAt, dirty: v.dirty)
    }
}

/// Austauschformat eines Tankvorgangs für Backup.
nonisolated struct FuelEntryRecord: Codable, Sendable, Hashable {
    var uid: UUID
    var vehicleUID: UUID
    var date: Date
    var amount: Double
    var unit: String
    var priceTotal: Double?
    var odometerKm: Double?
    var fullTank: Bool
    var note: String?
    var updatedAt: Date
    var dirty: Bool
    /// Nebenkosten (seit Backup Format 3 / App 0.13.0; fehlen in älteren Backups).
    var washCost: Double? = nil
    var washerFluidCost: Double? = nil
    var otherCost: Double? = nil
    var otherNote: String? = nil

    var extras: FuelExtras { FuelExtras(wash: washCost, washerFluid: washerFluidCost, other: otherCost, otherNote: otherNote) }
}

extension FuelEntryRecord {
    init(_ e: FuelEntry) {
        self.init(uid: e.uid, vehicleUID: e.vehicleUID, date: e.date, amount: e.amount, unit: e.unit,
                  priceTotal: e.priceTotal, odometerKm: e.odometerKm, fullTank: e.fullTank, note: e.note,
                  updatedAt: e.updatedAt, dirty: e.dirty, washCost: e.washCost, washerFluidCost: e.washerFluidCost,
                  otherCost: e.otherCost, otherNote: e.otherNote)
    }
}

/// Nebenkosten eines Tankbelegs in Euro.
nonisolated struct FuelExtras: Sendable, Hashable {
    var wash: Double?
    var washerFluid: Double?
    var other: Double?
    var otherNote: String?

    init(wash: Double? = nil, washerFluid: Double? = nil, other: Double? = nil, otherNote: String? = nil) {
        // 0 € zählt als „nicht angegeben“
        self.wash = wash.flatMap { $0 > 0 ? $0 : nil }
        self.washerFluid = washerFluid.flatMap { $0 > 0 ? $0 : nil }
        self.other = other.flatMap { $0 > 0 ? $0 : nil }
        let note = otherNote?.trimmingCharacters(in: .whitespaces)
        self.otherNote = (note?.isEmpty ?? true) ? nil : note
    }

    var isEmpty: Bool { wash == nil && washerFluid == nil && other == nil }
    var total: Double { (wash ?? 0) + (washerFluid ?? 0) + (other ?? 0) }

    /// z. B. „Waschen 12,90 € · Öl 18,00 €“
    var text: String {
        [(wash, "Waschen"), (washerFluid, "Scheibenreiniger"), (other, otherNote ?? "Sonstiges")]
            .compactMap { value, label in value.map { "\(label) \($0.formatted(.currency(code: "EUR")))" } }
            .joined(separator: " · ")
    }
}

/// Zahl aus einer Eingabe mit Komma oder Punkt („42,5“ / „42.5“); leer → nil.
nonisolated func parseDecimal(_ text: String) -> Double? {
    let t = text.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: ",", with: ".")
    return t.isEmpty ? nil : Double(t)
}
