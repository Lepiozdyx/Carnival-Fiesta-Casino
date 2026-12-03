import SwiftUI

// MARK: - Palette

extension Color {
    init(hex: UInt32, alpha: Double = 1) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255,
                  opacity: alpha)
    }
}

enum Fiesta {
    static let night = Color(hex: 0x16041F)
    static let plum = Color(hex: 0x3B0A47)
    static let card = Color(hex: 0x2C0B38)
    static let red = Color(hex: 0xE8262B)
    static let orange = Color(hex: 0xFF7A1A)
    static let gold = Color(hex: 0xFFC94A)
    static let goldDeep = Color(hex: 0xC8891B)
    static let teal = Color(hex: 0x16B8A6)
    static let lime = Color(hex: 0x7FD63A)
    static let sky = Color(hex: 0x2E9BE6)
    static let pink = Color(hex: 0xFF4FA0)
    static let violet = Color(hex: 0x8E44EC)

    static let papel: [Color] = [red, orange, gold, lime, teal, sky, pink, violet]

    static let goldGradient = LinearGradient(
        colors: [Color(hex: 0xFFF3B0), gold, goldDeep, Color(hex: 0xFFE07A)],
        startPoint: .top, endPoint: .bottom)

    static let fireGradient = LinearGradient(
        colors: [gold, orange, red], startPoint: .topLeading, endPoint: .bottomTrailing)

    static func resultColor(_ value: Double) -> Color {
        value > 0 ? lime : (value < 0 ? Color(hex: 0xFF5A5F) : .white.opacity(0.7))
    }
}

// MARK: - Deterministic random (for stable decorative layouts)

struct SeededRandom {
    private var state: UInt64
    init(seed: UInt64) { state = seed &+ 0x9E3779B97F4A7C15 }
    init(string: String) {
        var h: UInt64 = 1469598103934665603
        for b in string.utf8 { h = (h ^ UInt64(b)) &* 1099511628211 }
        self.init(seed: h)
    }
    mutating func next() -> Double {
        state = state &* 6364136223846793005 &+ 1442695040888963407
        return Double((state >> 33) % 1_000_000) / 1_000_000
    }
    mutating func int(_ upper: Int) -> Int { min(upper - 1, Int(next() * Double(upper))) }
}

// MARK: - Backgrounds & decorations

struct FiestaBackground: View {
    var body: some View {
        ZStack {
            LinearGradient(colors: [Fiesta.plum, Fiesta.night], startPoint: .top, endPoint: .bottom)
            RadialGradient(colors: [Fiesta.red.opacity(0.35), .clear], center: .topTrailing, startRadius: 10, endRadius: 460)
            RadialGradient(colors: [Fiesta.teal.opacity(0.16), .clear], center: .bottomLeading, startRadius: 10, endRadius: 420)
            ConfettiLayer(count: 70, seed: 7).opacity(0.3)
        }
        .ignoresSafeArea()
    }
}

struct ConfettiLayer: View {
    var count: Int = 60
    var seed: UInt64 = 42
    var body: some View {
        Canvas { ctx, size in
            var rng = SeededRandom(seed: seed)
            for i in 0..<count {
                let x = rng.next() * size.width
                let y = rng.next() * size.height
                let s = 3 + rng.next() * 5
                let rect = CGRect(x: x, y: y, width: s, height: s * (i % 3 == 0 ? 2.2 : 1))
                let color = Fiesta.papel[i % Fiesta.papel.count]
                var c = ctx
                c.translateBy(x: rect.midX, y: rect.midY)
                c.rotate(by: .degrees(rng.next() * 180))
                let local = rect.offsetBy(dx: -rect.midX, dy: -rect.midY)
                c.fill(i % 2 == 0 ? Path(ellipseIn: local) : Path(local), with: .color(color))
            }
        }
        .allowsHitTesting(false)
    }
}

/// Hanging "papel picado" paper flags — the signature festive garland.
struct PapelPicado: View {
    var flags: Int = 9
    var sag: CGFloat = 16
    var colors: [Color] = Fiesta.papel

