import Foundation
import Observation
import CryptoKit

enum AuthError: LocalizedError {
    case emptyName, badEmail, shortPassword, passwordMismatch, underage, rulesNotAccepted, emailTaken, wrongCredentials

    var errorDescription: String? {
        switch self {
        case .emptyName: String(localized: "Please enter your name.")
        case .badEmail: String(localized: "Please check your email address.")
        case .shortPassword: String(localized: "Password must be at least 6 characters.")
        case .passwordMismatch: String(localized: "Passwords don't match.")
        case .underage: String(localized: "You must be 18 or older to register.")
        case .rulesNotAccepted: String(localized: "Please accept the club rules.")
        case .emailTaken: String(localized: "This email is already registered.")
        case .wrongCredentials: String(localized: "Incorrect email or password.")
        }
    }
}

enum VisitError: LocalizedError {
    case invalidCode, alreadyConfirmed
    var errorDescription: String? {
        switch self {
        case .invalidCode: String(localized: "Invalid visit code. Ask the floor host for today's code.")
        case .alreadyConfirmed: String(localized: "Today's visit is already confirmed. See you tomorrow!")
        }
    }
}

@Observable
final class AppStore {
    private enum ProfileUpdateError: Error { case inactiveAccount }

    private(set) var users: [UserAccount] = []
    private(set) var sessions: [GameSession] = []
    private(set) var prefs: [String: SlotPrefs] = [:]
    private(set) var currentUserID: UUID?

    private struct Snapshot: Codable {
        var users: [UserAccount]
        var sessions: [GameSession]
        var prefs: [String: SlotPrefs]
    }

    private let fileURL = URL.documentsDirectory.appending(path: "lahotfiesta-data.json")
    private let currentUserKey = "lhf.currentUser"
    private static let guestDataID = UUID(uuid: (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0))
    private static let reviewEmail = "test@fiesta.com"
    private static let reviewPasswordHash = hash("111111", salt: reviewEmail)

    init() {
        load()
        if let raw = UserDefaults.standard.string(forKey: currentUserKey),
           let id = UUID(uuidString: raw),
           users.contains(where: { $0.id == id }) {
            currentUserID = id
        }
        #if DEBUG
        // Launch with `-demoUser` to get a ready-made account with history (for screenshots / QA).
        if ProcessInfo.processInfo.arguments.contains("-demoUser"), currentUserID == nil {
            let email = users.first { $0.email == "demo@lahotfiesta.app" }?.email ?? "demo@fiesta.com"
            let password = "fiesta123"
            if (try? login(email: email, password: password)) == nil {
                try? createDemoAccount(name: "María López", email: email, passwordHash: Self.hash(password, salt: email))
            }
        }
        #endif
    }

    // MARK: Current user

    var currentUser: UserAccount? {
        guard let currentUserID else { return nil }
        return users.first { $0.id == currentUserID }
    }

    var mySessions: [GameSession] {
        sessions.filter { $0.userID == journalOwnerID }.sorted { $0.date > $1.date }
    }

    var journalOwnerID: UUID { currentUserID ?? Self.guestDataID }

    func sessions(for slotID: String) -> [GameSession] {
        mySessions.filter { $0.slotID == slotID }
    }

    func updateProfile(userID: UUID, displayName: String, avatarData: Data?) throws {
        guard currentUserID == userID, let index = users.firstIndex(where: { $0.id == userID }) else {
            throw ProfileUpdateError.inactiveAccount
        }
        let name = displayName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { throw AuthError.emptyName }

        var updated = snapshot
        updated.users[index].customDisplayName = name == updated.users[index].name ? nil : name
        updated.users[index].avatarData = avatarData
        try commit(updated)
    }

    // MARK: Auth

