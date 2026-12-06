import Foundation
import Observation
import WatchConnectivity

/// Verbindung zur iPhone-App: empfängt den Aufzeichnungszustand und schickt Befehle.
@Observable
final class PhoneLink: NSObject {
    /// Zuletzt vom iPhone gemeldeter Zustand (`nil` = noch nie verbunden).
    private(set) var state: WatchState?
    /// Zeitpunkt des letzten empfangenen Zustands.
    private(set) var updatedAt: Date?
    private(set) var isReachable = false
    /// Ein Befehl ist unterwegs (Knöpfe kurz sperren).
    private(set) var isBusy = false
    /// Hinweis, wenn ein Befehl nicht sofort ankam.
    private(set) var notice: String?

    @ObservationIgnored private let defaults = UserDefaults.standard
    @ObservationIgnored private var isVisible = false
    private static let cacheKey = "lastWatchState"

    override init() {
        super.init()
        // Letzten Stand sofort zeigen, bis das iPhone antwortet.
        if let data = defaults.data(forKey: Self.cacheKey),
           let cached = try? JSONDecoder().decode(WatchState.self, from: data) {
            state = cached
        }
        guard WCSession.isSupported() else { return }
        WCSession.default.delegate = self
        WCSession.default.activate()
    }

    /// Meldet dem iPhone, ob die App im Vordergrund ist; beim Öffnen kommt als Antwort der aktuelle Stand.
    /// `isVisible` merkt sich den Wunsch, damit er nach dem Aktivieren der Sitzung nachgereicht wird.
    func setVisible(_ visible: Bool) {
        isVisible = visible
        send(.setVisible(visible))
    }

    func setRecording(_ on: Bool) {
        apply { $0.trackingEnabled = on }
        send(.setRecording(on))
    }

    func setTripCategory(business: Bool) {
        let raw = business ? WatchLink.business : WatchLink.personal
        apply { $0.tripCategory = raw }
        send(.setTripCategory(raw))
    }

    func setVehicle(_ uid: String?) {
        apply { $0.currentVehicleUID = uid }
        send(.setVehicle(uid))
    }

    /// Sofort anzeigen, was der Benutzer gewählt hat; das iPhone bestätigt mit dem echten Zustand.
    private func apply(_ change: (inout WatchState) -> Void) {
        guard var s = state else { return }
        change(&s)
        state = s
    }

    private func send(_ command: WatchCommand) {
        let session = WCSession.default
        guard WCSession.isSupported(), session.activationState == .activated,
              let data = WatchLink.encode(command) else { return }
        let payload: [String: Any] = [WatchLink.commandKey: data]
        guard session.isReachable else {
            // iPhone gerade nicht erreichbar: Befehl in die Warteschlange (Abfragen lohnen sich nicht).
            if command.isQueueable {
                session.transferUserInfo(payload)
                notice = "iPhone nicht erreichbar – wird nachgereicht."
            }
            return
        }
        isBusy = command.isQueueable
        Self.sendMessage(payload, isQuery: !command.isQueueable, to: self)
    }

    /// Sendet außerhalb des MainActors: WatchConnectivity ruft Antwort und Fehler auf einer eigenen Queue auf –
    /// eine vom MainActor geerbte Closure würde dort mit „Block was expected to execute on queue“ abstürzen.
    private nonisolated static func sendMessage(_ payload: [String: Any], isQuery: Bool, to link: PhoneLink) {
        nonisolated(unsafe) let payload = payload
        WCSession.default.sendMessage(payload, replyHandler: { @Sendable reply in
            let state = WatchLink.decode(WatchState.self, from: reply, key: WatchLink.stateKey)
            Task { @MainActor in
                link.isBusy = false
                link.notice = nil
                if let state { link.receive(state) }
            }
        }, errorHandler: { @Sendable _ in
            guard !isQuery else {
                Task { @MainActor in link.isBusy = false }
                return
            }
            // Nachricht ging nicht durch: über die Warteschlange erneut versuchen.
            WCSession.default.transferUserInfo(payload)
            Task { @MainActor in
                link.isBusy = false
                link.notice = "iPhone antwortet nicht – wird nachgereicht."
            }
        })
    }

    private func receive(_ new: WatchState) {
        state = new
        updatedAt = .now
        defaults.set(WatchLink.encode(new), forKey: Self.cacheKey)
    }

    private func refreshReachability() {
        isReachable = WCSession.default.isReachable
        if isReachable { notice = nil }
    }
}

extension PhoneLink: WCSessionDelegate {
    nonisolated func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState,
                             error: Error?) {
        Task { @MainActor in
            self.refreshReachability()
            if self.isVisible { self.send(.setVisible(true)) }
        }
    }

    nonisolated func sessionReachabilityDidChange(_ session: WCSession) {
        Task { @MainActor in
            self.refreshReachability()
            // Wieder verbunden, während die App offen ist: erneut anmelden (holt zugleich den aktuellen Stand).
            if self.isReachable, self.isVisible { self.send(.setVisible(true)) }
        }
    }

    nonisolated func session(_ session: WCSession, didReceiveMessage message: [String: Any]) {
        guard let state = WatchLink.decode(WatchState.self, from: message, key: WatchLink.stateKey) else { return }
        Task { @MainActor in self.receive(state) }
    }
}

private extension WatchCommand {
    /// Benutzer-Befehle werden ohne Verbindung nachgereicht; Abfragen und Sichtbarkeit nicht (wären dann veraltet).
    var isQueueable: Bool {
        switch self {
        case .requestState, .setVisible: false
        case .setRecording, .setTripCategory, .setVehicle: true
        }
    }
}
