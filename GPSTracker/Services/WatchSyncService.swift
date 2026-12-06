import Foundation
import Observation
import SwiftData
import WatchConnectivity

/// Verbindung zur Apple-Watch-App: schickt den Aufzeichnungszustand (Kilometer, Start/Stopp, privat/geschäftlich,
/// Fahrzeuge) an die Uhr und führt deren Befehle aus. Aufgezeichnet wird weiterhin nur auf dem iPhone.
///
/// Akku der Uhr: Das iPhone schickt **nur, solange die Uhr-App im Vordergrund ist** (`.setVisible(true)` und
/// erreichbar) – per `sendMessage`. Schalter-Änderungen sofort, reine Kilometer-Änderungen höchstens alle 10 s.
/// Ist die Uhr-App zu, geht nichts an die Uhr (kein Application Context); beim Öffnen fragt sie selbst den Stand ab.
/// - Befehle: `sendMessage` mit Antwort (aktueller Zustand) oder `transferUserInfo` (Warteschlange, wenn das
///   iPhone gerade nicht erreichbar war).
@Observable
final class WatchSyncService: NSObject {
    /// Uhr gekoppelt und Uhr-App installiert (für die Anzeige in den Einstellungen).
    private(set) var isPaired = false
    private(set) var isWatchAppInstalled = false
    private(set) var lastSentAt: Date?
    /// Uhr-App ist gerade im Vordergrund – nur dann wird gesendet.
    private(set) var isWatchVisible = false

    @ObservationIgnored private let context: ModelContext
    @ObservationIgnored private let settings: SettingsStore
    @ObservationIgnored private let tracker: LocationTracker
    @ObservationIgnored private var lastSent: WatchState?
    @ObservationIgnored private var pendingPush: Task<Void, Never>?
    @ObservationIgnored private var saveObserver: Task<Void, Never>?

    /// Mindestabstand zwischen zwei Übertragungen, wenn sich nur die Kilometer geändert haben.
    private static let distanceInterval: TimeInterval = 10

    init(context: ModelContext, settings: SettingsStore, tracker: LocationTracker) {
        self.context = context
        self.settings = settings
        self.tracker = tracker
        super.init()
    }

    /// Sitzung starten und auf Änderungen achten. Einmal beim App-Start aufrufen.
    func activate() {
        guard WCSession.isSupported() else { return }
        let session = WCSession.default
        session.delegate = self
        session.activate()
        observe()
        // Fahrzeuge können sich überall ändern (Einstellungen, Abgleich mit dem Viewer) – nach jedem Speichern prüfen
        // (nur bei sichtbarer Uhr-App, siehe `scheduleUpdate`).
        saveObserver = Task { [weak self] in
            for await _ in NotificationCenter.default.notifications(named: ModelContext.didSave) {
                self?.scheduleUpdate()
            }
        }
    }

    /// Zustand, wie ihn die Uhr anzeigt.
    func currentState() -> WatchState {
        let descriptor = FetchDescriptor<Vehicle>(predicate: #Predicate { $0.deletedAt == nil && $0.active },
                                                  sortBy: [SortDescriptor(\.name)])
        let vehicles = ((try? context.fetch(descriptor)) ?? []).map {
            WatchVehicle(uid: $0.uid.uuidString, name: $0.name, plate: $0.plate, systemImage: $0.vehicleKind.systemImage)
        }
        return WatchState(
            trackingEnabled: settings.trackingEnabled, isRunning: tracker.isRunning,
            tripMeters: tracker.tripDistance, todayMeters: tracker.todayDistance,
            tripStartedAt: settings.trackingStartedAt, tripCategory: settings.tripCategory.rawValue,
            currentVehicleUID: settings.currentVehicleUID, vehicles: vehicles,
            diagnostic: tracker.diagnostic, isSimulating: tracker.isSimulating)
    }

    /// Beobachtet alle Werte, die die Uhr anzeigt (Observation, einmalig je Änderung → neu anmelden).
    private func observe() {
        withObservationTracking {
            _ = settings.trackingEnabled
            _ = settings.tripCategory
            _ = settings.currentVehicleUID
            _ = tracker.isRunning
            _ = tracker.tripDistance
            _ = tracker.todayDistance
            _ = tracker.diagnostic
            _ = tracker.isSimulating
        } onChange: { [weak self] in
            Task { @MainActor in
                self?.scheduleUpdate()
                self?.observe()
            }
        }
    }