    func register(name: String, email: String, phone: String, birthDate: Date,
                  password: String, confirm: String, acceptedRules: Bool) throws {
        let name = name.trimmingCharacters(in: .whitespaces)
        let email = email.trimmingCharacters(in: .whitespaces).lowercased()
        guard !name.isEmpty else { throw AuthError.emptyName }
        guard email.contains("@"), email.contains(".") else { throw AuthError.badEmail }
        guard password.count >= 6 else { throw AuthError.shortPassword }
        guard password == confirm else { throw AuthError.passwordMismatch }
        let age = Calendar.current.dateComponents([.year], from: birthDate, to: .now).year ?? 0
        guard age >= 18 else { throw AuthError.underage }
        guard acceptedRules else { throw AuthError.rulesNotAccepted }
        guard email != Self.reviewEmail, !users.contains(where: { $0.email == email }) else {
            throw AuthError.emailTaken
        }

        let user = UserAccount(name: name, email: email, phone: phone, birthDate: birthDate,
                               passwordHash: Self.hash(password, salt: email), memberNumber: Self.makeMemberNumber())
        var updated = snapshot
        updated.users.append(user)
        try commit(updated)
        setCurrent(user.id)
    }

    func login(email: String, password: String) throws {
        let email = email.trimmingCharacters(in: .whitespaces).lowercased()
        let passwordHash = Self.hash(password, salt: email)
        if let user = users.first(where: { $0.email == email && $0.passwordHash == passwordHash }) {
            setCurrent(user.id)
        } else if email == Self.reviewEmail, passwordHash == Self.reviewPasswordHash {
            try createDemoAccount(name: "Fiesta Reviewer", email: email, passwordHash: passwordHash)
        } else {
            throw AuthError.wrongCredentials
        }
    }

    func logout() { setCurrent(nil) }

    func deleteCurrentAccount() throws {
        guard let id = currentUserID else { return }
        var updated = snapshot
        updated.users.removeAll { $0.id == id }
        updated.sessions.removeAll { $0.userID == id }
        updated.prefs = updated.prefs.filter { !$0.key.hasPrefix("\(id.uuidString)|") }
        try commit(updated)
        logout()
    }

    private func setCurrent(_ id: UUID?) {
        currentUserID = id
        UserDefaults.standard.set(id?.uuidString, forKey: currentUserKey)
    }

    private static func hash(_ password: String, salt: String) -> String {
        SHA256.hash(data: Data((salt + "::" + password).utf8)).map { String(format: "%02x", $0) }.joined()
    }

    private static func makeMemberNumber() -> String {
        let digits = (0..<8).map { _ in String(Int.random(in: 0...9)) }.joined()
        return "LHF " + digits.prefix(4) + " " + digits.suffix(4)
    }

    // MARK: Visits & rank

    /// Daily rotating visit code that the casino host gives to guests at the desk.
    /// In production this would be verified by the casino's server.
    static func visitCode(for date: Date = .now) -> String {
        let c = Calendar.current.dateComponents([.year, .month, .day], from: date)
        let v = (((c.month ?? 1) * 31 + (c.day ?? 1)) * 7919 + (c.year ?? 2026) * 31) % 10000
        return String(format: "%04d", v)
    }

    var visitConfirmedToday: Bool {
        currentUser?.visits.contains { Calendar.current.isDateInToday($0.date) } ?? false
    }

    func confirmVisit(code: String) throws {
        guard let idx = users.firstIndex(where: { $0.id == currentUserID }) else { return }
        guard !visitConfirmedToday else { throw VisitError.alreadyConfirmed }
        guard code.trimmingCharacters(in: .whitespaces) == Self.visitCode() else { throw VisitError.invalidCode }
        users[idx].visits.append(Visit(date: .now))
        save()
    }

    // MARK: Sessions

    func upsert(_ session: GameSession) {
        guard session.userID == journalOwnerID else { return }
        if let i = sessions.firstIndex(where: { $0.id == session.id }) {
            sessions[i] = session
        } else {
            sessions.append(session)
        }
        updatePrefs(session.slotID) { $0.played = true }
    }

    func delete(_ session: GameSession) {
        guard session.userID == journalOwnerID else { return }
        sessions.removeAll { $0.id == session.id }
        save()
    }

    // MARK: Slot prefs

    private static func prefsKey(ownerID: UUID, slotID: String) -> String { "\(ownerID.uuidString)|\(slotID)" }

