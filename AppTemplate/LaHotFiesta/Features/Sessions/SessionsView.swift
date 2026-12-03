import SwiftUI

struct SessionRow: View {
    let session: GameSession

    var body: some View {
        HStack(spacing: 12) {
            SlotThumb(slot: session.slot, size: 52)
            VStack(alignment: .leading, spacing: 3) {
                Text(session.slot.name)
                    .font(.system(.headline, design: .rounded))
                    .foregroundStyle(.white)
                Text("\(Fmt.dateTime(session.date)) · \(Fmt.duration(session.durationMinutes))")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.6))
            }
            Spacer(minLength: 4)
            VStack(alignment: .trailing, spacing: 3) {
                Text(Fmt.money(session.net, signed: true))
                    .font(.system(.headline, design: .rounded).weight(.heavy))
                    .foregroundStyle(Fiesta.resultColor(session.net))
                Text("budget \(Fmt.money(session.budget))")
                    .font(.caption2)
                    .foregroundStyle(.white.opacity(0.5))
            }
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Fiesta.card.opacity(0.9)))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Fiesta.gold.opacity(0.25), lineWidth: 1))
    }
}

struct SessionsView: View {
    @Environment(AppStore.self) private var store
    @State private var editing: GameSession?
    @State private var showNew = false
    @Binding var filter: Int
    private let filters: [LocalizedStringResource] = ["All", "In profit", "At a loss"]

    private var filtered: [GameSession] {
        store.mySessions.filter {
            switch filter {
            case 1: $0.net > 0
            case 2: $0.net < 0
            default: true
            }
        }
    }

    private var groups: [(month: Date, items: [GameSession])] {
        let cal = Calendar.current
        let dict = Dictionary(grouping: filtered) {
            cal.date(from: cal.dateComponents([.year, .month], from: $0.date)) ?? $0.date
        }
        return dict.keys.sorted(by: >).map { ($0, dict[$0]!.sorted { $0.date > $1.date }) }
    }

    var body: some View {
        List {
            Group {
                ScreenHeader(title: "My sessions") {
                    Button { showNew = true } label: {
                        Image(systemName: "plus")
                            .font(.title3.weight(.black))
                            .foregroundStyle(Color(hex: 0x3A0B00))
                            .frame(width: 44, height: 44)
                            .background(Circle().fill(Fiesta.goldGradient))
                    }
                    .buttonStyle(.plain)
                }

                HStack(spacing: 8) {
                    ForEach(Array(filters.enumerated()), id: \.offset) { i, title in
                        Chip(title: Text(title), selected: filter == i)
                            .onTapGesture { withAnimation { filter = i } }
                    }
                    Spacer()
                }
            }
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
            .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 8, trailing: 16))

            if filtered.isEmpty {
                emptyState
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
            }

            ForEach(groups, id: \.month) { group in
                Section {
                    ForEach(group.items) { s in
                        SessionRow(session: s)
                            .contentShape(Rectangle())
                            .onTapGesture { editing = s }
                            .swipeActions {
                                Button(role: .destructive) { store.delete(s) } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                            .listRowBackground(Color.clear)
                            .listRowSeparator(.hidden)
                            .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 16))
                    }
                } header: {
                    let net = group.items.reduce(0) { $0 + $1.net }
                    HStack {
                        Text(Fmt.month(group.month))
                        Spacer()
                        Text(Fmt.money(net, signed: true)).foregroundStyle(Fiesta.resultColor(net))
                    }
                    .font(.system(.subheadline, design: .rounded).weight(.heavy))
                    .foregroundStyle(Fiesta.gold)
                    .textCase(nil)
                }
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .background(FiestaBackground())
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showNew) { SessionFormView() }
        .sheet(item: $editing) { SessionFormView(existing: $0) }
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Text("🎰").font(.system(size: 56))
            Text("No sessions yet")
                .font(.system(.title3, design: .rounded).weight(.heavy))
                .foregroundStyle(.white)
            Text("Log every session — machine, time, budget and result — to see honest stats about your play.")
                .font(.subheadline)
                .multilineTextAlignment(.center)
                .foregroundStyle(.white.opacity(0.6))
            Button("Log your first session") { showNew = true }
                .buttonStyle(FiestaButtonStyle(size: .compact))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 30)
    }
}

