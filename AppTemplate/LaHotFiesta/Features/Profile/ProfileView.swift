import SwiftUI
import CoreImage.CIFilterBuiltins

enum QRCode {
    static func image(for string: String) -> UIImage? {
        let filter = CIFilter.qrCodeGenerator()
        filter.message = Data(string.utf8)
        filter.correctionLevel = "M"
        guard let output = filter.outputImage?.transformed(by: CGAffineTransform(scaleX: 14, y: 14)),
              let cg = CIContext().createCGImage(output, from: output.extent) else { return nil }
        return UIImage(cgImage: cg)
    }
}

struct RankMedallion: View {
    let rank: Rank
    var size: CGFloat = 84
    var body: some View {
        ZStack {
            Circle()
                .fill(LinearGradient(colors: rank.colors, startPoint: .topLeading, endPoint: .bottomTrailing))
            Circle()
                .strokeBorder(Fiesta.goldGradient, lineWidth: size * 0.05)
            Circle()
                .strokeBorder(.white.opacity(0.35), style: StrokeStyle(lineWidth: 1, dash: [3, 3]))
                .padding(size * 0.1)
            Text(rank.emoji).font(.system(size: size * 0.45))
        }
        .frame(width: size, height: size)
        .shadow(color: rank.colors[0].opacity(0.6), radius: 12)
    }
}

struct RankCard: View {
    let user: UserAccount

    var body: some View {
        let rank = user.rank
        let visits = user.visits.count
        let progress: Double = {
            guard let next = rank.next else { return 1 }
            return Double(visits - rank.threshold) / Double(next.threshold - rank.threshold)
        }()

        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 16) {
                RankMedallion(rank: rank)
                VStack(alignment: .leading, spacing: 3) {
                    Text("YOUR RANK").font(.caption2.weight(.heavy)).tracking(2).foregroundStyle(Fiesta.orange)
                    Text(rank.title)
                        .font(.system(size: 30, weight: .black, design: .rounded))
                        .foregroundStyle(Fiesta.goldGradient)
                    Text(rank.subtitle).font(.subheadline).foregroundStyle(.white.opacity(0.7))
                }
            }

            VStack(alignment: .leading, spacing: 6) {
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.white.opacity(0.1))
                        Capsule()
                            .fill(Fiesta.fireGradient)
                            .frame(width: max(10, geo.size.width * progress))
                    }
                }
                .frame(height: 10)
                HStack {
                    Text("Visits: \(visits)")
                    Spacer()
                    if let next = rank.next {
                        Text("\(next.threshold - visits) to \(String(localized: next.title))")
                    } else {
                        Text("Top rank")
                    }
                }
                .font(.caption.weight(.semibold))
                .foregroundStyle(.white.opacity(0.7))
            }

            HStack(spacing: 0) {
                ForEach(Rank.allCases) { r in
                    VStack(spacing: 4) {
                        Text(r.emoji)
                            .font(.title3)
                            .grayscale(r.rawValue <= rank.rawValue ? 0 : 1)
                            .opacity(r.rawValue <= rank.rawValue ? 1 : 0.35)
                        Text("\(r.threshold)")
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(r == rank ? Fiesta.gold : .white.opacity(0.5))
                    }
                    .frame(maxWidth: .infinity)
                }
            }
        }
        .fiestaCard()
    }
}

struct MemberQRCard: View {
    let user: UserAccount
    var large = false

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                LogoView(size: 20)
                Spacer()
                    Text(user.rank.title)
                        .textCase(.uppercase)
                    .font(.caption.weight(.black))
                    .tracking(1.5)
                    .padding(.horizontal, 10).padding(.vertical, 5)
                    .background(Capsule().fill(LinearGradient(colors: user.rank.colors, startPoint: .leading, endPoint: .trailing)))
                    .foregroundStyle(Color(hex: 0x2A0A00))
            }

            if let img = QRCode.image(for: user.qrPayload) {
                Image(uiImage: img)
                    .interpolation(.none)
                    .resizable()
                    .scaledToFit()
                    .padding(14)
                    .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(.white))
                    .frame(maxWidth: large ? 300 : 210)
                    .overlay(alignment: .center) {
                        Text("🌶️")
                            .font(.system(size: large ? 34 : 24))
                            .padding(4)
                            .background(Circle().fill(.white))
                    }
            }

            VStack(spacing: 2) {
                Text(user.displayName).font(.headline).foregroundStyle(.white)
                Text(user.memberNumber)
                    .font(.system(.subheadline, design: .monospaced).weight(.semibold))
                    .foregroundStyle(Fiesta.gold)
            }
            Text("Show this code at the entrance")
                .font(.caption)
                .foregroundStyle(.white.opacity(0.6))
        }
        .padding(18)
        .frame(maxWidth: .infinity)
        .background(
            ZStack {
                LinearGradient(colors: [Color(hex: 0x6A0F2A), Fiesta.plum, Fiesta.night], startPoint: .topLeading, endPoint: .bottomTrailing)
                ConfettiLayer(count: 30, seed: 3).opacity(0.35)
            }
        )
        .goldFrame(radius: 24, lineWidth: 1.5)
        .shadow(color: Fiesta.red.opacity(0.3), radius: 16, y: 8)
    }
}

