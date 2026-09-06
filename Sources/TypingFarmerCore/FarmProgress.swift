import Foundation

/// Additive progression lives in its own payload so pre-progression farms migrate without losing crops.
public struct FarmProgress: Codable, Equatable, Sendable {
    public var experience = 0
    public var harvests: [String: Int] = [:]
    public var dailyHarvests: [String: Int] = [:]
    public var claimedAchievements: Set<String> = []
    public var claimedDailyRewards: Set<String> = []
    public var upgrades: [String: Int] = [:]
    public var ownedDecorations: Set<String> = []
    public var decorationSlots: [String: String] = [:]
    public var keyCounts: [String: Int] = [:]
    public var hourlyInputs: [String: [Int]] = [:]
    public var mouseGrowthCursor = 0
    public init() {}
    public var totalHarvests: Int { harvests.values.reduce(0, +) }
    public var level: Int { 1 + experience / 100 }
    public var levelProgress: Double { Double(experience % 100) / 100 }
}

public struct FarmUpgrade: Identifiable, Sendable {
    public let id: String
    public let name: String
    public let detail: String
    public let symbol: String
    public let baseCost: Int
    public let maxLevel: Int
    public func price(level: Int) -> Int { baseCost * (level + 1) }
    public static let all: [FarmUpgrade] = [
        .init(id: "growth", name: "沃土培育", detail: "每次键鼠输入多推进 1 点生长", symbol: "drop.fill", baseCost: 160, maxLevel: 3),
        .init(id: "market", name: "丰收集市", detail: "作物售价每级提高 10%", symbol: "basket.fill", baseCost: 220, maxLevel: 5),
        .init(id: "pets", name: "伙伴训练", detail: "自动收获间隔每级缩短 3 秒", symbol: "pawprint.fill", baseCost: 180, maxLevel: 4)
    ]
}

public struct FarmDecoration: Identifiable, Sendable {
    public let id: String
    public let name: String
    public let detail: String
    public let price: Int
    public let atlasIndex: Int
    public static let all: [FarmDecoration] = [
        .init(id: "coop", name: "晨光鸡舍", detail: "给田边添一座温暖的小屋", price: 100, atlasIndex: 0),
        .init(id: "pond", name: "睡莲池塘", detail: "留一片安静的水面", price: 180, atlasIndex: 1),
        .init(id: "windmill", name: "麦田风车", detail: "让风住进你的农场", price: 260, atlasIndex: 2),
        .init(id: "scarecrow", name: "稻草守望者", detail: "总有一位朋友守着麦田", price: 80, atlasIndex: 3),
        .init(id: "flowers", name: "四季花车", detail: "装满一整车的好心情", price: 150, atlasIndex: 4),
        .init(id: "lantern", name: "晚归路灯", detail: "为每一次晚归留一盏灯", price: 90, atlasIndex: 5)
    ]
}

public struct FarmObjective: Identifiable, Sendable {
    public let id: String
    public let name: String
    public let current: Int
    public let target: Int
    public let reward: Int
    public let claimed: Bool
    public var complete: Bool { current >= target }
    public var fraction: Double { min(1, Double(current) / Double(target)) }
}

public extension FarmEngine {
    var achievementObjectives: [FarmObjective] {
        let p = state.progression
        let inputs = state.dailyStats.values.reduce(0) { $0 + $1.totalInput }
        let focus = state.dailyStats.values.reduce(0) { $0 + $1.focusSessions }
        let definitions: [(String, String, Int, Int, Int)] = [
            ("first", "第一份收获", p.totalHarvests, 1, 15),
            ("harvest100", "丰收的季节", p.totalHarvests, 100, 100),
            ("harvest1000", "农场大亨", p.totalHarvests, 1000, 500),
            ("typing", "指尖的魔法", inputs, 10000, 150),
            ("crops", "种子收藏家", state.unlockedCropIDs.count, cropDefinitions.count, 120),
            ("pets", "毛茸茸的朋友", Set(state.adoptedPets.map(\.definitionID)).count, 2, 60),
            ("focus", "心流时光", focus, 10, 100),
            ("decor", "理想的小天地", p.ownedDecorations.count, FarmDecoration.all.count, 200)
        ]
        return definitions.map { id, name, current, target, reward in
            FarmObjective(id: id, name: name, current: current, target: target, reward: reward,
                          claimed: p.claimedAchievements.contains(id))
        }
    }

    func dailyObjectives(at date: Date = Date(), calendar: Calendar = .current) -> [FarmObjective] {
        let day = DateKey.key(for: date, calendar: calendar)
        let stats = todayStats(now: date, calendar: calendar)
        let definitions: [(String, String, Int, Int, Int)] = [
            ("typing", "播种灵感", stats.keyboardCount, 500, 25),
            ("mouse", "点滴耕耘", stats.mouseCount, 100, 15),
            ("harvest", "今日鲜收", state.progression.dailyHarvests[day, default: 0], 10, 30),
            ("focus", "专心一刻", stats.focusSessions, 1, 25)
        ]
        return definitions.map { id, name, current, target, reward in
            let claimID = day + "/" + id
            return FarmObjective(id: claimID, name: name, current: current, target: target, reward: reward,
                                 claimed: state.progression.claimedDailyRewards.contains(claimID))
        }
    }
}
