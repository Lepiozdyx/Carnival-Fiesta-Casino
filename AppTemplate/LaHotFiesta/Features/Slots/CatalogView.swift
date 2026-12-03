import SwiftUI

// MARK: - Slot artwork

struct ReelSymbolView: View {
    let slot: Slot
    let symbol: String
    let size: CGFloat

    var body: some View {
        Image(decorative: "reel-\(slot.id)-\(symbol)")
            .resizable()
            .scaledToFit()
            .frame(width: size, height: size)
    }
}

struct SlotThumb: View {
    let slot: Slot
    var size: CGFloat = 52
    var body: some View {
        ZStack {
            if let art = slot.artwork {
                Image(uiImage: art).resizable().scaledToFill()
            } else {
                LinearGradient(colors: slot.colors, startPoint: .topLeading, endPoint: .bottomTrailing)
                ReelSymbolView(slot: slot, symbol: slot.hero, size: size * 0.7)
            }
        }
        .frame(width: size, height: size)
        .goldFrame(radius: size * 0.26, lineWidth: 1.2)
    }
}

struct SlotArt: View {
    let slot: Slot
    var showTitle = true
    var heroScale: CGFloat = 0.42

    var body: some View {
        if let art = slot.artwork {
            // Custom illustration supplied in Assets.xcassets as "slot-<id>"
            Color.clear
                .overlay(Image(uiImage: art).resizable().scaledToFill())
                .clipped()
        } else {
            drawnArt
        }
    }

    private var drawnArt: some View {
        GeometryReader { geo in
            let h = geo.size.height
            ZStack {
                LinearGradient(colors: slot.colors, startPoint: .topLeading, endPoint: .bottomTrailing)
                Sunburst(rays: 24, color: .white.opacity(0.07))
                scattered(in: geo.size)
                RadialGradient(colors: [slot.colors[0].opacity(0.8), .clear], center: .center, startRadius: 4, endRadius: h * 0.45)
                ReelSymbolView(slot: slot, symbol: slot.hero, size: h * heroScale)
                    .shadow(color: .black.opacity(0.45), radius: 10, y: 6)
                    .offset(y: showTitle ? -h * 0.08 : 0)
                if showTitle {
                    VStack {
                        Spacer()
                        Text(slot.name.uppercased())
                            .font(.system(size: max(13, h * 0.1), weight: .black, design: .rounded))
                            .foregroundStyle(Fiesta.goldGradient)
                            .shadow(color: Fiesta.red, radius: 0, x: 0, y: 2)
                            .shadow(color: .black.opacity(0.7), radius: 4)
                            .multilineTextAlignment(.center)
                            .lineLimit(2)
                            .minimumScaleFactor(0.6)
                            .padding(.horizontal, 8)
                            .padding(.bottom, h * 0.07)
                    }
                }
            }
        }
    }

    private func scattered(in size: CGSize) -> some View {
        var rng = SeededRandom(string: slot.id)
        let items: [(String, CGFloat, CGFloat, CGFloat, Double)] = (0..<9).map { i in
            (slot.symbols[(i + 1) % slot.symbols.count],
             rng.next() * size.width, rng.next() * size.height,
             size.height * (0.1 + rng.next() * 0.1), rng.next() * 60 - 30)
        }
        return ZStack {
            ForEach(Array(items.enumerated()), id: \.offset) { _, it in
                ReelSymbolView(slot: slot, symbol: it.0, size: it.3)
                    .rotationEffect(.degrees(it.4))
                    .position(x: it.1, y: it.2)
                    .opacity(0.35)
            }
        }
    }
}

// MARK: - Catalog

struct CatalogPanel: View {
    enum Filter: CaseIterable {
        case all, favorites, played, notPlayed, new

        var title: LocalizedStringResource {
            switch self {
            case .all: "All"
            case .favorites: "Favorites"
            case .played: LocalizedStringResource("catalog.filter.played", defaultValue: "Played")
            case .notPlayed: "Not played"
            case .new: "New"
            }
        }

        func includes(_ slot: Slot, prefs: SlotPrefs) -> Bool {
            switch self {
            case .all: true
            case .favorites: prefs.favorite
            case .played: prefs.played
            case .notPlayed: !prefs.played
            case .new: slot.isNew
            }
        }
    }

