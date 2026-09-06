import Foundation
import Testing
@testable import TypingFarmerCore

@Suite("Farm progression")
struct ProgressionTests {
    @Test func mouseGrowthConservesInputAndSkipsMaturePlots() {
        var state = GameState()
        state.keyPlots[0].progress = 24
        var engine = FarmEngine(state: state)
        engine.apply(InputEvent(kind: .mouse, count: 30))
        #expect(engine.state.keyPlots.reduce(0) { $0 + $1.progress } == 54)
        #expect(engine.todayStats().mouseCount == 30)
        #expect(engine.state.keyPlots[0].progress == 24)
        #expect(engine.state.keyPlots[1].progress == 24)
        #expect(engine.state.keyPlots[2].progress == 6)
        // A completely mature field must terminate rather than spin forever.
        engine.apply(InputEvent(kind: .mouse, count: 100000))
        #expect(engine.state.keyPlots.allSatisfy { $0.progress == 24 })
    }

    @Test func bulkHarvestReplantsOnlyMatureCropsAndCountsCollection() throws {
        var state = GameState(coins: 500)
        state.keyPlots[0].progress = 24
        state.keyPlots[1].progress = 24
        state.keyPlots[2].progress = 12
        var engine = FarmEngine(state: state)
        #expect(({ engine.unlockCrop(id: "tomato") })())
        #expect(({ engine.selectCrop(id: "tomato") })())
        #expect(({ engine.buyUpgrade(id: "market") })())
        let before = engine.state.coins
        let results = engine.harvestAll()
        #expect(results.count == 2)
        #expect(engine.state.coins - before == results.reduce(0) { $0 + $1.coins })
        #expect(engine.state.progression.totalHarvests == 2)
        #expect(engine.state.progression.experience == 20)
        #expect(engine.state.keyPlots[0].cropID == "tomato")
        #expect(engine.state.keyPlots[2].progress == 12)
        #expect(({ engine.harvestAll().isEmpty })())
        #expect(({ engine.plantEmptyPlots() == state.keyPlots.count - 1 })())
        #expect(engine.state.keyPlots[2].cropID == "wheat")
        let decoded = try JSONDecoder().decode(GameState.self, from: JSONEncoder().encode(engine.state))
        #expect(decoded == engine.state)
    }

