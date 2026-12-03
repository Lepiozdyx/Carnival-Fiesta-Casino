import SwiftUI
import Charts

struct HomeView: View {
    @Environment(AppStore.self) private var store
    let logSession: () -> Void

    private struct Point: Identifiable {
        let id: UUID
        let date: Date
        let value: Double
    }

    var body: some View {
        let sessions = store.mySessions
        let stats = Stats(sessions)

        ScrollView {
            VStack(spacing: 18) {
                header

                if let user = store.currentUser {
                    rankStrip(user)
                }

                Button(action: logSession) {
                    Label("Log a session", systemImage: "plus.circle.fill")
                }
                .buttonStyle(FiestaButtonStyle())

                SessionSummaryTicket(stats: stats)

                if sessions.count >= 2 {
                    chart(sessions)
                }

                if let best = stats.best, best.net > 0 {
                    VStack(alignment: .leading, spacing: 10) {
                        SectionTitle(text: "Best session", icon: "🏆")
                        SessionRow(session: best)
                    }
                }

                if !sessions.isEmpty {
                    topSlots(sessions)
                    VStack(alignment: .leading, spacing: 10) {
                        SectionTitle(text: "Recent sessions", icon: "🕒")
                        ForEach(sessions.prefix(3)) { SessionRow(session: $0) }
                    }
                }

                ResponsibleNote()
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 24)
        }
        .background(FiestaBackground())
    }

    private var header: some View {
        VStack(spacing: 6) {
            PapelPicado(flags: 10)
                .frame(height: 54)
                .padding(.horizontal, -16)
            HStack(alignment: .center) {
                FiestaLogo(width: 130)
                Spacer()
                Text("🪅")
                    .font(.system(size: 56))
                    .rotationEffect(.degrees(-10))
                    .shadow(color: Fiesta.pink.opacity(0.6), radius: 14)
            }
        }
    }

    private func rankStrip(_ user: UserAccount) -> some View {
        let rank = String(localized: user.rank.title)
        let progress: Text
        if let next = user.rank.next {
            progress = Text("\(next.threshold - user.visits.count) more visits to \(String(localized: next.title))")
        } else {
            progress = Text("You're at the top of the fiesta!")
        }

        return HStack(spacing: 12) {
            RankMedallion(rank: user.rank, size: 48)
            VStack(alignment: .leading, spacing: 2) {
                Text("\(rank) rank")
                    .font(.system(.headline, design: .rounded).weight(.heavy))
                    .foregroundStyle(Fiesta.goldGradient)
                progress
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.7))
            }
            Spacer()
            VStack(spacing: 0) {
                Text("\(user.visits.count)")
                    .font(.system(.title2, design: .rounded).weight(.black))
                    .foregroundStyle(.white)
                Text("visits").font(.caption2).foregroundStyle(.white.opacity(0.6))
            }
        }
        .fiestaCard(radius: 20, padding: 12)
    }

    private func chart(_ sessions: [GameSession]) -> some View {
        var running = 0.0
        let points: [Point] = sessions.sorted { $0.date < $1.date }.map {
            running += $0.net
            return Point(id: $0.id, date: $0.date, value: running)
        }
        let dateLabel = String(localized: "Date")
        let netLabel = String(localized: "Net")
        return VStack(alignment: .leading, spacing: 12) {
            SectionTitle(text: "Result over time")
            Chart(points) { p in
                AreaMark(x: .value(dateLabel, p.date), y: .value(netLabel, p.value))
                    .foregroundStyle(LinearGradient(colors: [Fiesta.gold.opacity(0.35), Fiesta.gold.opacity(0.0)],
                                                    startPoint: .top, endPoint: .bottom))
                    .interpolationMethod(.catmullRom)
                LineMark(x: .value(dateLabel, p.date), y: .value(netLabel, p.value))
                    .foregroundStyle(Fiesta.gold)
                    .lineStyle(StrokeStyle(lineWidth: 3, lineCap: .round))
                    .interpolationMethod(.catmullRom)
                PointMark(x: .value(dateLabel, p.date), y: .value(netLabel, p.value))
                    .foregroundStyle(Fiesta.resultColor(p.value))
                    .symbolSize(28)
                RuleMark(y: .value(String(localized: "Zero"), 0))
                    .foregroundStyle(.white.opacity(0.25))
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4]))
            }
            .chartXAxis {
                AxisMarks(values: .automatic(desiredCount: 4)) { _ in
                    AxisValueLabel(format: .dateTime.day().month(.abbreviated).locale(Fmt.locale))
                        .foregroundStyle(.white.opacity(0.6))
                }
            }
            .chartYAxis {
                AxisMarks { _ in
                    AxisGridLine().foregroundStyle(.white.opacity(0.08))
                    AxisValueLabel().foregroundStyle(.white.opacity(0.6))
                }
            }
            .frame(height: 190)
        }
        .fiestaCard()
    }

    private func topSlots(_ sessions: [GameSession]) -> some View {
        let grouped = Dictionary(grouping: sessions, by: \.slotID)
            .map { (slot: SlotCatalog.slot($0.key), count: $0.value.count,
                    minutes: $0.value.reduce(0) { $0 + $1.durationMinutes },
                    net: $0.value.reduce(0) { $0 + $1.net }) }
            .sorted { $0.count > $1.count }
            .prefix(3)
        let maxCount = grouped.first?.count ?? 1

        return VStack(alignment: .leading, spacing: 12) {
            SectionTitle(text: "My favorite machines", icon: "🌶️")
            ForEach(Array(grouped), id: \.slot.id) { item in
                HStack(spacing: 12) {
                    SlotThumb(slot: item.slot, size: 40)
                    VStack(alignment: .leading, spacing: 5) {
                        HStack {
                            Text(item.slot.name).font(.subheadline.weight(.bold)).foregroundStyle(.white)
                            Spacer()
                            Text(Fmt.money(item.net, signed: true))
                                .font(.subheadline.weight(.heavy))
                                .foregroundStyle(Fiesta.resultColor(item.net))
                        }
                        GeometryReader { geo in
                            Capsule()
                                .fill(LinearGradient(colors: item.slot.colors.prefix(2).map { $0 }, startPoint: .leading, endPoint: .trailing))
                                .frame(width: geo.size.width * CGFloat(item.count) / CGFloat(maxCount))
                        }
                        .frame(height: 6)
                        Text("\(item.count) sess. · \(Fmt.duration(item.minutes))")
                            .font(.caption2).foregroundStyle(.white.opacity(0.6))
                    }
                }
            }
        }
        .fiestaCard()
    }
}
