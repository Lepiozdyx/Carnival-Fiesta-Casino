import SwiftUI

/// Full-screen notice shown once, before anything else in the app.
struct CompanionNoticeView: View {
    let onAccept: () -> Void

    private let points: [(String, LocalizedStringResource)] = [
        ("notice-no-gambling", "No gambling, betting or real-money play inside the app."),
        ("notice-no-purchases", "No virtual coins, spins, prizes or purchases."),
        ("notice-journal", "Log your casino visits and play sessions, rate machines and keep notes."),
        ("notice-member-qr", "Show your personal member QR code at the casino entrance."),
        ("notice-slot-preview", "Slot previews are illustrations of machines on the casino floor — they can't be played."),
        ("notice-adults", "For adults 18+ only. Please play responsibly."),
    ]

    var body: some View {
        GeometryReader { geometry in
            let compact = geometry.size.height < 700
            let iconSize: CGFloat = compact ? 24 : 28
            ScrollView {
                VStack(spacing: compact ? 10 : 20) {
                    PapelPicado(flags: 10)
                        .frame(height: compact ? 32 : 58)
                        .padding(.horizontal, -20)
                    FiestaLogo(width: compact ? 115 : 156)
                    VStack(spacing: compact ? 6 : 8) {
                        Text("COMPANION APP")
                            .font(.caption.weight(.heavy))
                            .tracking(3)
                            .foregroundStyle(Fiesta.orange)
                        Text("This app is not a game")
                            .font(.system(size: 28, weight: .black, design: .rounded))
                            .foregroundStyle(.white)
                            .multilineTextAlignment(.center)
                        Text("Carnival Fiesta Casino is a companion for guests of the land-based casino. It helps you keep track of your visits — it does not let you play.")
                            .font(.subheadline)
                            .foregroundStyle(.white.opacity(0.75))
                            .multilineTextAlignment(.center)
                    }

                    VStack(alignment: .leading, spacing: compact ? 7 : 14) {
                        ForEach(points, id: \.0) { icon, text in
                            HStack(alignment: .top, spacing: compact ? 10 : 12) {
                                Image(icon)
                                    .resizable()
                                    .scaledToFit()
                                    .frame(width: iconSize, height: iconSize)
                                Text(text)
                                    .font(.subheadline)
                                    .foregroundStyle(.white.opacity(0.9))
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                    }
                    .fiestaCard(padding: compact ? 12 : 16)

                    Button("I understand", action: onAccept)
                        .buttonStyle(FiestaButtonStyle())
                }
                .padding(.horizontal, 20)
                .padding(.bottom, compact ? 16 : 30)
            }
        }
        .background(FiestaBackground())
    }
}