struct MemberQRSheet: View {
    @Environment(\.dismiss) private var dismiss
    let user: UserAccount

    var body: some View {
        ZStack {
            FiestaBackground()
            MemberQRCard(user: user, large: true).padding(20)
        }
        .overlay(alignment: .topTrailing) {
            Button("Close", systemImage: "xmark") { dismiss() }
                .labelStyle(.iconOnly)
                .buttonStyle(.bordered)
                .buttonBorderShape(.circle)
                .controlSize(.large)
                .padding(16)
        }
        .presentationDetents([.large])
    }
}

struct ProfileView: View {
    @Environment(AppStore.self) private var store
    let openAuth: () -> Void
    let openEditor: () -> Void

    @State private var showCheckIn = false
    @State private var showQR = false
    @State private var confirmLogout = false
    @State private var confirmDeletion = false
    @State private var showDeletionError = false

    var body: some View {
        ScrollView {
            if let user = store.currentUser {
                VStack(spacing: 18) {
                    ScreenHeader(title: "Profile")

                    Button(action: openEditor) {
                        HStack(spacing: 14) {
                            ProfileAvatar(name: user.displayName, data: user.avatarData, size: 64)
                            VStack(alignment: .leading, spacing: 3) {
                                Text(user.displayName).font(.title3.weight(.bold)).foregroundStyle(.white)
                                Text(user.email).font(.subheadline).foregroundStyle(.white.opacity(0.6))
                                Text("Member since \(Fmt.date(user.createdAt))")
                                    .font(.caption).foregroundStyle(Fiesta.gold.opacity(0.8))
                            }
                            Spacer(minLength: 0)
                            Image(systemName: "pencil")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(Fiesta.gold)
                        }
                        .multilineTextAlignment(.leading)
                        .fiestaCard()
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)

                    Button { showQR = true } label: { MemberQRCard(user: user) }
                        .buttonStyle(.plain)

                    Button {
                        showCheckIn = true
                    } label: {
                        Label(store.visitConfirmedToday ? "Today's visit confirmed" : "Confirm visit",
                              systemImage: store.visitConfirmedToday ? "checkmark.seal.fill" : "mappin.and.ellipse")
                    }
                    .buttonStyle(FiestaButtonStyle())
                    .disabled(store.visitConfirmedToday)
                    .opacity(store.visitConfirmedToday ? 0.6 : 1)

                    RankCard(user: user)

                    if !user.visits.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            SectionTitle(text: "Recent visits", icon: "🎉")
                            ForEach(user.visits.sorted { $0.date > $1.date }.prefix(5)) { v in
                                HStack {
                                    Image(systemName: "checkmark.seal.fill").foregroundStyle(Fiesta.lime)
                                    Text(Fmt.dateTime(v.date)).foregroundStyle(.white)
                                    Spacer()
                                    Text("+1 visit").font(.caption.weight(.bold)).foregroundStyle(Fiesta.gold)
                                }
                                .font(.subheadline)
                            }
                        }
                        .fiestaCard()
                    }

                    VStack(spacing: 10) {
                        Button("Sign out") { confirmLogout = true }
                            .buttonStyle(GhostButtonStyle())
                        Button("Delete account", role: .destructive) { confirmDeletion = true }
                            .buttonStyle(GhostButtonStyle(tint: Color(hex: 0xFF6B6B)))
                    }

                    ResponsibleNote()
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 24)
            } else {
                VStack(spacing: 18) {
                    ScreenHeader(title: "Profile")
                    VStack(alignment: .leading, spacing: 14) {
                        Text("Guest")
                            .font(.title3.weight(.bold))
                        Text("Join the club for a member QR pass, visit check-ins and ranks. Your guest journal stays separate from your account.")
                            .foregroundStyle(.white.opacity(0.75))
                        Button("Sign up or sign in", action: openAuth)
                            .buttonStyle(FiestaButtonStyle())
                    }
                    .fiestaCard()
                    ResponsibleNote()
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 24)
            }
        }
        .background(FiestaBackground())
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showCheckIn) { CheckInView() }
        .sheet(isPresented: $showQR) {
            if let user = store.currentUser { MemberQRSheet(user: user) }
        }
        .confirmationDialog("Sign out?", isPresented: $confirmLogout, titleVisibility: .visible) {
            Button("Sign out", role: .destructive) { store.logout() }
        }
        .alert("Delete account?", isPresented: $confirmDeletion) {
            Button("Cancel", role: .cancel) { }
            Button("Delete account", role: .destructive) {
                do {
                    try store.deleteCurrentAccount()
                } catch {
                    showDeletionError = true
                }
            }
        } message: {
            Text("This permanently deletes your profile, visit history, sessions, favorites, ratings and notes from this device.")
        }
        .alert("Unable to delete account", isPresented: $showDeletionError) {
            Button("OK", role: .cancel) { }
        } message: {
            Text("Your account data is still on this device. Please try again.")
        }
    }
}

