import SwiftUI

/// Full-screen, screenshot-ready showcase of a slot machine as it appears in the hall.
/// Purely visual: no betting, credits or spins.
struct SlotPreviewView: View {
    let slot: Slot
    @Environment(\.dismiss) private var dismiss
    @State private var showChrome = true
    @State private var glow = false

    private var grid: [[String]] {
        var rng = SeededRandom(string: slot.id + "-reels")
        var g = (0..<slot.rows).map { _ in (0..<slot.reels).map { _ in slot.symbols[rng.int(slot.symbols.count)] } }
        let winRow = slot.rows / 2
        for c in 0..<min(4, slot.reels) { g[winRow][c] = slot.hero }
        return g
    }

    private func isWinning(_ r: Int, _ c: Int) -> Bool { r == slot.rows / 2 && c < min(4, slot.reels) }

    var body: some View {
        GeometryReader { geo in
            let compact = geo.size.height < 700
            ScrollView {
                VStack(spacing: compact ? 10 : 14) {
                    PapelPicado(flags: 10, sag: 18)
                        .frame(height: compact ? 44 : 64)
                    Spacer(minLength: 0)
                    jackpots
                    title
                    reels(width: geo.size.width - 32, maxHeight: compact ? geo.size.height * 0.4 : .infinity)
                    infoBar
                    Spacer(minLength: 0)
                    Text("Preview only · not playable · tap to hide controls")
                        .font(.caption.weight(.semibold))
                        .multilineTextAlignment(.center)
                        .foregroundStyle(.white.opacity(0.85))
                        .padding(.horizontal, 14).padding(.vertical, 8)
                        .background(Capsule().fill(.black.opacity(0.5)))
                        .opacity(showChrome ? 1 : 0)
                        .accessibilityHidden(!showChrome)
                }
                .padding(.horizontal, 16)
                .padding(.top, 4)
                .padding(.bottom, compact ? 12 : 20)
                .frame(minHeight: geo.size.height)
            }
            .scrollIndicators(.hidden)
            .background(background)
        }
        .contentShape(Rectangle())
        .onTapGesture { withAnimation(.easeInOut(duration: 0.25)) { showChrome.toggle() } }
        .overlay(alignment: .topTrailing) {
            if showChrome {
                Button { dismiss() } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 15, weight: .black))
                        .foregroundStyle(.white)
                        .frame(width: 44, height: 44)
                        .background(Circle().fill(.black.opacity(0.5)))
                        .overlay(Circle().strokeBorder(.white.opacity(0.4), lineWidth: 1))
                }
                .padding(.trailing, 16)
                .padding(.top, 8)
                .transition(.opacity)
            }
        }
        .statusBarHidden(!showChrome)
        .onAppear {
            withAnimation(.easeInOut(duration: 1.1).repeatForever(autoreverses: true)) { glow = true }
        }
    }

    // MARK: Pieces

    private var background: some View {
        ZStack {
            LinearGradient(colors: [slot.colors[0], slot.colors.count > 1 ? slot.colors[1] : slot.colors[0], slot.colors.last!, Color.black],
                           startPoint: .top, endPoint: .bottom)
            Sunburst(rays: 28, color: .white.opacity(0.07))
            ConfettiLayer(count: 90, seed: 11).opacity(0.55)
            coins
        }
        .ignoresSafeArea()
    }

    private var coins: some View {
        GeometryReader { geo in
            var rng = SeededRandom(string: slot.id + "-coins")
            let items: [(CGFloat, CGFloat, CGFloat, Double)] = (0..<14).map { _ in
                (rng.next() * geo.size.width, rng.next() * geo.size.height, 18 + rng.next() * 18, rng.next() * 60 - 30)
            }
            ForEach(Array(items.enumerated()), id: \.offset) { _, c in
                GoldCoin(size: c.2)
                    .rotation3DEffect(.degrees(c.3 * 1.5), axis: (x: 0, y: 1, z: 0.2))
                    .position(x: c.0, y: c.1)
                    .opacity(0.85)
            }
        }
    }

    private var jackpots: some View {
        VStack(spacing: 8) {
            jackpotPlate(title: "GRAND", value: slot.grandJackpot, big: true)
            HStack(spacing: 8) {
                jackpotPlate(title: "MAJOR", value: slot.majorJackpot, big: false, tint: Fiesta.violet)
                jackpotPlate(title: "MINOR", value: slot.minorJackpot, big: false, tint: Fiesta.sky)
                jackpotPlate(title: "MINI", value: slot.miniJackpot, big: false, tint: Fiesta.lime)
            }
        }
    }

    private func jackpotPlate(title: LocalizedStringResource, value: Int, big: Bool, tint: Color = Fiesta.red) -> some View {
        VStack(spacing: big ? 2 : 1) {
            Text(title)
                .font(.system(size: big ? 18 : 11, weight: .black, design: .rounded))
                .foregroundStyle(Fiesta.goldGradient)
                .shadow(color: tint, radius: 0, x: 0, y: big ? 2 : 1)
            Text(Fmt.grouped(value))
                .font(.system(size: big ? 30 : 14, weight: .black, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(.white)
                .shadow(color: Fiesta.gold.opacity(glow ? 0.9 : 0.3), radius: big ? 10 : 4)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
        }
        .padding(.vertical, big ? 8 : 6)
        .padding(.horizontal, big ? 26 : 8)
        .frame(maxWidth: big ? nil : .infinity)
        .background(
            LinearGradient(colors: [tint.opacity(0.95), Color(hex: 0x2A0412)], startPoint: .top, endPoint: .bottom)
        )
        .goldFrame(radius: big ? 16 : 10, lineWidth: big ? 3 : 2)
        .shadow(color: .black.opacity(0.4), radius: 6, y: 3)
    }

    private var title: some View {
        HStack(spacing: 8) {
            ReelSymbolView(slot: slot, symbol: slot.hero, size: 44)
                .shadow(color: Fiesta.gold.opacity(0.8), radius: glow ? 16 : 6)
            Text(slot.name.uppercased())
                .font(.system(size: 30, weight: .black, design: .rounded))
                .foregroundStyle(Fiesta.goldGradient)
                .shadow(color: Fiesta.red, radius: 0, x: 0, y: 3)
                .shadow(color: .black.opacity(0.6), radius: 8, y: 4)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
            ReelSymbolView(slot: slot, symbol: slot.hero, size: 44)
                .scaleEffect(x: -1)
                .shadow(color: Fiesta.gold.opacity(0.8), radius: glow ? 16 : 6)
        }
    }

    @ViewBuilder
    private func reels(width: CGFloat, maxHeight: CGFloat) -> some View {
        let spacing: CGFloat = 5
        let cellWidth = (width - 24 - spacing * CGFloat(slot.reels - 1)) / CGFloat(slot.reels)
        let cellHeight = (maxHeight - 24 - spacing * CGFloat(slot.rows - 1)) / CGFloat(slot.rows)
        let cell = min(cellWidth, cellHeight)

        if cell.isFinite && cell > 0 {
            reelGrid(cell: cell, spacing: spacing)
        }
    }

    private func reelGrid(cell: CGFloat, spacing: CGFloat) -> some View {
        let g = grid

        return VStack(spacing: spacing) {
            ForEach(0..<slot.rows, id: \.self) { r in
                HStack(spacing: spacing) {
                    ForEach(0..<slot.reels, id: \.self) { c in
                        let win = isWinning(r, c)
                        ZStack {
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .fill(LinearGradient(colors: win ? [Color(hex: 0x7A2A00), Color(hex: 0x3A0800)] : [Color(hex: 0x2E0A3A), Color(hex: 0x14031C)],
                                                     startPoint: .top, endPoint: .bottom))
                            if win {
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .fill(RadialGradient(colors: [Fiesta.orange.opacity(glow ? 0.9 : 0.4), .clear],
                                                         center: .center, startRadius: 2, endRadius: cell * 0.6))
                            }
                            ReelSymbolView(slot: slot, symbol: g[r][c], size: cell * 0.88)
                                .scaleEffect(win && glow ? 1.08 : 1)
                        }
                        .frame(width: cell, height: cell)
                        .overlay(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .strokeBorder(win ? AnyShapeStyle(Fiesta.goldGradient) : AnyShapeStyle(Color.white.opacity(0.1)),
                                              lineWidth: win ? 2.5 : 1)
                        )
                        .shadow(color: win ? Fiesta.orange.opacity(glow ? 0.9 : 0.3) : .clear, radius: 10)
                    }
                }
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(LinearGradient(colors: [Color(hex: 0x1A0422), Color(hex: 0x0A0110)], startPoint: .top, endPoint: .bottom))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(Fiesta.goldGradient, lineWidth: 5)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 17, style: .continuous).strokeBorder(Fiesta.red.opacity(0.8), lineWidth: 1.5).padding(6)
        )
        .shadow(color: Fiesta.orange.opacity(0.5), radius: 22)
    }

    private var infoBar: some View {
        HStack(spacing: 8) {
            infoPill("RTP", Fmt.percent(slot.rtp / 100, fractionDigits: 1))
            infoPill("Volatility", String(localized: slot.volatility.title))
            infoPill("Max win", "x\(Fmt.grouped(slot.maxWin))")
        }
    }

    private func infoPill(_ k: LocalizedStringResource, _ v: String) -> some View {
        VStack(spacing: 2) {
            Text(k).textCase(.uppercase).font(.system(size: 10, weight: .heavy)).tracking(1).foregroundStyle(Fiesta.gold)
                .lineLimit(1).minimumScaleFactor(0.7)
            Text(v).font(.system(.subheadline, design: .rounded).weight(.black)).foregroundStyle(.white)
                .lineLimit(1).minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(Capsule().fill(.black.opacity(0.45)))
        .overlay(Capsule().strokeBorder(Fiesta.gold.opacity(0.5), lineWidth: 1))
    }
}

struct GoldCoin: View {
    var size: CGFloat
    var body: some View {
        ZStack {
            Circle().fill(LinearGradient(colors: [Color(hex: 0xFFF1A0), Fiesta.gold, Fiesta.goldDeep],
                                         startPoint: .topLeading, endPoint: .bottomTrailing))
            Circle().strokeBorder(Color(hex: 0xA86A10), lineWidth: size * 0.07).padding(size * 0.12)
            Text("$")
                .font(.system(size: size * 0.5, weight: .black, design: .rounded))
                .foregroundStyle(Color(hex: 0xA86A10))
        }
        .frame(width: size, height: size)
        .shadow(color: .black.opacity(0.35), radius: 3, y: 2)
    }
}