    var body: some View {
        Canvas { ctx, size in
            let w = size.width / CGFloat(flags)
            var string = Path()
            string.move(to: CGPoint(x: 0, y: 3))
            string.addQuadCurve(to: CGPoint(x: size.width, y: 3), control: CGPoint(x: size.width / 2, y: 3 + sag * 2))
            ctx.stroke(string, with: .color(.white.opacity(0.55)), lineWidth: 1)

            for i in 0..<flags {
                let t = (CGFloat(i) + 0.5) / CGFloat(flags)
                let top = 3 + sag * 4 * t * (1 - t) * 0.5 * 2
                let x0 = CGFloat(i) * w + 2.5
                let fw = w - 5
                let fh = size.height - top - 2
                guard fh > 8 else { continue }

                var flag = Path()
                flag.move(to: CGPoint(x: x0, y: top))
                flag.addLine(to: CGPoint(x: x0 + fw, y: top))
                flag.addLine(to: CGPoint(x: x0 + fw, y: top + fh * 0.82))
                let teeth = 4
                let tw = fw / CGFloat(teeth)
                for k in 0..<teeth {
                    let right = x0 + fw - CGFloat(k) * tw
                    flag.addLine(to: CGPoint(x: right - tw / 2, y: top + fh))
                    flag.addLine(to: CGPoint(x: right - tw, y: top + fh * 0.82))
                }
                flag.closeSubpath()

                // cut-out pattern
                let cx = x0 + fw / 2
                let cy = top + fh * 0.42
                let r = fw * 0.17
                flag.addEllipse(in: CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2))
                let d = fw * 0.07
                for (dx, dy) in [(-0.32, -0.3), (0.32, -0.3), (-0.32, 0.3), (0.32, 0.3)] {
                    let px = cx + fw * dx, py = cy + fh * dy * 0.9
                    var diamond = Path()
                    diamond.move(to: CGPoint(x: px, y: py - d))
                    diamond.addLine(to: CGPoint(x: px + d, y: py))
                    diamond.addLine(to: CGPoint(x: px, y: py + d))
                    diamond.addLine(to: CGPoint(x: px - d, y: py))
                    diamond.closeSubpath()
                    flag.addPath(diamond)
                }
                let color = colors[i % colors.count]
                ctx.fill(flag, with: .color(color), style: FillStyle(eoFill: true))
            }
        }
        .allowsHitTesting(false)
    }
}

/// Radiating sun rays, used behind slot previews.
struct Sunburst: View {
    var rays: Int = 22
    var color: Color = .white
    var body: some View {
        Canvas { ctx, size in
            let center = CGPoint(x: size.width / 2, y: size.height * 0.32)
            let radius = max(size.width, size.height) * 1.2
            let step = Double.pi * 2 / Double(rays)
            for i in 0..<rays where i % 2 == 0 {
                let a0 = Double(i) * step, a1 = a0 + step
                var p = Path()
                p.move(to: center)
                p.addLine(to: CGPoint(x: center.x + cos(a0) * radius, y: center.y + sin(a0) * radius))
                p.addLine(to: CGPoint(x: center.x + cos(a1) * radius, y: center.y + sin(a1) * radius))
                p.closeSubpath()
                ctx.fill(p, with: .color(color))
            }
        }
        .allowsHitTesting(false)
    }
}

// MARK: - Ornate "talavera" frame for slot artwork

struct TalaveraPattern: View {
    var body: some View {
        Canvas { ctx, size in
            let step: CGFloat = 8
            var i = 0
            var y: CGFloat = 0
            while y < size.height {
                var x: CGFloat = (Int(y / step) % 2 == 0) ? 0 : step / 2
                while x < size.width {
                    let c = [Fiesta.gold, Fiesta.teal, Fiesta.pink, Fiesta.sky][i % 4]
                    var d = Path()
                    d.move(to: CGPoint(x: x + step / 2, y: y))
                    d.addLine(to: CGPoint(x: x + step, y: y + step / 2))
                    d.addLine(to: CGPoint(x: x + step / 2, y: y + step))
                    d.addLine(to: CGPoint(x: x, y: y + step / 2))
                    d.closeSubpath()
                    ctx.fill(d, with: .color(c.opacity(0.85)))
                    x += step
                    i += 1
                }
                y += step
            }
        }
    }
}

struct OrnateFrame: ViewModifier {
    var radius: CGFloat
    var band: CGFloat
    func body(content: Content) -> some View {
        content
            .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: radius, style: .continuous).strokeBorder(Fiesta.goldGradient, lineWidth: 1.5))
            .padding(band)
            .background(
                ZStack {
                    Color(hex: 0x7A1020)
                    TalaveraPattern()
                }
                .clipShape(RoundedRectangle(cornerRadius: radius + band, style: .continuous))
            )
            .overlay(RoundedRectangle(cornerRadius: radius + band, style: .continuous).strokeBorder(Fiesta.goldGradient, lineWidth: 3))
            .overlay(alignment: .topLeading) { corner }
            .overlay(alignment: .topTrailing) { corner }
            .overlay(alignment: .bottomLeading) { corner }
            .overlay(alignment: .bottomTrailing) { corner }
            .shadow(color: .black.opacity(0.4), radius: 8, y: 4)
    }
    private var corner: some View {
        Text("🌺").font(.system(size: band * 1.6)).offset(x: 0, y: 0).allowsHitTesting(false)
    }
}

extension View {
    func ornateFrame(radius: CGFloat = 14, band: CGFloat = 7) -> some View {
        modifier(OrnateFrame(radius: radius, band: band))
    }
}

