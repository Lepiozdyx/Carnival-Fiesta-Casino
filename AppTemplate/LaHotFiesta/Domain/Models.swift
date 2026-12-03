import SwiftUI

struct UserAccount: Codable, Identifiable, Hashable {
    var id = UUID()
    var name: String
    var email: String
    var phone: String
    var birthDate: Date
    var passwordHash: String
    var memberNumber: String
    var createdAt = Date()
    var visits: [Visit] = []
    var customDisplayName: String?
    var avatarData: Data?

    var rank: Rank { Rank.forVisits(visits.count) }
    var displayName: String { customDisplayName ?? name }
    var qrPayload: String { "LAHOTFIESTA|MEMBER|\(memberNumber.replacingOccurrences(of: " ", with: ""))|\(id.uuidString.prefix(8))" }
}

struct Visit: Codable, Identifiable, Hashable {
    var id = UUID()
    var date: Date
}

struct GameSession: Codable, Identifiable, Hashable {
    var id = UUID()
    var userID: UUID
    var date: Date
    var slotID: String
    var durationMinutes: Int
    var budget: Double
    var cashOut: Double
    var note: String = ""

    var net: Double { cashOut - budget }
    var slot: Slot { SlotCatalog.slot(slotID) }
}

struct SlotPrefs: Codable, Hashable {
    var favorite = false
    var played = false
    var rating = 0
    var note = ""
}

enum Rank: Int, CaseIterable, Identifiable {
    case amigo, bronce, plata, oro, platino, leyenda

    var id: Int { rawValue }

    var title: LocalizedStringResource {
        switch self {
        case .amigo: "Friend"
        case .bronce: "Bronze"
        case .plata: "Silver"
        case .oro: "Gold"
        case .platino: "Platinum"
        case .leyenda: "Legend"
        }
    }

    var subtitle: LocalizedStringResource {
        switch self {
        case .amigo: "Fiesta guest"
        case .bronce: "Regular guest"
        case .plata: "Friend of the house"
        case .oro: "Life of the party"
        case .platino: "Guest of honor"
        case .leyenda: "Legend of the floor"
        }
    }

    var emoji: String {
        switch self {
        case .amigo: "🌵"
        case .bronce: "🎸"
        case .plata: "🪇"
        case .oro: "🌶️"
        case .platino: "💎"
        case .leyenda: "👑"
        }
    }

    var threshold: Int {
        switch self {
        case .amigo: 0
        case .bronce: 3
        case .plata: 10
        case .oro: 25
        case .platino: 50
        case .leyenda: 100
        }
    }

    var colors: [Color] {
        switch self {
        case .amigo: [Fiesta.teal, Color(hex: 0x0B6E64)]
        case .bronce: [Color(hex: 0xF0A060), Color(hex: 0x8C4A1C)]
        case .plata: [Color(hex: 0xF2F4F8), Color(hex: 0x8D96A8)]
        case .oro: [Color(hex: 0xFFE27A), Fiesta.goldDeep]
        case .platino: [Color(hex: 0xB9F3FF), Fiesta.violet]
        case .leyenda: [Fiesta.gold, Fiesta.red]
        }
    }

    var next: Rank? { Rank(rawValue: rawValue + 1) }

    static func forVisits(_ n: Int) -> Rank {
        allCases.last { n >= $0.threshold } ?? .amigo
    }
}

struct Stats {
    let count: Int
    let minutes: Int
    let spent: Double
    let returned: Double
    let wins: Int
    let best: GameSession?
    let topSlotID: String?

    var net: Double { returned - spent }
    var winRate: Double { count == 0 ? 0 : Double(wins) / Double(count) }
    var avgMinutes: Int { count == 0 ? 0 : minutes / count }

    init(_ sessions: [GameSession]) {
        count = sessions.count
        minutes = sessions.reduce(0) { $0 + $1.durationMinutes }
        spent = sessions.reduce(0) { $0 + $1.budget }
        returned = sessions.reduce(0) { $0 + $1.cashOut }
        wins = sessions.filter { $0.net > 0 }.count
        best = sessions.max { $0.net < $1.net }
        let grouped = Dictionary(grouping: sessions, by: \.slotID)
        topSlotID = grouped.max { $0.value.count < $1.value.count }?.key
    }
}
