import SwiftData
import SwiftUI

@main
struct GPSTrackerApp: App {
    private let container: ModelContainer
    private let settings: SettingsStore
    private let tracker: LocationTracker
    private let uploads: UploadService
    private let backup: BackupService
    private let fuelSync: FuelSyncService
    private let watchSync: WatchSyncService

    @Environment(\.scenePhase) private var scenePhase

    init() {
        // Ordner vorab anlegen, sonst meldet CoreData beim allerersten Start einen Fehler.
        try? FileManager.default.createDirectory(at: .applicationSupportDirectory, withIntermediateDirectories: true)
        do {
            container = try ModelContainer(for: TrackPoint.self, Vehicle.self, FuelEntry.self)
        } catch {
            fatalError("Datenbank konnte nicht geöffnet werden: \(error)")
        }
        let context = container.mainContext
        let settings = SettingsStore()
        let uploads = UploadService(context: context, settings: settings)
        let tracker = LocationTracker(context: context, settings: settings)
        tracker.onPointStored = { [weak uploads] in uploads?.pointStored() }

        self.settings = settings
        self.tracker = tracker
        self.uploads = uploads
        backup = BackupService(context: context, settings: settings)
        fuelSync = FuelSyncService(context: context, settings: settings)
        watchSync = WatchSyncService(context: context, settings: settings, tracker: tracker)

        // Aufzeichnung nach (Hintergrund-)Neustart der App fortsetzen.
        if settings.trackingEnabled { tracker.start() }
        // Apple Watch: Zustand senden, Befehle annehmen (startet die App auch im Hintergrund).
        watchSync.activate()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(settings)
                .environment(tracker)
                .environment(uploads)
                .environment(backup)
                .environment(fuelSync)
                .environment(watchSync)
        }
        .modelContainer(container)
        .onChange(of: scenePhase) { _, phase in
            guard phase == .active else { return }
            tracker.refreshAuthorization()
            uploads.refreshPendingCount()
            Task { await uploads.uploadIfScheduledDue() }
            Task { await fuelSync.sync() }
            watchSync.scheduleUpdate(force: true)
            uploads.scheduleBackgroundRefresh()
        }
        .backgroundTask(.appRefresh(UploadService.refreshTaskID)) { [uploads] in
            await uploads.uploadIfScheduledDue()
        }
    }
}