    @Test func upgradesRespectWalletAndCapAndImproveGrowth() {
        var engine = FarmEngine(state: GameState(coins: 2000))
        #expect(({ !engine.buyUpgrade(id: "invalid") })())
        for _ in 0..<3 { #expect(({ engine.buyUpgrade(id: "growth") })()) }
        let coins = engine.state.coins
        #expect(coins == 2000 - 160 - 320 - 480)
        #expect(({ !engine.buyUpgrade(id: "growth") })())
        #expect(engine.state.coins == coins)
        engine.apply(InputEvent(kind: .keyboard, count: 3, keyCode: 0))
        #expect(engine.state.keyPlots.first { $0.keyCode == 0 }?.progress == 12)
        #expect(engine.todayStats().keyboardCount == 3)
        var empty = FarmEngine()
        #expect(({ !empty.buyUpgrade(id: "growth") })())
    }

    @Test func decorationOwnershipPlacementAndRemovalArePersistent() throws {
        var engine = FarmEngine(state: GameState(coins: 1000))
        #expect(({ !engine.placeDecoration(id: "pond", slot: 0) })())
        #expect(({ engine.buyDecoration(id: "pond") })())
        #expect(({ !engine.buyDecoration(id: "pond") })())
        #expect(engine.state.coins == 820)
        #expect(({ engine.placeDecoration(id: "pond", slot: 4) })())
        #expect(engine.state.progression.decorationSlots.count == 1)
        #expect(engine.state.progression.decorationSlots["4"] == "pond")
        #expect(({ !engine.placeDecoration(id: "pond", slot: 6) })())
        let saved = try JSONDecoder().decode(GameState.self, from: JSONEncoder().encode(engine.state))
        #expect(saved.progression == engine.state.progression)
        #expect(({ engine.placeDecoration(id: nil, slot: 4) })())
        #expect(engine.state.progression.decorationSlots.isEmpty)
        #expect(engine.state.progression.ownedDecorations.contains("pond"))
    }

    @Test func rewardsCannotBeRepeatedAndResetOnNewDay() throws {
        let today = Date()
        let tomorrow = Calendar.current.date(byAdding: .day, value: 1, to: today)!
        var engine = FarmEngine()
        engine.apply(InputEvent(kind: .keyboard, timestamp: today, count: 500, keyCode: 0))
        let objective = try #require(engine.dailyObjectives(at: today).first { $0.name == "播种灵感" })
        #expect(({ engine.claimObjective(id: objective.id, daily: true, at: today) == 25 })())
        #expect(({ engine.claimObjective(id: objective.id, daily: true, at: today) == 0 })())
        #expect(({ engine.claimObjective(id: objective.id, daily: true, at: tomorrow) == 0 })())
        let next = try #require(engine.dailyObjectives(at: tomorrow).first { $0.name == "播种灵感" })
        #expect(!next.claimed && !next.complete)
        #expect(({ engine.claimObjective(id: "first", daily: false) == 0 })())
        _ = engine.harvestAll()
        #expect(({ engine.claimObjective(id: "first", daily: false) == 15 })())
        let saved = try JSONDecoder().decode(GameState.self, from: JSONEncoder().encode(engine.state))
        engine = FarmEngine(state: saved)
        #expect(({ engine.claimObjective(id: "first", daily: false) == 0 })())
    }

    @Test func detailedStatsRetainOnlyNinetyDays() {
        var engine = FarmEngine()
        let base = Date(timeIntervalSince1970: 1_700_000_000)
        for day in 0..<100 {
            engine.apply(InputEvent(kind: .keyboard, timestamp: base.addingTimeInterval(Double(day) * 86400), count: 2, keyCode: 0))
        }
        #expect(engine.state.progression.hourlyInputs.count == 90)
        #expect(engine.state.dailyStats.count == 100)
        #expect(engine.state.progression.keyCounts["0"] == 200)
        #expect(engine.state.progression.hourlyInputs.values.allSatisfy { $0.count == 24 && $0.reduce(0, +) == 2 })
    }

    @Test func versionThreeMigratesWithoutInventingHarvestHistory() throws {
        let original = GameState(coins: 327)
        let data = try JSONEncoder().encode(original)
        var object = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
        object.removeValue(forKey: "progression")
        object["version"] = 3
        let restored = try JSONDecoder().decode(GameState.self, from: JSONSerialization.data(withJSONObject: object))
        #expect(restored.coins == 327)
        #expect(restored.keyPlots == original.keyPlots)
        #expect(restored.progression == FarmProgress())
        #expect(restored.version == 4)
    }

    @Test func upgradedSalePriceMatchesPetCandidateAndActualReward() throws {
        var state = GameState(coins: 2000, unlockedCropIDs: ["wheat", "tomato"])
        state.keyPlots[0].cropID = "tomato"
        state.keyPlots[0].progress = 45
        var engine = FarmEngine(state: state)
        #expect(({ engine.buyUpgrade(id: "market") })())
        #expect(({ engine.buyUpgrade(id: "market") })())
        let candidate = try #require(engine.firstMatureHarvestCandidate())
        #expect(candidate.coins == 21)
        #expect(({ engine.harvest(keyID: candidate.keyID) == candidate.coins })())
    }
}

@Suite("Direct farm care")
struct DirectCareTests {
    @Test func wateringIsPlayableWithoutInputPermissionAndDoesNotFakeStats() throws {
        var engine = FarmEngine()
        for _ in 0..<7 { let watered = engine.tendPlot(keyID: "kc_0"); #expect(watered) }
        #expect(engine.state.keyPlots.first { $0.keyID == "kc_0" }?.progress == 21)
        #expect(engine.state.dailyStats.isEmpty)
        let finalWater = engine.tendPlot(keyID: "kc_0")
        #expect(finalWater)
        let repeatWater = engine.tendPlot(keyID: "kc_0")
        #expect(!repeatWater)
        let coins = engine.harvest(keyID: "kc_0")
        #expect(coins == 8)
        #expect(engine.state.progression.totalHarvests == 1)
        #expect(engine.state.keyPlots.first { $0.keyID == "kc_0" }?.progress == 0)
        let unknown = engine.tendPlot(keyID: "unknown")
        #expect(!unknown)
        let restored = try JSONDecoder().decode(GameState.self, from: JSONEncoder().encode(engine.state))
        #expect(restored == engine.state)
    }
}