    func prefs(for slotID: String) -> SlotPrefs {
        prefs[Self.prefsKey(ownerID: journalOwnerID, slotID: slotID)] ?? SlotPrefs()
    }

    func updatePrefs(_ slotID: String, _ change: (inout SlotPrefs) -> Void) {
        change(&prefs[Self.prefsKey(ownerID: journalOwnerID, slotID: slotID), default: SlotPrefs()])
        save()
    }

    // MARK: Demo data (handy for screenshots)

    private func createDemoAccount(name: String, email: String, passwordHash: String) throws {
        let calendar = Calendar.current
        let birthDate = calendar.date(byAdding: .year, value: -30, to: .now) ?? .now
        var user = UserAccount(name: name, email: email, phone: "", birthDate: birthDate,
                               passwordHash: passwordHash, memberNumber: Self.makeMemberNumber())
        var updated = snapshot
        var rng = SeededRandom(string: user.id.uuidString)
        let slots = SlotCatalog.all
        for i in 0..<16 {
            let daysAgo = 1 + Int(Double(i) * 4.3) + rng.int(3)
            let day = calendar.date(byAdding: .day, value: -daysAgo, to: .now) ?? .now
            let date = calendar.date(bySettingHour: 18 + rng.int(5), minute: [0, 15, 30, 45][rng.int(4)], second: 0, of: day) ?? day
            let slot = slots[[0, 2, 0, 5, 7, 11, 1, 0][rng.int(8)]]
            let budget = Double([50, 80, 100, 150, 200, 250][rng.int(6)])
            let factor = rng.next() < 0.42 ? 1 + rng.next() * 2.2 : rng.next() * 0.9
            let s = GameSession(userID: user.id, date: date, slotID: slot.id,
                                durationMinutes: 20 + rng.int(12) * 10,
                                budget: budget, cashOut: (budget * factor).rounded())
            updated.sessions.append(s)
            updated.prefs[Self.prefsKey(ownerID: user.id, slotID: slot.id), default: SlotPrefs()].played = true
            if user.visits.count < 12, !user.visits.contains(where: { calendar.isDate($0.date, inSameDayAs: date) }) {
                user.visits.append(Visit(date: date))
            }
        }
        let chili = Self.prefsKey(ownerID: user.id, slotID: "chili-fuego")
        updated.prefs[chili, default: SlotPrefs()].favorite = true
        updated.prefs[chili, default: SlotPrefs()].rating = 5
        updated.prefs[chili, default: SlotPrefs()].note = String(localized: "Best in the evening. I set a session limit and stick to it.")
        let mariachi = Self.prefsKey(ownerID: user.id, slotID: "mariachi-gold")
        updated.prefs[mariachi, default: SlotPrefs()].favorite = true
        updated.prefs[mariachi, default: SlotPrefs()].rating = 4
        updated.prefs[Self.prefsKey(ownerID: user.id, slotID: "fiesta-fortune"), default: SlotPrefs()].rating = 5
        updated.prefs[Self.prefsKey(ownerID: user.id, slotID: "taco-bonanza"), default: SlotPrefs()].rating = 3
        user.visits.sort { $0.date < $1.date }
        updated.users.append(user)
        try commit(updated)
        setCurrent(user.id)
    }

    // MARK: Persistence

    private func load() {
        guard let data = try? Data(contentsOf: fileURL),
              let snap = try? JSONDecoder().decode(Snapshot.self, from: data) else { return }
        apply(snap)
    }

    private var snapshot: Snapshot { Snapshot(users: users, sessions: sessions, prefs: prefs) }

    private func save() {
        try? write(snapshot)
    }

    private func commit(_ snapshot: Snapshot) throws {
        try write(snapshot)
        apply(snapshot)
    }

    private func write(_ snapshot: Snapshot) throws {
        let data = try JSONEncoder().encode(snapshot)
        try data.write(to: fileURL, options: [.atomic, .completeFileProtection])
    }

    private func apply(_ snapshot: Snapshot) {
        users = snapshot.users
        sessions = snapshot.sessions
        prefs = snapshot.prefs
    }
}
