import SwiftUI

enum Volatility: String, Codable {
    case low, medium, high
    var title: LocalizedStringResource {
        switch self {
        case .low: "Low"
        case .medium: "Medium"
        case .high: "High"
        }
    }
}

struct Slot: Identifiable {
    let id: String
    let name: String
    let studio: String
    let tagline: LocalizedStringResource
    let symbols: [String]
    let palette: [UInt32]
    let reels: Int
    let rows: Int
    let rtp: Double
    let volatility: Volatility
    let maxWin: Int
    let features: [LocalizedStringResource]
    let grandJackpot: Int
    let isNew: Bool

    var hero: String { symbols[0] }
    var colors: [Color] { palette.map { Color(hex: $0) } }
    /// Optional illustration from the asset catalog, named "slot-<id>" (e.g. "slot-chili-fuego").
    var artwork: UIImage? { UIImage(named: "slot-\(id)") }
    var majorJackpot: Int { grandJackpot / 20 }
    var minorJackpot: Int { grandJackpot / 400 }
    var miniJackpot: Int { grandJackpot / 4000 }
}

enum SlotCatalog {
    static func slot(_ id: String) -> Slot {
        all.first { $0.id == id } ?? all[0]
    }

    static let all: [Slot] = [
        Slot(id: "chili-fuego", name: "Chili Fuego", studio: "Cactus Reels",
             tagline: "Fiery peppers set the reels ablaze — any chili can turn into a multiplier.",
             symbols: ["chili", "bell-pepper", "flame", "taco", "coin-pouch", "ace", "crown", "lemon"],
             palette: [0xFF7A1A, 0xE8262B, 0x5A0A1E], reels: 5, rows: 4,
             rtp: 96.3, volatility: .high, maxWin: 5000,
             features: ["Hold & Win", "x2–x10 multipliers", "4 jackpots"],
             grandJackpot: 1_532_987_164, isNew: false),
        Slot(id: "pinata-party", name: "Piñata Party", studio: "Sol y Luna Games",
             tagline: "Smash piñatas and collect confetti bonuses on cascading reels.",
             symbols: ["pinata", "candy", "party-cannon", "lollipop", "star", "jewel", "gift", "cherries"],
             palette: [0xFF4FA0, 0x8E44EC, 0x2A0A55], reels: 6, rows: 5,
             rtp: 96.0, volatility: .medium, maxWin: 3000,
             features: ["Cascades", "Free spins", "Piñata bonus"],
             grandJackpot: 845_320_110, isNew: true),
        Slot(id: "mariachi-gold", name: "Mariachi Gold", studio: "Azteca Play",
             tagline: "The mariachi band plays for luck: guitars expand across the whole reel.",
             symbols: ["trumpet", "vihuela", "maracas", "drum", "coin-chest", "rose", "bell", "seven"],
             palette: [0xFFC94A, 0xC8891B, 0x4A1A06], reels: 5, rows: 3,
             rtp: 96.5, volatility: .medium, maxWin: 2500,
             features: ["Expanding wilds", "Respins", "Serenade bonus"],
             grandJackpot: 723_456_789, isNew: false),
        Slot(id: "dia-de-flores", name: "Día de Flores", studio: "Sol y Luna Games",
             tagline: "A flower festival with progressive multipliers and a night mode.",
             symbols: ["hibiscus", "marigolds", "rose", "lantern", "skull", "butterfly", "amber", "moon"],
             palette: [0xFF4FA0, 0xFF7A1A, 0x3B0A47], reels: 5, rows: 4,
             rtp: 95.8, volatility: .high, maxWin: 8000,
             features: ["Progressive multiplier", "Sticky wilds"],
             grandJackpot: 612_004_250, isNew: true),
        Slot(id: "cactus-cash", name: "Cactus Cash", studio: "Cactus Reels",
             tagline: "A desert full of surprises: cacti bloom with cash symbols.",
             symbols: ["cactus", "gecko", "sun", "horse", "coin-pouch", "coins", "star", "watermelon"],
             palette: [0x7FD63A, 0x16B8A6, 0x0B3B2E], reels: 5, rows: 3,
             rtp: 96.1, volatility: .low, maxWin: 1500,
             features: ["Cash Collect", "Duel mini-game"],
             grandJackpot: 23_456_789, isNew: false),
        Slot(id: "taco-bonanza", name: "Taco Bonanza", studio: "Picante Studio",
             tagline: "Gather ingredients for the perfect taco and unlock the bonus kitchen.",
             symbols: ["taco", "avocado", "cheese", "corn", "tomatoes", "chilies", "coin-bowl", "service-bell"],
             palette: [0xFFD23F, 0xFF7A1A, 0x6B1D0A], reels: 6, rows: 5,
             rtp: 96.4, volatility: .high, maxWin: 10000,
             features: ["Scatter Pays", "Bonus kitchen", "Multiplier bombs"],
             grandJackpot: 988_120_430, isNew: false),
        Slot(id: "luchador-loco", name: "Luchador Loco", studio: "Picante Studio",
             tagline: "Step into the ring with masked fighters — every win boosts the payout.",
             symbols: ["red-mask", "boxing-gloves", "trophy", "lightning", "green-mask", "belt", "star", "flame"],
             palette: [0x2E9BE6, 0xE8262B, 0x10123D], reels: 5, rows: 3,
             rtp: 95.9, volatility: .high, maxWin: 6000,
             features: ["Showdown bonus", "Growing wilds"],
             grandJackpot: 401_870_005, isNew: true),
        Slot(id: "aztec-sun", name: "Aztec Sun", studio: "Azteca Play",
             tagline: "The ancient sun calendar hides treasure in golden cells.",
             symbols: ["sun", "idol", "serpent", "eagle", "emerald", "coins", "maize", "pyramid"],
             palette: [0xFFC94A, 0x16B8A6, 0x1A2A1E], reels: 5, rows: 4,
             rtp: 96.2, volatility: .medium, maxWin: 4000,
             features: ["Hold & Win", "Sun bonus", "3 jackpots"],
             grandJackpot: 1_102_550_900, isNew: false),
        Slot(id: "calavera-candy", name: "Calavera Candy", studio: "Sol y Luna Games",
             tagline: "Sugar skulls and candles light the way to festive bonuses.",
             symbols: ["sugar-skull", "candy", "candle", "marigolds", "bow", "crystal", "lollipop", "moon"],
             palette: [0x8E44EC, 0xFF4FA0, 0x1A0630], reels: 5, rows: 3,
             rtp: 96.0, volatility: .medium, maxWin: 2000,
             features: ["Mystery symbols", "Free spins"],
             grandJackpot: 312_400_120, isNew: false),
        Slot(id: "maracas-mania", name: "Maracas Mania", studio: "Azteca Play",
             tagline: "A rhythmic slot whose reels shake to the beat.",
             symbols: ["maracas", "music-notes", "bongos", "guitar", "cherries", "lemon", "seven", "star"],
             palette: [0xFF7A1A, 0xFFC94A, 0x3B0A47], reels: 5, rows: 3,
             rtp: 96.6, volatility: .low, maxWin: 1000,
             features: ["Shake respin", "Classic symbols"],
             grandJackpot: 50_000_000, isNew: false),
        Slot(id: "jalapeno-jackpot", name: "Jalapeño Jackpot", studio: "Cactus Reels",
             tagline: "Green peppers with attitude: land six to spin the jackpot wheel.",
             symbols: ["jalapenos", "chili", "lemon", "watermelon", "bell", "bar", "seven", "coin-pouch"],
             palette: [0x7FD63A, 0xE8262B, 0x123012], reels: 5, rows: 4,
             rtp: 96.1, volatility: .high, maxWin: 7500,
             features: ["Jackpot wheel", "Hold & Win"],
             grandJackpot: 1_275_330_800, isNew: true),
        Slot(id: "fiesta-fortune", name: "Fiesta Fortune", studio: "Picante Studio",
             tagline: "The floor's flagship party machine: fireworks, coins and big multipliers.",
             symbols: ["fireworks", "pinata", "chili", "trumpet", "coin-purse", "crown", "jewel", "seven"],
             palette: [0xE8262B, 0xFFC94A, 0x2A0636], reels: 5, rows: 4,
             rtp: 96.5, volatility: .high, maxWin: 12000,
             features: ["Fireworks bonus", "x100 multipliers", "4 jackpots"],
             grandJackpot: 2_004_500_100, isNew: false),
    ]
}
