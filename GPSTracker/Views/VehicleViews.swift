import SwiftData
import SwiftUI

/// Einstellungen → Fahrzeuge: anlegen, bearbeiten, löschen.
struct VehicleListView: View {
    @Environment(\.modelContext) private var context
    @Environment(FuelSyncService.self) private var sync
    @Query(filter: Vehicle.visible, sort: [SortDescriptor(\Vehicle.name)]) private var vehicles: [Vehicle]
    @State private var editing: Vehicle?
    @State private var creating = false

    var body: some View {
        List {
            if vehicles.isEmpty {
                ContentUnavailableView("Noch keine Fahrzeuge", systemImage: "car",
                                       description: Text("Lege ein Fahrzeug an, um Tankvorgänge zu erfassen."))
            }
            ForEach(vehicles) { v in
                Button { editing = v } label: {
                    HStack {
                        Image(systemName: v.vehicleKind.systemImage).frame(width: 28)
                        VStack(alignment: .leading) {
                            Text(v.name).foregroundStyle(v.active ? .primary : .secondary)
                            Text([v.plate, v.fuel].filter { !$0.isEmpty }.joined(separator: " · "))
                                .font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        if !v.active { Text("inaktiv").font(.caption).foregroundStyle(.secondary) }
                        if sync.target != nil && v.dirty { Image(systemName: "arrow.triangle.2.circlepath").font(.caption).foregroundStyle(.orange) }
                    }
                }
                .tint(.primary)
            }
        }
        .navigationTitle("Fahrzeuge")
        .toolbar {
            Button { creating = true } label: { Label("Fahrzeug anlegen", systemImage: "plus") }
        }
        .sheet(item: $editing) { VehicleEditView(vehicle: $0) }
        .sheet(isPresented: $creating) { VehicleEditView(vehicle: nil) }
    }
}

/// Anlegen/Bearbeiten eines Fahrzeugs.
struct VehicleEditView: View {
    let vehicle: Vehicle?

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(FuelSyncService.self) private var sync
    @Environment(SettingsStore.self) private var settings
    @State private var name = ""
    @State private var plate = ""
    @State private var fuel: FuelKind = .superE10
    /// Treibstoff, der nicht in der Liste steht (z. B. aus der Weboberfläche) – bleibt erhalten.
    @State private var otherFuel: String?
    @State private var kind: VehicleKind = .auto
    @State private var active = true
    @State private var confirmDelete = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Name, z. B. Golf", text: $name)
                    TextField("Kennzeichen, z. B. MZ AB 1234", text: $plate)
                        .textInputAutocapitalization(.characters)
                        .autocorrectionDisabled()
                    Picker("Treibstoff", selection: $fuel) {
                        ForEach(FuelKind.allCases) { Text($0.rawValue).tag($0) }
                    }
                    .onChange(of: fuel) { otherFuel = nil }
                    if let otherFuel {
                        LabeledContent("Bisher", value: otherFuel).foregroundStyle(.secondary)
                    }
                    Picker("Art", selection: $kind) {
                        ForEach(VehicleKind.allCases) { Label($0.title, systemImage: $0.systemImage).tag($0) }
                    }
                    Toggle("Aktiv", isOn: $active)
                } footer: {
                    Text("Getankt wird in \(fuel.unit.title); beim Tanken lässt sich die Einheit trotzdem umschalten (z. B. Plug-in-Hybrid). Inaktive Fahrzeuge erscheinen nicht mehr beim Tanken.")
                }
                if vehicle != nil {
                    Section {
                        Button("Fahrzeug löschen", role: .destructive) { confirmDelete = true }
                    } footer: {
                        Text("Löscht auch alle Tankvorgänge dieses Fahrzeugs – bei eingeschaltetem Abgleich auch im Tracking-Viewer.")
                    }
                }
            }
            .navigationTitle(vehicle == nil ? "Neues Fahrzeug" : "Fahrzeug")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Abbrechen") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Sichern", action: save)
                        .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .confirmationDialog("Fahrzeug und alle seine Tankvorgänge löschen?", isPresented: $confirmDelete,
                                titleVisibility: .visible) {
                Button("Löschen", role: .destructive, action: delete)
            }
            .onAppear(perform: load)
        }
    }

    private func load() {
        guard let v = vehicle else { return }
        name = v.name
        plate = v.plate
        if let k = v.fuelKind { fuel = k } else if !v.fuel.isEmpty { otherFuel = v.fuel }
        kind = v.vehicleKind
        active = v.active
    }

    private func save() {
        let trimmedName = name.trimmingCharacters(in: .whitespaces)
        let trimmedPlate = plate.trimmingCharacters(in: .whitespaces).uppercased()
        if let v = vehicle {
            v.name = trimmedName
            v.plate = trimmedPlate
            v.fuel = otherFuel ?? fuel.rawValue
            v.kind = kind.rawValue
            v.active = active
            if !active && settings.currentVehicleUID == v.uid.uuidString { settings.currentVehicleUID = nil }
            v.touch()
        } else {
            let v = Vehicle(name: trimmedName, plate: trimmedPlate, fuel: fuel, kind: kind)
            v.active = active
            context.insert(v)
        }
        try? context.save()
        sync.changed()
        dismiss()
    }

    private func delete() {
        guard let v = vehicle else { return }
        let uid = v.uid
        let now = Date.now
        // Erst als gelöscht markieren; endgültig entfernt wird nach dem Abgleich (oder sofort, wenn nie übertragen)
        for e in (try? context.fetch(FetchDescriptor<FuelEntry>(predicate: #Predicate { $0.vehicleUID == uid }))) ?? [] {
            e.deletedAt = now
            e.dirty = true
        }
        v.deletedAt = now
        v.dirty = true
        if settings.currentVehicleUID == uid.uuidString { settings.currentVehicleUID = nil }
        try? context.save()
        sync.changed()
        dismiss()
    }
}
