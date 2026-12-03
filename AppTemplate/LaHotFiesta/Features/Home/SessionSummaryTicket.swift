import SwiftUI

struct SessionSummaryTicket: View {
    let stats: Stats

    var body: some View {
        HStack(alignment: .top, spacing: 28) {
            VStack(alignment: .leading, spacing: 8) {
                metric("Net result", Fmt.money(stats.net, signed: true), color: Fiesta.resultColor(stats.net))
                divider
                metric("Sessions in profit", Fmt.percent(stats.winRate))
                divider
                metric("Avg. session", Fmt.duration(stats.avgMinutes))
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            VStack(alignment: .leading, spacing: 8) {
                metric("Budget spent", Fmt.money(stats.spent))
                divider
                metric("Time played", Fmt.duration(stats.minutes))
                divider
                metric("Sessions", "\(stats.count)")
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(16)
        .background {
            TicketOutline()
                .fill(LinearGradient(colors: [Fiesta.plum, Fiesta.card, Fiesta.night],
                                     startPoint: .topLeading, endPoint: .bottomTrailing))
        }
        .overlay {
            TicketOutline()
                .stroke(Fiesta.goldGradient, lineWidth: 1)
                .allowsHitTesting(false)
        }
        .overlay {
            Canvas { context, size in
                let middle = size.width / 2
                let inset = TicketOutline.notchRadius + 5
                let perforation = Path { path in
                    path.move(to: CGPoint(x: middle, y: inset))
                    path.addLine(to: CGPoint(x: middle, y: size.height - inset))
                }
                context.stroke(perforation, with: .color(Fiesta.gold.opacity(0.65)),
                               style: StrokeStyle(lineWidth: 1, lineCap: .round, dash: [2, 4]))
            }
            .allowsHitTesting(false)
        }
        .shadow(color: .black.opacity(0.3), radius: 9, y: 4)
    }

    private var divider: some View {
        Rectangle()
            .fill(Fiesta.gold.opacity(0.2))
            .frame(height: 1)
    }

    private func metric(_ label: LocalizedStringResource, _ value: String, color: Color = .white) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(label)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.white.opacity(0.6))
                .fixedSize(horizontal: false, vertical: true)
            Text(value)
                .font(.system(.title3, design: .rounded).weight(.black))
                .foregroundStyle(color)
                .lineLimit(1, reservesSpace: true)
                .minimumScaleFactor(0.45)
        }
    }
}

private struct TicketOutline: Shape {
    static let notchRadius: CGFloat = 8

    func path(in rect: CGRect) -> Path {
        let corner: CGFloat = 17
        let left = rect.minX
        let right = rect.maxX
        let top = rect.minY
        let bottom = rect.maxY

        return Path { path in
            path.move(to: CGPoint(x: left + corner, y: top))
            path.addArc(center: CGPoint(x: rect.midX, y: top), radius: Self.notchRadius,
                        startAngle: .degrees(180), endAngle: .zero, clockwise: true)
            path.addLine(to: CGPoint(x: right - corner, y: top))
            path.addQuadCurve(to: CGPoint(x: right, y: top + corner), control: CGPoint(x: right, y: top))
            path.addLine(to: CGPoint(x: right, y: bottom - corner))
            path.addQuadCurve(to: CGPoint(x: right - corner, y: bottom), control: CGPoint(x: right, y: bottom))
            path.addArc(center: CGPoint(x: rect.midX, y: bottom), radius: Self.notchRadius,
                        startAngle: .zero, endAngle: .degrees(180), clockwise: true)
            path.addLine(to: CGPoint(x: left + corner, y: bottom))
            path.addQuadCurve(to: CGPoint(x: left, y: bottom - corner), control: CGPoint(x: left, y: bottom))
            path.addLine(to: CGPoint(x: left, y: top + corner))
            path.addQuadCurve(to: CGPoint(x: left + corner, y: top), control: CGPoint(x: left, y: top))
            path.closeSubpath()
        }
    }
}