struct CheckInView: View {
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var code = ""
    @State private var error: String?
    @State private var success = false
    @FocusState private var codeFocused: Bool

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                PapelPicado().frame(height: 50).padding(.horizontal, -20)
                if success {
                    Text("🎉").font(.system(size: 80))
                    Text("Welcome!")
                        .font(.system(size: 34, weight: .black, design: .rounded))
                        .foregroundStyle(Fiesta.goldGradient)
                    if let user = store.currentUser {
                        Text("Visit recorded. Total visits: \(user.visits.count)\nCurrent rank: \(user.rank.emoji) \(String(localized: user.rank.title))")
                            .multilineTextAlignment(.center)
                            .foregroundStyle(.white.opacity(0.8))
                    }
                    Button("Great") { dismiss() }.buttonStyle(FiestaButtonStyle())
                } else {
                    Text("📍").font(.system(size: 56))
                    Text("Visit check-in")
                        .font(.system(size: 26, weight: .black, design: .rounded))
                        .foregroundStyle(.white)
                    Text("Show your QR code at the entrance and the floor host will give you today's visit code. Every confirmed visit raises your rank.")
                        .font(.subheadline)
                        .multilineTextAlignment(.center)
                        .foregroundStyle(.white.opacity(0.7))

                    TextField("• • • •", text: $code)
                        .keyboardType(.numberPad)
                        .focused($codeFocused)
                        .multilineTextAlignment(.center)
                        .font(.system(size: 38, weight: .black, design: .monospaced))
                        .foregroundStyle(Fiesta.gold)
                        .padding(.vertical, 14)
                        .background(RoundedRectangle(cornerRadius: 18).fill(Color.black.opacity(0.35)))
                        .goldFrame(radius: 18, lineWidth: 1.5)
                        .onChange(of: code) { _, v in code = String(v.filter(\.isNumber).prefix(4)) }

                    if let error {
                        Text(error).font(.footnote.weight(.semibold)).foregroundStyle(Color(hex: 0xFF6B6B))
                            .multilineTextAlignment(.center)
                    }

                    Button("Confirm") {
                        do {
                            try store.confirmVisit(code: code)
                            codeFocused = false
                            withAnimation(.spring) { success = true }
                        } catch {
                            self.error = error.localizedDescription
                        }
                    }
                    .buttonStyle(FiestaButtonStyle())
                    .disabled(code.count < 4)

                    Text("Demo mode: today's code is \(AppStore.visitCode())")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.4))
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
        }
        .scrollDismissesKeyboard(.interactively)
        .keyboardDone(when: codeFocused) { codeFocused = false }
        .background(FiestaBackground())
        .presentationDetents([.large])
    }
}
