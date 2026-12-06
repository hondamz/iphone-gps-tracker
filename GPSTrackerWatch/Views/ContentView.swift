import SwiftUI

/// Hauptansicht: Kilometer, Start/Stopp, privat/geschäftlich, Fahrzeug.
struct ContentView: View {
    @Environment(PhoneLink.self) private var phone

    var body: some View {
        NavigationStack {
            Group {
                if let state = phone.state {
                    ScrollView {
                        VStack(spacing: 10) {
                            distance(state)
                            recordButton(state)
                            categoryPicker(state)
                            vehicleLink(state)
                            status(state)
                        }
                    }
                } else {
                    waiting
                }
            }
            .navigationTitle("GPS Tracker")
        }
    }

    private var waiting: some View {
        VStack(spacing: 8) {
            Image(systemName: "iphone.gen3.radiowaves.left.and.right")
                .font(.title)
                .foregroundStyle(.secondary)
            Text("Warte auf das iPhone …")
                .multilineTextAlignment(.center)
            Text("Die GPS-Tracker-App auf dem iPhone einmal öffnen.")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
    }

    private func distance(_ state: WatchState) -> some View {
        VStack(spacing: 0) {
            Text(state.trackingEnabled ? "Fahrt" : "Letzte Fahrt")
                .font(.footnote)
                .foregroundStyle(.secondary)
            Text(WatchLink.kilometers(state.tripMeters))
                .font(.system(size: 34, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .minimumScaleFactor(0.6)
                .lineLimit(1)
                .contentTransition(.numericText())
                .animation(.default, value: state.tripMeters)
            Text("heute \(WatchLink.kilometers(state.todayMeters))")
                .font(.footnote)
                .monospacedDigit()
                .foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .combine)
    }

    private func recordButton(_ state: WatchState) -> some View {
        Button {
            phone.setRecording(!state.trackingEnabled)
        } label: {
            Label(state.trackingEnabled ? "Stopp" : "Start",
                  systemImage: state.trackingEnabled ? "stop.circle.fill" : "record.circle")
                .frame(maxWidth: .infinity)
        }
        .tint(state.trackingEnabled ? .red : .blue)
        .disabled(phone.isBusy)
        .sensoryFeedback(.start, trigger: state.trackingEnabled) { _, on in on }
        .sensoryFeedback(.stop, trigger: state.trackingEnabled) { _, on in !on }
        .accessibilityLabel(state.trackingEnabled ? "Aufzeichnung stoppen" : "Aufzeichnung starten")
    }

    /// Zwei Knöpfe nebeneinander; der gewählte ist farbig gefüllt.
    private func categoryPicker(_ state: WatchState) -> some View {
        HStack(spacing: 6) {
            categoryButton("Privat", systemImage: "house.fill", color: .green,
                           selected: !state.isBusiness) { phone.setTripCategory(business: false) }
            categoryButton("Geschäftl.", systemImage: "briefcase.fill", color: .orange,
                           selected: state.isBusiness) { phone.setTripCategory(business: true) }
        }
        .sensoryFeedback(.selection, trigger: state.tripCategory)
    }

    private func categoryButton(_ title: String, systemImage: String, color: Color, selected: Bool,
                                action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 2) {
                Image(systemName: systemImage)
                Text(title).font(.caption2).lineLimit(1).minimumScaleFactor(0.7)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 6)
            .foregroundStyle(selected ? Color.white : color)
            .background(selected ? color : color.opacity(0.18), in: .rect(cornerRadius: 12))
        }
        .buttonStyle(.plain)
        .disabled(phone.isBusy)
        .accessibilityLabel("Strecke \(title == "Privat" ? "privat" : "geschäftlich")")
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func vehicleLink(_ state: WatchState) -> some View {
        NavigationLink {
            VehiclePickerView()
        } label: {
            HStack {
                Image(systemName: state.currentVehicle?.systemImage ?? "figure.walk")
                    .foregroundStyle(state.currentVehicle == nil ? Color.secondary : Color.blue)
                VStack(alignment: .leading, spacing: 0) {
                    Text("Fahrzeug").font(.caption2).foregroundStyle(.secondary)
                    Text(state.currentVehicle?.name ?? "Kein Fahrzeug").lineLimit(1)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right").font(.caption).foregroundStyle(.secondary)
            }
        }
        .disabled(phone.isBusy)
    }

    @ViewBuilder
    private func status(_ state: WatchState) -> some View {
        VStack(spacing: 2) {
            if let notice = phone.notice {
                Text(notice).foregroundStyle(.orange)
            } else if !phone.isReachable {
                Text("iPhone nicht verbunden").foregroundStyle(.orange)
            }
            if state.trackingEnabled, !state.isRunning {
                Text("Aufzeichnung startet nicht – iPhone-App öffnen.").foregroundStyle(.orange)
            } else if state.trackingEnabled, let diagnostic = state.diagnostic {
                Text(diagnostic).foregroundStyle(.orange)
            }
            if state.isSimulating {
                Text("Simulation aktiv").foregroundStyle(.purple)
            }
            if let updated = phone.updatedAt {
                Text("Stand \(updated.formatted(date: .omitted, time: .shortened))")
                    .foregroundStyle(.secondary)
            }
        }
        .font(.caption2)
        .multilineTextAlignment(.center)
        .padding(.top, 4)
    }
}
