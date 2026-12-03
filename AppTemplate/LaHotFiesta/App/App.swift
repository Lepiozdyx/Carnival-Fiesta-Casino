import SwiftUI

struct CarnivalFiestaCasinoApp: View {
    @State private var store = AppStore()

    var body: some View {
        RootView()
            .environment(store)
            .environment(\.colorScheme, .dark)
            .tint(Fiesta.gold)
    }
}

struct RootView: View {
    @Environment(AppStore.self) private var store
    @AppStorage("lhf.companionNoticeAccepted") private var noticeAccepted = false
    @State private var auth: AuthPresentation?
    @State private var activeAuth: AuthPresentation?

    private enum AuthPresentation: String, Identifiable {
        case firstLaunch, profile

        var id: String { rawValue }
    }

    var body: some View {
        ZStack {
            if !noticeAccepted {
                CompanionNoticeView(onAccept: acceptNotice)
            } else if activeAuth == .firstLaunch {
                FiestaBackground()
            } else {
                MainNavigationView(catalogEnabled: activeAuth == nil) { presentAuth(.profile) }
                    .id(store.journalOwnerID)
            }
        }
        .sheet(item: $auth, onDismiss: { activeAuth = nil }) { presentation in
            AuthView(closeTitle: presentation == .firstLaunch ? "Continue as guest" : "Close")
                .presentationDetents([.large])
                .presentationDragIndicator(presentation == .firstLaunch ? .visible : .automatic)
        }
    }

    private func acceptNotice() {
        guard !noticeAccepted, activeAuth == nil else { return }
        if store.currentUser == nil { presentAuth(.firstLaunch) }
        noticeAccepted = true
    }

    private func presentAuth(_ presentation: AuthPresentation) {
        guard activeAuth == nil else { return }
        // Keep the catalog out of the presentation until the sheet finishes dismissing.
        activeAuth = presentation
        auth = presentation
    }
}
