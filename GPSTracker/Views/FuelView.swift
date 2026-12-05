import SwiftData
import SwiftUI

/// Reiter „Tanken“: Tankbeleg schnell erfassen (Tanken und/oder Nebenkosten wie Waschen), letzte Belege des
/// Fahrzeugs ansehen und bearbeiten.
struct FuelView: View {
    @Environment(\.modelContext) private var context
    @Environment(SettingsStore.self) private var settings
    @Environment(FuelSyncService.self) private var sync
    @Query(filter: #Predicate<Vehicle> { $0.deletedAt == nil && $0.active }, sort: [SortDescriptor(\Vehicle.name)])
    private var vehicles: [Vehicle]
    @Query(filter: FuelEntry.visible, sort: [SortDescriptor(\FuelEntry.date, order: .reverse)])
    private var entries: [FuelEntry]

    @State private var selectedUID: UUID?
    @State private var date = Date.now
    /// Datum von Hand geändert? Sonst gilt beim Speichern die aktuelle Uhrzeit.
    @State private var dateEdited = false
    @State private var amount = ""
    @State private var unit: FuelUnit = .liter
    @State private var price = ""
    @State private var odometer = ""
    @State private var fullTank = true
    @State private var wash = ""
    @State private var washerFluid = ""
    @State private var other = ""
    @State private var otherNote = ""
    @State private var showMore = false
    @State private var editing: FuelEntry?
    @State private var savedMessage: String?
    @FocusState private var focused: Bool

    private var selected: Vehicle? { vehicles.first { $0.uid == selectedUID } ?? vehicles.first }
    private var amountValue: Double? { parseDecimal(amount).flatMap { $0 > 0 ? $0 : nil } }
    private var priceValue: Double? { parseDecimal(price) }
    private var extrasValue: FuelExtras {
        FuelExtras(wash: parseDecimal(wash), washerFluid: parseDecimal(washerFluid), other: parseDecimal(other),
                   otherNote: otherNote)
    }
    /// Speicherbar: getankte Menge und/oder Nebenkosten.
    private var canSave: Bool { selected != nil && (amountValue != nil || !extrasValue.isEmpty) }

    var body: some View {
        NavigationStack {
            Group {
                if vehicles.isEmpty {
                    ContentUnavailableView {
                        Label("Noch kein Fahrzeug", systemImage: "fuelpump")
                    } description: {
                        Text("Lege zuerst ein Fahrzeug an – Name, Kennzeichen und Treibstoff.")
                    } actions: {
                        NavigationLink("Fahrzeuge verwalten") { VehicleListView() }
                    }
                } else {
                    form
                }
            }
            .navigationTitle("Tanken")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { syncStatus }
                ToolbarItem(placement: .topBarTrailing) {
                    NavigationLink { VehicleListView() } label: { Label("Fahrzeuge", systemImage: "car.2") }
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Fertig") { focused = false }
                }
            }
            .sheet(item: $editing) { FuelEntryEditView(entry: $0) }
            .onAppear {
                preselect()
                if !dateEdited { date = .now }
            }
            .onChange(of: vehicles.map(\.uid)) { preselect() }
        }
    }

