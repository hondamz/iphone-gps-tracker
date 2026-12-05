import SwiftUI

struct ContentView: View {
    @Environment(UploadService.self) private var uploads
    @Environment(BackupService.self) private var backup
    /// Ziele aus einer per „Öffnen in …“ übergebenen Datei (.gpsziel/JSON).
    @State private var incoming: [SettingsExport.Target]?
    @State private var incomingError: String?

    var body: some View {
        tabs
            .overlay {
                if let progress = backup.progress { BackupOverlay(progress: progress) }
            }
            .animation(.default, value: backup.progress == nil)
            .onOpenURL { url in
                do {
                    let targets = try SettingsTransfer.readTargets(from: url)
                    if targets.isEmpty { incomingError = "Die Datei enthält keine Serverziele." } else { incoming = targets }
                } catch {
                    incomingError = "Die Datei „\(url.lastPathComponent)“ konnte nicht gelesen werden."
                }
            }
            .sheet(isPresented: Binding(get: { incoming != nil }, set: { if !$0 { incoming = nil } })) {
                TargetImportView(candidates: incoming ?? []) { _ in uploads.refreshPendingCount() }
            }
            .alert("Import nicht möglich", isPresented: Binding(get: { incomingError != nil },
                                                               set: { if !$0 { incomingError = nil } })) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(incomingError ?? "")
            }
    }

    private var tabs: some View {
        TabView {
            Tab("Live", systemImage: "location.fill") {
                LiveMapView()
            }
            Tab("Verlauf", systemImage: "point.topleft.down.to.point.bottomright.curvepath") {
                HistoryView()
            }
            Tab("GPS-Daten", systemImage: "gauge.with.dots.needle.33percent") {
                GPSDataView()
            }
            Tab("Tanken", systemImage: "fuelpump.fill") {
                FuelView()
            }
            Tab("Einstellungen", systemImage: "gearshape") {
                SettingsView()
            }
        }
    }
}

/// Hinweis während eines Backups oder einer Wiederherstellung – deckt die App ab, damit nichts dazwischenfunkt und sichtbar ist,
/// dass die App arbeitet.
private struct BackupOverlay: View {
    let progress: BackupProgress

    var body: some View {
        ZStack {
            Color.black.opacity(0.35).ignoresSafeArea()
            VStack(spacing: 14) {
                Text(progress.headline).font(.headline)
                if let fraction = progress.fraction {
                    ProgressView(value: fraction)
                    Text("\(progress.done.formatted()) von \(progress.total.formatted()) Punkten")
                        .font(.callout).monospacedDigit().foregroundStyle(.secondary)
                } else {
                    ProgressView()
                }
                Text(progress.title).font(.callout)
                Text("Bitte die App geöffnet lassen.").font(.caption).foregroundStyle(.secondary)
            }
            .padding(24)
            .frame(maxWidth: 320)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 20))
            .padding()
        }
        .accessibilityElement(children: .combine)
    }
}