// MARK: - Modifiers & styles

struct GoldFrame: ViewModifier {
    var radius: CGFloat
    var lineWidth: CGFloat
    func body(content: Content) -> some View {
        content
            .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .strokeBorder(Fiesta.goldGradient, lineWidth: lineWidth)
            )
    }
}

extension View {
    func goldFrame(radius: CGFloat = 18, lineWidth: CGFloat = 2) -> some View {
        modifier(GoldFrame(radius: radius, lineWidth: lineWidth))
    }

    func fiestaCard(radius: CGFloat = 22, padding: CGFloat = 16) -> some View {
        self
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                LinearGradient(colors: [Fiesta.card.opacity(0.96), Color(hex: 0x1E0727).opacity(0.96)],
                               startPoint: .top, endPoint: .bottom)
            )
            .goldFrame(radius: radius, lineWidth: 1)
            .shadow(color: .black.opacity(0.35), radius: 12, y: 6)
    }
}

struct FiestaButtonStyle: ButtonStyle {
    enum Size {
        case standard, compact, slotAction
    }

    var size = Size.standard

    func makeBody(configuration: Configuration) -> some View {
        let verticalPadding: CGFloat = switch size {
        case .standard: 15
        case .compact: 9
        case .slotAction: 11
        }

        return configuration.label
            .font(.system(size == .standard ? .headline : .subheadline, design: .rounded).weight(.heavy))
            .foregroundStyle(Color(hex: 0x3A0B00))
            .padding(.vertical, verticalPadding)
            .padding(.horizontal, size == .compact ? 14 : 20)
            .frame(maxWidth: size == .compact ? nil : .infinity,
                   minHeight: size == .slotAction ? SlotActionLayout.minHeight : nil)
            .background(
                Capsule().fill(LinearGradient(colors: [Color(hex: 0xFFE68A), Fiesta.gold, Fiesta.orange],
                                              startPoint: .top, endPoint: .bottom))
            )
            .overlay(Capsule().strokeBorder(Color.white.opacity(0.55), lineWidth: 1))
            .shadow(color: Fiesta.orange.opacity(0.45), radius: configuration.isPressed ? 2 : 10, y: 4)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.spring(duration: 0.2), value: configuration.isPressed)
    }
}

struct GhostButtonStyle: ButtonStyle {
    var tint: Color = Fiesta.gold
    var minHeight: CGFloat? = nil

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(.subheadline, design: .rounded).weight(.bold))
            .foregroundStyle(tint)
            .padding(.vertical, 11)
            .padding(.horizontal, 16)
            .frame(maxWidth: .infinity, minHeight: minHeight)
            .background(Capsule().fill(tint.opacity(0.12)))
            .overlay(Capsule().strokeBorder(tint.opacity(0.6), lineWidth: 1))
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}

enum SlotActionLayout {
    static let minHeight: CGFloat = 44
}

// MARK: - Reusable pieces

struct FiestaLogo: View {
    let width: CGFloat

    var body: some View {
        Image("fiesta-logo")
            .resizable()
            .scaledToFit()
            .frame(width: width)
    }
}

struct LogoView: View {
    var size: CGFloat = 44
    var body: some View {
        VStack(spacing: -size * 0.08) {
            Text(verbatim: "CARNIVAL")
                .font(.system(size: size * 0.4, weight: .black, design: .rounded))
                .tracking(size * 0.09)
                .foregroundStyle(.white)
            Text(verbatim: "FIESTA")
                .font(.system(size: size, weight: .black, design: .rounded))
                .foregroundStyle(Fiesta.goldGradient)
                .shadow(color: Fiesta.red, radius: 0, x: 0, y: size * 0.06)
                .shadow(color: .black.opacity(0.5), radius: 8, y: 4)
            Text(verbatim: "CASINO")
                .font(.system(size: size * 0.4, weight: .black, design: .rounded))
                .tracking(size * 0.09)
                .foregroundStyle(.white)
        }
        .fixedSize()
    }
}

struct ScreenHeader<Trailing: View>: View {
    let title: LocalizedStringResource
    @ViewBuilder var trailing: Trailing

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            PapelPicado()
                .frame(height: 50)
                .padding(.horizontal, -16)
            HStack {
                Text(title)
                    .font(.system(size: 32, weight: .black, design: .rounded))
                    .foregroundStyle(.white)
                Spacer()
                trailing
            }
        }
    }
}

extension ScreenHeader where Trailing == EmptyView {
    init(title: LocalizedStringResource) {
        self.init(title: title) { EmptyView() }
    }
}

