import SwiftUI

/// Auswahl des aktuellen Fahrzeugs (Liste kommt vom iPhone, Einstellungen → Fahrzeuge).
struct VehiclePickerView: View {
    @Environment(PhoneLink.self) private var phone
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let state = phone.state
        List {
            ForEach(state?.vehicles ?? []) { vehicle in
                row(vehicle.name, subtitle: vehicle.plate, systemImage: vehicle.systemImage,
                    selected: state?.currentVehicleUID == vehicle.uid) {
                    phone.setVehicle(vehicle.uid)
                    dismiss()
                }
            }
            row("Kein Fahrzeug", subtitle: "", systemImage: "figure.walk",
                selected: state?.currentVehicleUID == nil) {
                phone.setVehicle(nil)
                dismiss()
            }
            if state?.vehicles.isEmpty ?? true {
                Text("Fahrzeuge auf dem iPhone unter Einstellungen → Fahrzeuge anlegen.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .listRowBackground(Color.clear)
            }
        }
        .navigationTitle("Fahrzeug")
    }

    private func row(_ title: String, subtitle: String, systemImage: String, selected: Bool,
                     action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                Image(systemName: systemImage).frame(width: 24)
                VStack(alignment: .leading, spacing: 0) {
                    Text(title).lineLimit(1)
                    if !subtitle.isEmpty {
                        Text(subtitle).font(.caption2).foregroundStyle(.secondary)
                    }
                }
                Spacer(minLength: 0)
                if selected { Image(systemName: "checkmark").foregroundStyle(.blue) }
            }
        }
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}
