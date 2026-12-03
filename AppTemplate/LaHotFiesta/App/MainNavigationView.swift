import SwiftUI

struct MainNavigationView: View {
    private enum Destination: Hashable {
        case profile, editProfile, sessions, slot(String)
    }

    private enum Sheet: String, Identifiable {
        case catalog, newSession, memberQR, guestQR

        var id: Self { self }
    }

    private enum Action {
        case push(Destination)
        case present(Sheet)
        case preview(Slot)
    }

    @Environment(AppStore.self) private var store
    @State private var path: [Destination] = []
    @State private var sheet: Sheet?
    @State private var preview: Slot?
    @State private var pendingAction: Action?
    @State private var catalogDetent = CatalogPanel.compactDetent
    @State private var catalogHeight = CatalogPanel.compactHeight
    @State private var catalogQuery = ""
    @State private var catalogFilter = CatalogPanel.Filter.all
    @State private var sessionFilter = 0

    let catalogEnabled: Bool
    let openAuth: () -> Void

    private var shouldShowCatalog: Bool { catalogEnabled && path.isEmpty }

    var body: some View {
        NavigationStack(path: $path) {
            HomeView { perform(.present(.newSession)) }
                .safeAreaPadding(.bottom, (catalogDetent == .medium ? catalogHeight : CatalogPanel.compactHeight) + 12)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        Button("Profile", systemImage: "ellipsis") { perform(.push(.profile)) }
                            .labelStyle(.iconOnly)
                    }
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Member QR", systemImage: "qrcode") {
                            perform(.present(store.currentUser == nil ? .guestQR : .memberQR))
                        }
                        .labelStyle(.iconOnly)
                    }
                }
                .navigationDestination(for: Destination.self) { destination in
                    switch destination {
                    case .profile:
                        ProfileView(openAuth: openAuth, openEditor: { perform(.push(.editProfile)) })
                    case .editProfile:
                        if let user = store.currentUser { ProfileEditorView(user: user) }
                    case .sessions: SessionsView(filter: $sessionFilter)
                    case .slot(let id): SlotDetailView(slotID: id)
                    }
                }
        }
        .sheet(item: $sheet, onDismiss: finishSheet, content: sheetContent)
        .fullScreenCover(item: $preview, onDismiss: restoreCatalog) { slot in
            SlotPreviewView(slot: slot)
        }
        .onChange(of: shouldShowCatalog, initial: true) { _, available in
            if available { restoreCatalog() }
        }
    }

    @ViewBuilder
    private func sheetContent(_ item: Sheet) -> some View {
        switch item {
        case .catalog:
            CatalogPanel(detent: $catalogDetent, query: $catalogQuery, filter: $catalogFilter,
                         openSlot: { perform(.push(.slot($0.id))) },
                         openPreview: { perform(.preview($0)) },
                         openSessions: { perform(.push(.sessions)) })
                .onGeometryChange(for: CGFloat.self, of: { $0.size.height }) { height in
                    if catalogDetent == .medium { catalogHeight = height }
                }
        case .newSession:
            SessionFormView()
        case .memberQR:
            if let user = store.currentUser { MemberQRSheet(user: user) }
        case .guestQR:
            NavigationStack {
                VStack(spacing: 16) {
                    Image(systemName: "qrcode")
                        .font(.largeTitle)
                        .foregroundStyle(Fiesta.gold)
                    Text("Sign in to show your member QR code.")
                        .font(.system(.title3, design: .rounded).weight(.heavy))
                    Button("Profile") {
                        pendingAction = .push(.profile)
                        sheet = nil
                    }
                    .buttonStyle(FiestaButtonStyle())
                }
                .multilineTextAlignment(.center)
                .padding(24)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(FiestaBackground())
                .navigationTitle("Member QR")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Close") { sheet = nil }
                    }
                }
            }
            .presentationDetents([.medium, .large])
        }
    }

    private func perform(_ action: Action) {
        guard pendingAction == nil else { return }
        if sheet == .catalog {
            // Present the next destination once the catalog has left the screen.
            pendingAction = action
            var transaction = Transaction()
            transaction.disablesAnimations = true
            withTransaction(transaction) { sheet = nil }
            return
        }
        switch action {
        case .push(let destination): path.append(destination)
        case .present(let item): sheet = item
        case .preview(let slot): preview = slot
        }
    }

    private func finishSheet() {
        if let action = pendingAction {
            pendingAction = nil
            perform(action)
        } else {
            restoreCatalog()
        }
    }

    private func restoreCatalog() {
        guard shouldShowCatalog, sheet == nil, preview == nil, pendingAction == nil else { return }
        sheet = .catalog
    }
}