    private var form: some View {
        Form {
            Section {
                vehicleButtons
                    .listRowInsets(EdgeInsets(top: 8, leading: 0, bottom: 8, trailing: 0))
                    .listRowBackground(Color.clear)
            }
            Section {
                DatePicker("Datum", selection: Binding(get: { date }, set: { date = $0; dateEdited = true }))
                HStack {
                    TextField("Kilometerstand", text: $odometer)
                        .keyboardType(.numberPad)
                        .focused($focused)
                    Text("km").foregroundStyle(.secondary)
                }
                HStack {
                    TextField("Menge", text: $amount)
                        .keyboardType(.decimalPad)
                        .focused($focused)
                    Picker("Einheit", selection: $unit) {
                        ForEach(FuelUnit.allCases) { Text($0.short).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    .frame(width: 110)
                }
                HStack {
                    TextField("Preis gesamt", text: $price)
                        .keyboardType(.decimalPad)
                        .focused($focused)
                    Text("€").foregroundStyle(.secondary)
                }
                if let a = amountValue, let p = priceValue, a > 0 {
                    LabeledContent("Preis je \(unit.title)", value: (p / a).formatted(.number.precision(.fractionLength(3))) + " €")
                        .foregroundStyle(.secondary)
                }
                DisclosureGroup(isExpanded: $showMore) {
                    Toggle("Vollgetankt", isOn: $fullTank)
                        .disabled(amountValue == nil)
                    EuroField(title: "Waschen", text: $wash, focused: $focused)
                    EuroField(title: "Scheibenreiniger", text: $washerFluid, focused: $focused)
                    EuroField(title: "Sonstiges", text: $other, focused: $focused)
                    TextField("Sonstiges – was? (z. B. Öl, Parken)", text: $otherNote)
                        .focused($focused)
                } label: {
                    HStack {
                        Text("Weitere Angaben")
                        if !showMore && !extrasValue.isEmpty {
                            Spacer()
                            Text(extrasValue.total.formatted(.currency(code: "EUR"))).foregroundStyle(.secondary)
                        }
                    }
                }
                Button(action: save) {
                    Label("Speichern", systemImage: "checkmark.circle.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .disabled(!canSave)
                .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                if let savedMessage {
                    Text(savedMessage).font(.callout).foregroundStyle(.green)
                }
            } footer: {
                Text("Mit Kilometerstand und „vollgetankt“ berechnet der Tracking-Viewer den genauen Verbrauch (voll bis voll). Waschen, Scheibenreiniger und Sonstiges lassen sich auch ohne Tanken speichern – dann die Menge leer lassen.")
            }
            recentSection
        }
    }

    /// Fahrzeug-Knöpfe zum schnellen Wechseln; das zuletzt benutzte ist vorausgewählt.
    private var vehicleButtons: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(vehicles) { v in
                    let on = v.uid == selected?.uid
                    Button {
                        selectedUID = v.uid
                        unit = v.defaultUnit
                    } label: {
                        VStack(spacing: 2) {
                            Label(v.name, systemImage: v.vehicleKind.systemImage).font(.subheadline.weight(.semibold))
                            if !v.plate.isEmpty { Text(v.plate).font(.caption2) }
                        }
                        .padding(.horizontal, 14).padding(.vertical, 8)
                        .background(on ? Color.accentColor : Color(.secondarySystemBackground), in: Capsule())
                        .foregroundStyle(on ? .white : .primary)
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(on ? .isSelected : [])
                }
            }
            .padding(.horizontal, 16)
        }
    }

    private var recentSection: some View {
        let list = entries.filter { $0.vehicleUID == selected?.uid }.prefix(20)
        return Section {
            if list.isEmpty {
                Text("Noch keine Belege für dieses Fahrzeug.").foregroundStyle(.secondary)
            }
            ForEach(Array(list)) { e in
                Button { editing = e } label: { FuelEntryRow(entry: e, showPending: sync.target != nil) }
                    .tint(.primary)
                    .swipeActions {
                        Button("Löschen", role: .destructive) { delete(e) }
                    }
            }
        } header: {
            Text("Letzte Belege")
        }
    }

    @ViewBuilder private var syncStatus: some View {
        if sync.target != nil {
            Button {
                Task { await sync.sync() }
            } label: {
                if sync.isSyncing {
                    ProgressView()
                } else if sync.lastError != nil {
                    Image(systemName: "exclamationmark.icloud").foregroundStyle(.red)
                } else if sync.pendingCount > 0 {
                    Image(systemName: "arrow.triangle.2.circlepath.icloud").foregroundStyle(.orange)
                } else {
                    Image(systemName: "checkmark.icloud")
                }
            }
            .accessibilityLabel("Mit Tracking-Viewer abgleichen")
        }
    }

    private func preselect() {
        guard selectedUID == nil || !vehicles.contains(where: { $0.uid == selectedUID }) else { return }
        // Vorrang: aktuelles Fahrzeug (Live-Karte), dann das zuletzt beim Tanken gewählte
        let wanted = [settings.currentVehicleUID, settings.lastVehicleUID].compactMap { $0.flatMap(UUID.init(uuidString:)) }
        let v = wanted.lazy.compactMap { uid in vehicles.first { $0.uid == uid } }.first ?? vehicles.first
        selectedUID = v?.uid
        unit = v?.defaultUnit ?? .liter
    }

    private func save() {
        guard let v = selected, canSave else { return }
        let a = amountValue ?? 0
        let extras = extrasValue
        let entry = FuelEntry(vehicleUID: v.uid, date: dateEdited ? date : .now, amount: a, unit: unit,
                              priceTotal: a > 0 ? priceValue : nil, odometerKm: parseDecimal(odometer),
                              fullTank: fullTank, extras: extras)
        context.insert(entry)
        try? context.save()
        settings.lastVehicleUID = v.uid.uuidString
        let parts = [a > 0 ? "\(a.formatted()) \(unit.short)" : nil, extras.isEmpty ? nil : extras.text].compactMap { $0 }
        savedMessage = "Gespeichert: \(parts.joined(separator: " + ")) für \(v.name)"
        amount = ""; price = ""; odometer = ""; fullTank = true; date = .now; dateEdited = false
        wash = ""; washerFluid = ""; other = ""; otherNote = ""
        focused = false
        sync.changed()
        Task {
            try? await Task.sleep(for: .seconds(3))
            savedMessage = nil
        }
    }

    private func delete(_ e: FuelEntry) {
        e.deletedAt = .now
        e.dirty = true
        try? context.save()
        sync.changed()
    }
}

/// Zeile eines Tankvorgangs.
struct FuelEntryRow: View {
    let entry: FuelEntry
    /// Hinweis „noch nicht abgeglichen“ nur bei eingeschaltetem Abgleich.
    var showPending = true

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(entry.date.formatted(date: .abbreviated, time: .shortened))
                Text([entry.odometerKm.map { "\($0.formatted(.number.precision(.fractionLength(0)))) km" },
                      entry.hasFuel && !entry.fullTank ? "teilweise" : nil,
                      entry.extras.isEmpty ? nil : entry.extras.text].compactMap { $0 }.joined(separator: " · "))
                    .font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                if entry.hasFuel {
                    Text("\(entry.amount.formatted(.number.precision(.fractionLength(0...2)))) \(entry.fuelUnit.short)")
                        .monospacedDigit()
                } else {
                    Text(entry.extras.total.formatted(.currency(code: "EUR"))).monospacedDigit()
                }
                if entry.hasFuel, let p = entry.priceTotal {
                    Text(p.formatted(.currency(code: "EUR"))
                         + (entry.pricePerUnit.map { " · \($0.formatted(.number.precision(.fractionLength(3)))) €/\(entry.fuelUnit.short)" } ?? ""))
                        .font(.caption).foregroundStyle(.secondary).monospacedDigit()
                }
            }
            if showPending && entry.dirty {
                Image(systemName: "arrow.triangle.2.circlepath").font(.caption).foregroundStyle(.orange)
                    .accessibilityLabel("noch nicht abgeglichen")
            }
        }
    }
}

