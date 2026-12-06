import SwiftUI

/// Apple-Watch-App: Fernbedienung und Anzeige für die Aufzeichnung auf dem iPhone.
@main
struct GPSTrackerWatchApp: App {
    @State private var phone = PhoneLink()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(phone)
        }
        .onChange(of: scenePhase) { _, phase in
            // Nur im Vordergrund schickt das iPhone Aktualisierungen (Akku der Uhr).
            phone.setVisible(phase == .active)
        }
    }
}