struct SessionFormView: View {
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    var existing: GameSession?
    var preselectedSlot: String?

    @State private var date = Date()
    @State private var slotID = SlotCatalog.all[0].id
    @State private var minutes = 60
    @State private var budget = ""
    @State private var cashOut = ""
    @State private var note = ""
    @State private var loaded = false
    @FocusState private var focusedField: Field?

    private enum Field: Hashable { case budget, cashOut, note }

    private func parse(_ s: String) -> Double? {
        Double(s.replacingOccurrences(of: ",", with: ".").filter { $0.isNumber || $0 == "." })
    }

    private var net: Double? {
        guard let b = parse(budget), let c = parse(cashOut) else { return nil }
        return c - b
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Machine") {
                    Picker("Slot", selection: $slotID) {
                        ForEach(SlotCatalog.all) { slot in
                            Text(verbatim: slot.name).tag(slot.id)
                        }
                    }
                    .pickerStyle(.navigationLink)
                    DatePicker("Date & time", selection: $date, in: ...Date.now)
                }

                Section("Duration") {
                    Stepper(value: $minutes, in: 5...720, step: 5) {
                        Text(Fmt.duration(minutes)).font(.headline)
                    }
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach([30, 60, 90, 120, 180], id: \.self) { m in
                                Chip(title: Text(Fmt.duration(m)), selected: minutes == m, horizontalPadding: 7)
                                    .onTapGesture { minutes = m }
                            }
                        }
                    }
                    .listRowBackground(Color.clear)
                }

                Section {
                    LabeledContent("Budget") {
                        TextField("0", text: $budget)
                            .keyboardType(.decimalPad)
                            .focused($focusedField, equals: .budget)
                            .multilineTextAlignment(.trailing)
                    }
                    LabeledContent("Cash-out") {
                        TextField("0", text: $cashOut)
                            .keyboardType(.decimalPad)
                            .focused($focusedField, equals: .cashOut)
                            .multilineTextAlignment(.trailing)
                    }
                    if let net {
                        LabeledContent("Result") {
                            Text(Fmt.money(net, signed: true))
                                .font(.headline.weight(.heavy))
                                .foregroundStyle(Fiesta.resultColor(net))
                        }
                    }
                } header: {
                    Text("Budget & result")
                } footer: {
                    Text("Cash-out is the amount you left with at the end of the session. The result is calculated automatically.")
                }

                Section("Note") {
                    TextField("How did it go?", text: $note, axis: .vertical)
                        .lineLimit(2...5)
                        .focused($focusedField, equals: .note)
                }

                if let existing {
                    Section {
                        Button("Delete session", role: .destructive) {
                            store.delete(existing)
                            dismiss()
                        }
                    }
                }
            }
            .keyboardDone(when: focusedField != nil) { focusedField = nil }
            .scrollContentBackground(.hidden)
            .background(FiestaBackground())
            .navigationTitle(existing == nil ? "New session" : "Edit session")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save)
                        .fontWeight(.bold)
                        .disabled(parse(budget) == nil)
                }
            }
            .onAppear(perform: load)
        }
    }

    private func load() {
        guard !loaded else { return }
        loaded = true
        if let s = existing {
            date = s.date
            slotID = s.slotID
            minutes = s.durationMinutes
            budget = String(format: "%.0f", s.budget)
            cashOut = String(format: "%.0f", s.cashOut)
            note = s.note
        } else if let preselectedSlot {
            slotID = preselectedSlot
        }
    }

    private func save() {
        guard let b = parse(budget) else { return }
        var s = existing ?? GameSession(userID: store.journalOwnerID, date: date, slotID: slotID,
                                        durationMinutes: minutes, budget: b, cashOut: 0)
        s.date = date
        s.slotID = slotID
        s.durationMinutes = minutes
        s.budget = b
        s.cashOut = parse(cashOut) ?? 0
        s.note = note
        store.upsert(s)
        dismiss()
    }
}