struct SectionTitle: View {
    let text: LocalizedStringResource
    var icon: String? = nil
    var body: some View {
        HStack(spacing: 8) {
            if let icon { Text(icon) }
            Text(text)
                .font(.system(.title3, design: .rounded).weight(.heavy))
                .foregroundStyle(.white)
                .fixedSize(horizontal: false, vertical: true)
                .layoutPriority(1)
            Rectangle()
                .fill(Fiesta.goldGradient)
                .frame(height: 1)
                .opacity(0.5)
        }
    }
}

struct StatTile: View {
    let icon: String
    let value: String
    let label: LocalizedStringResource
    var valueColor: Color = .white

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(icon).font(.title2)
            Text(value)
                .font(.system(.title3, design: .rounded).weight(.black))
                .foregroundStyle(valueColor)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Text(label)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.white.opacity(0.6))
        }
        .fiestaCard(radius: 18, padding: 14)
    }
}

struct FiestaField<Content: View>: View {
    let icon: String
    @ViewBuilder let content: Content

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundStyle(Fiesta.gold)
                .frame(width: 22)
            content
                .autocorrectionDisabled()
                .foregroundStyle(.white)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color.black.opacity(0.3)))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Fiesta.gold.opacity(0.35), lineWidth: 1))
    }
}

extension View {
    func keyboardDone(when isFocused: Bool, action: @escaping () -> Void) -> some View {
        safeAreaInset(edge: .bottom, spacing: 0) {
            if isFocused {
                HStack {
                    Spacer()
                    Button("Done", action: action)
                        .fontWeight(.semibold)
                        .frame(minHeight: 44)
                }
                .padding(.horizontal, 16)
                .background(.regularMaterial)
            }
        }
    }
}

struct StarRating: View {
    let rating: Int
    var size: CGFloat = 12
    var onSelect: ((Int) -> Void)? = nil

    var body: some View {
        HStack(spacing: size * 0.25) {
            ForEach(1...5, id: \.self) { i in
                Image(systemName: i <= rating ? "star.fill" : "star")
                    .font(.system(size: size, weight: .bold))
                    .foregroundStyle(i <= rating ? Fiesta.gold : .white.opacity(0.3))
                    .onTapGesture {
                        onSelect?(i == rating ? 0 : i)
                    }
            }
        }
    }
}

struct Chip: View {
    let title: Text
    let selected: Bool
    var horizontalPadding: CGFloat = 14
    var body: some View {
        title
            .font(.system(.subheadline, design: .rounded).weight(.bold))
            .foregroundStyle(selected ? Color(hex: 0x3A0B00) : .white.opacity(0.85))
            .padding(.horizontal, horizontalPadding)
            .padding(.vertical, 8)
            .background(
                Capsule().fill(selected ? AnyShapeStyle(Fiesta.goldGradient) : AnyShapeStyle(Color.white.opacity(0.08)))
            )
            .overlay(Capsule().strokeBorder(Fiesta.gold.opacity(selected ? 0 : 0.3), lineWidth: 1))
    }
}

struct ResponsibleNote: View {
    var body: some View {
        HStack(spacing: 10) {
            Text("18+")
                .font(.caption.weight(.black))
                .padding(6)
                .background(Circle().strokeBorder(.white.opacity(0.5), lineWidth: 1.5))
            Text("Companion app — not a game. Play responsibly: set your budget in advance and take breaks.")
                .font(.caption2)
        }
        .foregroundStyle(.white.opacity(0.5))
        .padding(.top, 8)
    }
}

// MARK: - Formatting

enum Fmt {
    static var locale: Locale { .autoupdatingCurrent }
    static let currencyCode = "USD"

    static func money(_ v: Double, signed: Bool = false) -> String {
        let s = abs(v).formatted(.currency(code: currencyCode).precision(.fractionLength(0)).locale(locale))
        if v < 0 { return "−\(s)" }
        if signed && v > 0 { return "+\(s)" }
        return s
    }

    static func duration(_ minutes: Int) -> String {
        Duration.seconds(Int64(minutes) * 60)
            .formatted(.units(allowed: [.hours, .minutes], width: .abbreviated).locale(locale))
    }

    static func date(_ d: Date) -> String {
        d.formatted(.dateTime.day().month(.abbreviated).year().locale(locale))
    }

    static func dateTime(_ d: Date) -> String {
        d.formatted(.dateTime.day().month(.abbreviated).hour().minute().locale(locale))
    }

    static func month(_ d: Date) -> String {
        let s = d.formatted(.dateTime.month(.wide).year().locale(locale))
        return s.prefix(1).uppercased(with: locale) + s.dropFirst()
    }

    static func grouped(_ n: Int) -> String {
        n.formatted(.number.locale(locale))
    }

    static func percent(_ ratio: Double, fractionDigits: Int = 0) -> String {
        ratio.formatted(.percent.precision(.fractionLength(fractionDigits)).locale(locale))
    }
}