    /// Sendet den Zustand, wenn er sich geändert hat; reine Kilometer-Änderungen gebündelt.
    func scheduleUpdate(force: Bool = false) {
        // Uhr-App nicht offen: nichts berechnen, nichts senden.
        guard isWatchVisible, WCSession.isSupported(), WCSession.default.isReachable else {
            pendingPush?.cancel()
            pendingPush = nil
            return
        }
        let state = currentState()
        guard force || state != lastSent else { return }
        let onlyDistance = lastSent.map { previous in
            var a = previous, b = state
            a.tripMeters = 0; a.todayMeters = 0; b.tripMeters = 0; b.todayMeters = 0
            return a == b
        } ?? false
        let wait = onlyDistance && !force
            ? max(0, Self.distanceInterval - Date.now.timeIntervalSince(lastSentAt ?? .distantPast))
            : 0
        if wait == 0 {
            pendingPush?.cancel()
            pendingPush = nil
            send(state)
        } else if pendingPush == nil {
            pendingPush = Task { [weak self] in
                try? await Task.sleep(for: .seconds(wait))
                guard let self, !Task.isCancelled else { return }
                self.pendingPush = nil
                self.send(self.currentState())
            }
        }
    }

    private func send(_ state: WatchState) {
        let session = WCSession.default
        guard isWatchVisible, WCSession.isSupported(), session.activationState == .activated, session.isReachable,
              let data = WatchLink.encode(state) else { return }
        session.sendMessage([WatchLink.stateKey: data], replyHandler: nil, errorHandler: nil)
        lastSent = state
        lastSentAt = .now
    }

    /// Führt einen Befehl der Uhr aus und liefert den neuen Zustand.
    private func handle(_ command: WatchCommand) -> WatchState {
        switch command {
        case .requestState:
            break
        case .setVisible(let visible):
            isWatchVisible = visible
            if !visible {
                pendingPush?.cancel()
                pendingPush = nil
            }
        case .setRecording(let on):
            tracker.setRecording(on)
        case .setTripCategory(let raw):
            if let category = TripCategory(rawValue: raw) { settings.tripCategory = category }
        case .setVehicle(let uid):
            settings.currentVehicleUID = uid
        }
        // Die Antwort zeigt die Uhr sofort an und gilt als zuletzt gesendeter Stand.
        let state = currentState()
        lastSent = state
        lastSentAt = .now
        return state
    }

    private func refreshSessionInfo() {
        let session = WCSession.default
        isPaired = session.isPaired
        isWatchAppInstalled = session.isWatchAppInstalled
    }
}

// Die Delegate-Methoden laufen auf einer Hintergrund-Queue von WatchConnectivity: erst in Sendable-Werte
// umwandeln, dann auf den MainActor wechseln.
extension WatchSyncService: WCSessionDelegate {
    nonisolated func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState,
                             error: Error?) {
        Task { @MainActor in self.refreshSessionInfo() }
    }

    nonisolated func sessionDidBecomeInactive(_ session: WCSession) {}

    nonisolated func sessionDidDeactivate(_ session: WCSession) {
        // Wechsel auf eine andere Uhr: neue Sitzung aktivieren.
        session.activate()
    }

    nonisolated func sessionWatchStateDidChange(_ session: WCSession) {
        Task { @MainActor in self.refreshSessionInfo() }
    }

    nonisolated func sessionReachabilityDidChange(_ session: WCSession) {
        let reachable = session.isReachable
        Task { @MainActor in
            // Uhr-App geschlossen oder Uhr außer Reichweite: Senden einstellen, bis sie sich wieder meldet.
            if !reachable {
                self.isWatchVisible = false
                self.pendingPush?.cancel()
                self.pendingPush = nil
            }
        }
    }

    nonisolated func session(_ session: WCSession, didReceiveMessage message: [String: Any],
                             replyHandler: @escaping ([String: Any]) -> Void) {
        let command = WatchLink.decode(WatchCommand.self, from: message, key: WatchLink.commandKey)
        nonisolated(unsafe) let reply = replyHandler
        Task { @MainActor in
            let state = command.map { self.handle($0) } ?? self.currentState()
            reply(WatchLink.encode(state).map { [WatchLink.stateKey: $0] } ?? [:])
        }
    }

    nonisolated func session(_ session: WCSession, didReceiveMessage message: [String: Any]) {
        guard let command = WatchLink.decode(WatchCommand.self, from: message, key: WatchLink.commandKey) else { return }
        Task { @MainActor in _ = self.handle(command) }
    }

    nonisolated func session(_ session: WCSession, didReceiveUserInfo userInfo: [String: Any] = [:]) {
        guard let command = WatchLink.decode(WatchCommand.self, from: userInfo, key: WatchLink.commandKey) else { return }
        Task { @MainActor in _ = self.handle(command) }
    }
}