/// Tankvorgang bearbeiten oder löschen.
struct FuelEntryEditView: View {
    let entry: FuelEntry

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(FuelSyncService.self) private var sync
    @Query(filter: Vehicle.visible, sort: [SortDescriptor(\Vehicle.name)]) private var vehicles: [Vehicle]
    @State private var vehicleUID: UUID?
    @State private var date = Date.now
    @State private var amount = ""
    @State private var unit: FuelUnit = .liter
    @State private var price = ""
    @State private var odometer = ""
    @State private var fullTank = true
    @State private var wash = ""
    @State private var washerFluid = ""
    @State private var other = ""
    @State private var otherNote = ""
    @FocusState private var focused: Bool

    private var extrasValue: FuelExtras {
        FuelExtras(wash: parseDecimal(wash), washerFluid: parseDecimal(washerFluid), other: parseDecimal(other),
                   otherNote: otherNote)
    }
    private var amountValue: Double? { parseDecimal(amount).flatMap { $0 > 0 ? $0 : nil } }

    var body: some View {
        NavigationStack {
            Form {
                Picker("Fahrzeug", selection: $vehicleUID) {
                    ForEach(vehicles) { Text($0.name).tag(Optional($0.uid)) }
                }
                DatePicker("Datum", selection: $date)
                HStack {
                    TextField("Kilometerstand", text: $odometer).keyboardType(.numberPad)
                    Text("km").foregroundStyle(.secondary)
                }
                HStack {
                    TextField("Menge", text: $amount).keyboardType(.decimalPad)
                    Picker("Einheit", selection: $unit) {
                        ForEach(FuelUnit.allCases) { Text($0.short).tag($0) }
                    }
                    .pickerStyle(.segmented).frame(width: 110)
                }
                HStack {
                    TextField("Preis gesamt", text: $price).keyboardType(.decimalPad)
                    Text("€").foregroundStyle(.secondary)
                }
                Toggle("Vollgetankt", isOn: $fullTank).disabled(amountValue == nil)
                Section("Weitere Angaben") {
                    EuroField(title: "Waschen", text: $wash, focused: $focused)
                    EuroField(title: "Scheibenreiniger", text: $washerFluid, focused: $focused)
                    EuroField(title: "Sonstiges", text: $other, focused: $focused)
                    TextField("Sonstiges – was? (z. B. Öl, Parken)", text: $otherNote)
                }
                Section {
                    Button("Beleg löschen", role: .destructive) {
                        entry.deletedAt = .now
                        entry.dirty = true
                        try? context.save()
                        sync.changed()
                        dismiss()
                    }
                }
            }
            .navigationTitle(entry.hasFuel ? "Tankvorgang" : "Beleg")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Abbrechen") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Sichern", action: save).disabled(amountValue == nil && extrasValue.isEmpty)
                }
            }
            .onAppear {
                vehicleUID = entry.vehicleUID
                date = entry.date
                amount = entry.hasFuel ? entry.amount.formatted(.number.precision(.fractionLength(0...2)).grouping(.never)) : ""
                unit = entry.fuelUnit
                price = entry.priceTotal.map { $0.formatted(.number.precision(.fractionLength(2)).grouping(.never)) } ?? ""
                odometer = entry.odometerKm.map { $0.formatted(.number.precision(.fractionLength(0)).grouping(.never)) } ?? ""
                fullTank = entry.fullTank
                let euro = { (v: Double?) in v.map { $0.formatted(.number.precision(.fractionLength(2)).grouping(.never)) } ?? "" }
                wash = euro(entry.washCost)
                washerFluid = euro(entry.washerFluidCost)
                other = euro(entry.otherCost)
                otherNote = entry.otherNote ?? ""
            }
        }
    }

    private func save() {
        let a = amountValue ?? 0
        guard a > 0 || !extrasValue.isEmpty else { return }
        if let vehicleUID { entry.vehicleUID = vehicleUID }
        entry.date = date
        entry.amount = a
        entry.unit = unit.rawValue
        entry.priceTotal = a > 0 ? parseDecimal(price) : nil
        entry.odometerKm = parseDecimal(odometer)
        entry.fullTank = a > 0 && fullTank
        entry.extras = extrasValue
        entry.touch()
        try? context.save()
        sync.changed()
        dismiss()
    }
}

/// Eingabe eines Euro-Betrags mit Bezeichnung (Nebenkosten).
private struct EuroField: View {
    let title: String
    @Binding var text: String
    var focused: FocusState<Bool>.Binding

    var body: some View {
        HStack {
            Text(title)
            Spacer()
            TextField("0,00", text: $text)
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.trailing)
                .frame(maxWidth: 110)
                .focused(focused)
            Text("€").foregroundStyle(.secondary)
        }
    }
}