    static let compactHeight: CGFloat = 76
    static let compactDetent = PresentationDetent.height(compactHeight)

    @Environment(AppStore.self) private var store
    @FocusState private var searchFocused: Bool
    @Binding var detent: PresentationDetent
    @Binding var query: String
    @Binding var filter: Filter

    let openSlot: (Slot) -> Void
    let openPreview: (Slot) -> Void
    let openSessions: () -> Void

    private var slots: [Slot] {
        let search = query.trimmingCharacters(in: .whitespaces)
        return SlotCatalog.all.filter { slot in
            filter.includes(slot, prefs: store.prefs(for: slot.id)) &&
                (search.isEmpty || slot.name.localizedCaseInsensitiveContains(search) ||
                 slot.studio.localizedCaseInsensitiveContains(search))
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                searchBar

                Button(action: openSessions) {
                    ViewThatFits(in: .horizontal) {
                        Label("Sessions", systemImage: "clock.arrow.circlepath")
                        Label("Sessions", systemImage: "clock.arrow.circlepath")
                            .labelStyle(.iconOnly)
                    }
                    .font(.subheadline.weight(.semibold))
                }
                .buttonStyle(.bordered)
                .buttonBorderShape(.capsule)
                .controlSize(.large)
            }
            .padding(.horizontal, 16)
            .padding(.top, 16)
            .padding(.bottom, 12)

            if detent != Self.compactDetent {
                filterBar
                results
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .presentationDetents([Self.compactDetent, .medium, .large], selection: $detent)
        .presentationDragIndicator(.visible)
        .presentationBackgroundInteraction(.enabled(upThrough: .medium))
        .interactiveDismissDisabled()
        .onChange(of: searchFocused) { _, focused in
            if focused { detent = .large }
        }
        .onChange(of: detent) { _, height in
            if height != .large { searchFocused = false }
        }
    }

    private var searchBar: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(Fiesta.gold)
            TextField("Search slots or studios", text: $query, prompt: Text("Search slots"))
                .focused($searchFocused)
                .autocorrectionDisabled()
                .foregroundStyle(.white)
                .submitLabel(.search)
                .onSubmit { searchFocused = false }

            if !query.isEmpty {
                Button("Clear search", systemImage: "xmark.circle.fill") { query = "" }
                    .labelStyle(.iconOnly)
                    .buttonStyle(.plain)
                    .foregroundStyle(.white.opacity(0.65))
                    .frame(minWidth: 28, minHeight: 44)
            }
        }
        .padding(.leading, 12)
        .padding(.trailing, query.isEmpty ? 12 : 6)
        .frame(minWidth: 128, minHeight: 44)
        .background(.black.opacity(0.3), in: .capsule)
        .overlay(Capsule().strokeBorder(Fiesta.gold.opacity(0.3), lineWidth: 1))
    }

    private var filterBar: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                ForEach(Filter.allCases, id: \.self) { option in
                    Button {
                        withAnimation { filter = option }
                    } label: {
                        Chip(title: Text(option.title), selected: filter == option)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 16)
        }
        .scrollIndicators(.hidden)
        .fixedSize(horizontal: false, vertical: true)
        .padding(.bottom, 8)
    }

    private var results: some View {
        let matches = slots
        return ScrollView {
            LazyVStack(spacing: 9) {
                if matches.isEmpty {
                    Text("Nothing here yet 🌵")
                        .foregroundStyle(.white.opacity(0.6))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 40)
                }

                ForEach(matches) { slot in
                    CatalogSlotRow(slot: slot, open: { openSlot(slot) }, preview: { openPreview(slot) })
                }

                ResponsibleNote()
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 12)
        }
        .scrollDismissesKeyboard(.interactively)
        .scrollBounceBehavior(.basedOnSize)
    }
}

private struct CatalogSlotRow: View {
    @Environment(AppStore.self) private var store
    let slot: Slot
    let open: () -> Void
    let preview: () -> Void

