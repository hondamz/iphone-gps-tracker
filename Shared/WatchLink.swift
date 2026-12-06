import Foundation

// Gemeinsame Datentypen für den Abgleich iPhone ↔ Apple Watch (WatchConnectivity).
// Die Datei gehört zu beiden Targets (synchronisierter Ordner `Shared/`).
// Übertragen wird JSON in einem `Data`-Wert, damit beide Seiten dieselben Codable-Typen nutzen.

/// Ein Fahrzeug, wie es die Uhr zur Auswahl anzeigt.
nonisolated struct WatchVehicle: Codable, Sendable, Hashable, Identifiable {
    /// `Vehicle.uid` als Text (wie `SettingsStore.currentVehicleUID`).
    var uid: String
    var name: String
    var plate: String
    /// SF-Symbol der Fahrzeugart.
    var systemImage: String

    var id: String { uid }
    var title: String { plate.isEmpty ? name : "\(name) · \(plate)" }
}

/// Zustand der Aufzeichnung auf dem iPhone – geht bei jeder Änderung an die Uhr.
nonisolated struct WatchState: Codable, Sendable, Equatable {
    /// Aufzeichnung eingeschaltet (Benutzerwunsch).
    var trackingEnabled: Bool
    /// Standortdienst läuft tatsächlich.
    var isRunning: Bool
    /// Strecke der laufenden bzw. letzten Fahrt in Metern.
    var tripMeters: Double
    /// Heute aufgezeichnete Strecke in Metern.
    var todayMeters: Double
    /// Beginn der laufenden bzw. letzten Fahrt.
    var tripStartedAt: Date?
    /// `private` oder `business` (Rohwert von `TripCategory`).
    var tripCategory: String
    /// Aktuelles Fahrzeug (`nil` = keins).
    var currentVehicleUID: String?
    /// Aktive Fahrzeuge zur Auswahl.
    var vehicles: [WatchVehicle]
    /// Hinweis des Standortdienstes (z. B. fehlende Berechtigung), `nil` = alles in Ordnung.
    var diagnostic: String?
    /// Simulation statt echtem GPS aktiv.
    var isSimulating: Bool

    var isBusiness: Bool { tripCategory == WatchLink.business }
    var currentVehicle: WatchVehicle? { vehicles.first { $0.uid == currentVehicleUID } }
}

/// Befehl der Uhr an das iPhone.
nonisolated enum WatchCommand: Codable, Sendable, Equatable {
    /// Nur den aktuellen Zustand anfordern.
    case requestState
    /// Uhr-App ist im Vordergrund (`true`) bzw. nicht mehr (`false`). Nur solange sie sichtbar ist, schickt das iPhone
    /// Aktualisierungen – sonst gar nichts (Akku der Uhr).
    case setVisible(Bool)
    case setRecording(Bool)
    /// Rohwert von `TripCategory` (`private`/`business`).
    case setTripCategory(String)
    /// `nil` = kein Fahrzeug.
    case setVehicle(String?)
}

nonisolated enum WatchLink {
    /// Schlüssel im WatchConnectivity-Wörterbuch.
    static let stateKey = "state"
    static let commandKey = "command"
    static let personal = "private"
    static let business = "business"

    static func encode<T: Encodable>(_ value: T) -> Data? { try? JSONEncoder().encode(value) }

    static func decode<T: Decodable>(_ type: T.Type, from dictionary: [String: Any], key: String) -> T? {
        guard let data = dictionary[key] as? Data else { return nil }
        return try? JSONDecoder().decode(type, from: data)
    }

    /// Kilometer-Anzeige: unter 10 km mit zwei, darüber mit einer Nachkommastelle.
    static func kilometers(_ meters: Double) -> String {
        let km = max(0, meters) / 1000
        return km.formatted(.number.precision(.fractionLength(km < 10 ? 2 : 1))) + " km"
    }
}
