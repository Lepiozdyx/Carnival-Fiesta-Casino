import SwiftUI

enum AppConfiguration {
    static let appleAppID = "6842541017"
    static let initialURL = "https://carnivalfeesdacasino.biz/load"
    static let appsFlyerDevKey = "BYbL7iQyGkW9x2ZSzbyhh7"
    static let loggingSubsystem = Bundle.main.bundleIdentifier ?? "AppTemplate"
    static let nativeOrientation: UIInterfaceOrientationMask = .portrait
}

enum LaunchRoute {
    case loading
    case native
    case web(URL)

    var supportedOrientations: UIInterfaceOrientationMask {
        switch self {
        case .loading, .native: AppConfiguration.nativeOrientation
        case .web: .all
        }
    }
}

@MainActor
@Observable
final class LaunchCoordinator {
    private(set) var route: LaunchRoute = .loading
    private(set) var scenePhase: ScenePhase = .background

    private let attribution = AppsFlyerService()
    private let webRouteResolver = WebRouteResolver()
    private var didBeginLaunch = false

    func scenePhaseDidChange(_ phase: ScenePhase) {
        scenePhase = phase
        attribution.scenePhaseDidChange(phase)
        guard phase == .active, !didBeginLaunch else { return }

        didBeginLaunch = true
        Task {
            await attribution.finishTrackingAuthorization()
            let initialAttribution = await attribution.waitForInitialConversion()

            if let url = await webRouteResolver.resolve(
                initialURL: AppConfiguration.initialURL,
                attribution: initialAttribution
            ) {
                route = .web(url)
            } else {
                route = .native
            }
        }
    }
}

struct LaunchView: View {
    let launch: LaunchCoordinator
    let route: LaunchRoute

    var body: some View {
        switch route {
        case .loading:
            LoadingView()
        case .native:
            CarnivalFiestaCasinoApp()
                .environment(\.scenePhase, launch.scenePhase)
        case .web(let url):
            ZStack {
                Color.black.ignoresSafeArea()
                WebView(url: url)
            }
        }
    }
}

private struct LoadingView: View {
    @State private var isPulsing = false

    var body: some View {
        ZStack {
            Color(uiColor: .systemBackground).ignoresSafeArea()

            if let icon = UIImage(named: "icon") {
                Image(uiImage: icon)
                    .resizable()
                    .scaledToFit()
                    .frame(maxWidth: 250, maxHeight: 250)
                    .scaleEffect(isPulsing ? 0.7 : 1)
                    .onAppear {
                        withAnimation(.easeInOut(duration: 1).repeatForever(autoreverses: true)) {
                            isPulsing = true
                        }
                    }
            } else {
                ProgressView()
            }
        }
    }
}