    var body: some View {
        let prefs = store.prefs(for: slot.id)

        HStack(spacing: 0) {
            Button {
                store.updatePrefs(slot.id) { $0.favorite.toggle() }
            } label: {
                Image(systemName: prefs.favorite ? "heart.fill" : "heart")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(prefs.favorite ? Fiesta.pink : .white)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel(prefs.favorite ? "Remove from Favorites" : "Add to Favorites")

            Button(action: open) {
                HStack(spacing: 10) {
                    SlotThumb(slot: slot)

                    VStack(alignment: .leading, spacing: 3) {
                        Text(slot.name)
                            .font(.system(.subheadline, design: .rounded).weight(.heavy))
                            .foregroundStyle(.white)
                            .lineLimit(2)
                        Text(slot.studio)
                            .font(.caption2)
                            .foregroundStyle(.white.opacity(0.55))
                        StarRating(rating: prefs.rating, size: 10)
                            .allowsHitTesting(false)

                        if slot.isNew || prefs.played {
                            ViewThatFits(in: .horizontal) {
                                HStack(spacing: 4) { badges(played: prefs.played) }
                                VStack(alignment: .leading, spacing: 3) { badges(played: prefs.played) }
                            }
                        }
                    }

                    Spacer(minLength: 0)
                }
                .padding(.vertical, 8)
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }

            Button(action: preview) {
                Label("Preview", systemImage: "eye.fill")
                    .labelStyle(.iconOnly)
                    .foregroundStyle(Fiesta.gold)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
        }
        .buttonStyle(.plain)
        .background(Fiesta.card.opacity(0.85), in: .rect(cornerRadius: 14))
        .overlay {
            RoundedRectangle(cornerRadius: 14)
                .strokeBorder(Fiesta.gold.opacity(0.25), lineWidth: 1)
                .allowsHitTesting(false)
        }
    }

    @ViewBuilder
    private func badges(played: Bool) -> some View {
        if slot.isNew { badge("NEW", Fiesta.red) }
        if played { badge("✓ PLAYED", Fiesta.teal) }
    }

    private func badge(_ text: LocalizedStringResource, _ color: Color) -> some View {
        Text(text)
            .font(.system(size: 9, weight: .black))
            .foregroundStyle(.white)
            .padding(.horizontal, 6)
            .padding(.vertical, 3)
            .background(Capsule().fill(color))
    }
}

// MARK: - Detail

struct SlotDetailView: View {
    @Environment(AppStore.self) private var store
    let slotID: String
    @State private var preview = false
    @State private var logSession = false
    @State private var note = ""
    @FocusState private var noteFocused: Bool

    var body: some View {
        let slot = SlotCatalog.slot(slotID)
        let p = store.prefs(for: slotID)
        let mine = store.sessions(for: slotID)
        let stats = Stats(mine)

        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                SlotArt(slot: slot, showTitle: false, heroScale: 0.5)
                    .aspectRatio(1, contentMode: .fit)
                    .ornateFrame(radius: 18, band: 10)
                    .shadow(color: slot.colors[0].opacity(0.5), radius: 20, y: 10)

                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text(slot.studio.uppercased())
                            .font(.caption.weight(.heavy)).tracking(2).foregroundStyle(Fiesta.orange)
                        if slot.isNew {
                            Text("NEW").font(.caption2.weight(.black)).padding(.horizontal, 6).padding(.vertical, 3)
                                .background(Capsule().fill(Fiesta.red)).foregroundStyle(.white)
                        }
                    }
                    Text(slot.name)
                        .font(.system(size: 32, weight: .black, design: .rounded))
                        .foregroundStyle(Fiesta.goldGradient)
                    Text(slot.tagline).font(.subheadline).foregroundStyle(.white.opacity(0.75))
                }

                VStack(spacing: 18) {
                    HStack(spacing: 10) {
                        Button { preview = true } label: { Label("Preview", systemImage: "eye.fill") }
                            .buttonStyle(FiestaButtonStyle(size: .slotAction))
                        Button { logSession = true } label: { Label("Log", systemImage: "plus") }
                            .buttonStyle(GhostButtonStyle(minHeight: SlotActionLayout.minHeight))
                            .frame(width: 130)
                    }

                    HStack(spacing: 10) {
                        toggle(p.favorite ? "Favorited" : "Add to favorites", icon: p.favorite ? "heart.fill" : "heart",
                               on: p.favorite, color: Fiesta.pink) { store.updatePrefs(slotID) { $0.favorite.toggle() } }
                        toggle(p.played ? "Played" : "Mark as played", icon: p.played ? "checkmark.circle.fill" : "circle",
                               on: p.played, color: Fiesta.teal) { store.updatePrefs(slotID) { $0.played.toggle() } }
                    }
                }
                .lineLimit(1)
                .minimumScaleFactor(0.78)

                VStack(alignment: .leading, spacing: 10) {
                    Text("My rating").font(.headline).foregroundStyle(.white)
                    StarRating(rating: p.rating, size: 30) { r in
                        store.updatePrefs(slotID) { $0.rating = r }
                    }
                }
                .fiestaCard()

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                    info("RTP", Fmt.percent(slot.rtp / 100, fractionDigits: 1))
                    info("Volatility", String(localized: slot.volatility.title))
                    info("Max win", "x\(Fmt.grouped(slot.maxWin))")
                    info("Reels", "\(slot.reels) × \(slot.rows)")
                }

                VStack(alignment: .leading, spacing: 10) {
                    SectionTitle(text: "Features", icon: "✨")
                    FlowChips(items: slot.features)
                }

                VStack(alignment: .leading, spacing: 10) {
                    SectionTitle(text: "My stats", icon: "📊")
                    if mine.isEmpty {
                        Text("You haven't logged any sessions on this machine yet.")
                            .font(.subheadline).foregroundStyle(.white.opacity(0.6))
                    } else {
                        HStack(spacing: 10) {
                            StatTile(icon: "🎰", value: "\(stats.count)", label: "Sessions")
                            StatTile(icon: "⏱️", value: Fmt.duration(stats.minutes), label: "Time")
                            StatTile(icon: "💰", value: Fmt.money(stats.net, signed: true), label: "Net",
                                     valueColor: Fiesta.resultColor(stats.net))
                        }
                    }
                }

                VStack(alignment: .leading, spacing: 10) {
                    SectionTitle(text: "Personal notes", icon: "📝")
                    TextField("Your observations, limits, impressions…", text: $note, axis: .vertical)
                        .lineLimit(3...8)
                        .focused($noteFocused)
                        .foregroundStyle(.white)
                        .padding(14)
                        .background(RoundedRectangle(cornerRadius: 16).fill(Color.black.opacity(0.3)))
                        .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(Fiesta.gold.opacity(0.3), lineWidth: 1))
                        .onChange(of: note) { _, v in store.updatePrefs(slotID) { $0.note = v } }
                }
            }
            .padding(16)
        }
        .scrollDismissesKeyboard(.interactively)
        .keyboardDone(when: noteFocused) { noteFocused = false }
        .background(FiestaBackground())
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.hidden, for: .navigationBar)
        .onAppear { note = p.note }
        .fullScreenCover(isPresented: $preview) { SlotPreviewView(slot: slot) }
        .sheet(isPresented: $logSession) { SessionFormView(preselectedSlot: slotID) }
    }

    private func toggle(_ title: LocalizedStringKey, icon: String, on: Bool, color: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: icon)
                .font(.system(.subheadline, design: .rounded).weight(.bold))
                .foregroundStyle(on ? .white : color)
                .padding(.vertical, 11)
                .padding(.horizontal, 8)
                .frame(maxWidth: .infinity, minHeight: SlotActionLayout.minHeight)
                .background(Capsule().fill(on ? color : color.opacity(0.12)))
                .overlay(Capsule().strokeBorder(color.opacity(0.6), lineWidth: 1))
        }
        .buttonStyle(.plain)
    }

    private func info(_ label: LocalizedStringResource, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label).textCase(.uppercase).font(.caption2.weight(.heavy)).tracking(1).foregroundStyle(Fiesta.orange)
            Text(value).font(.system(.title3, design: .rounded).weight(.black)).foregroundStyle(.white)
        }
        .fiestaCard(radius: 16, padding: 12)
    }
}

struct FlowChips: View {
    let items: [LocalizedStringResource]
    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 8) { chips }
            VStack(alignment: .leading, spacing: 8) { chips }
        }
    }
    private var chips: some View {
        ForEach(items, id: \.key) { f in
            Text(f)
                .font(.footnote.weight(.bold))
                .foregroundStyle(.white)
                .padding(.horizontal, 12).padding(.vertical, 7)
                .background(Capsule().fill(Color.white.opacity(0.08)))
                .overlay(Capsule().strokeBorder(Fiesta.gold.opacity(0.4), lineWidth: 1))
        }
    }
}
