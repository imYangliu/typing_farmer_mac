import Foundation

public struct FarmEngine {
    public static let focusSessionReward = 20

    public private(set) var state: GameState
    public let cropDefinitions: [CropDefinition]
    public let petDefinitions: [PetDefinition]
    private let cropsByID: [String: CropDefinition]
    private let petsByID: [String: PetDefinition]

    public init(
        state: GameState = .defaultState(),
        cropDefinitions: [CropDefinition] = CropDefinition.defaults,
        petDefinitions: [PetDefinition] = PetDefinition.defaults
    ) {
        self.state = state
        self.cropDefinitions = cropDefinitions
        self.petDefinitions = petDefinitions
        self.cropsByID = Dictionary(uniqueKeysWithValues: cropDefinitions.map { ($0.id, $0) })
        self.petsByID = Dictionary(uniqueKeysWithValues: petDefinitions.map { ($0.id, $0) })
    }

    public mutating func apply(_ event: InputEvent, calendar: Calendar = .current) {
        guard event.count > 0 else {
            return
        }

        recordStats(for: event, calendar: calendar)
        let growth = event.count * (1 + state.progression.upgrades["growth", default: 0])
        if event.kind == .mouse {
            // Distribute clicks round-robin, skipping mature plots; never grow a whole field per click.
            var remaining = growth
            let count = state.keyPlots.count
            guard count > 0 else { return }
            var visited = 0
            while remaining > 0 && visited < count {
                let index = state.progression.mouseGrowthCursor % count
                state.progression.mouseGrowthCursor = (index + 1) % count
                visited += 1
                guard let crop = cropsByID[state.keyPlots[index].cropID],
                      state.unlockedCropIDs.contains(crop.id) else { continue }
                let amount = min(remaining, max(0, crop.growRequirement - state.keyPlots[index].progress))
                state.keyPlots[index].progress += amount
                if amount > 0 { state.keyPlots[index].lastHitAt = event.timestamp }
                remaining -= amount
            }
            return
        }

        guard event.kind == .keyboard,
              let keyCode = event.keyCode,
              let index = state.keyPlots.firstIndex(where: { $0.keyCode == keyCode }) else {
            return
        }

        let plot = state.keyPlots[index]
        guard state.unlockedCropIDs.contains(plot.cropID),
              let crop = cropsByID[plot.cropID],
              plot.progress < crop.growRequirement else {
            return
        }

        state.keyPlots[index].progress = min(crop.growRequirement, plot.progress + growth)
        state.keyPlots[index].lastHitAt = event.timestamp
    }

    /// Local care is a game action, not a keyboard event. It remains playable
    /// without Accessibility access and never inflates input statistics.
    @discardableResult
    public mutating func tendPlot(keyID: String, at date: Date = Date()) -> Bool {
        guard let index = state.keyPlots.firstIndex(where: { $0.keyID == keyID }),
              let crop = cropsByID[state.keyPlots[index].cropID],
              state.unlockedCropIDs.contains(crop.id),
              state.keyPlots[index].progress < crop.growRequirement else { return false }
        state.keyPlots[index].progress = min(crop.growRequirement, state.keyPlots[index].progress + 3)
        state.keyPlots[index].lastHitAt = date
        return true
    }

    @discardableResult
    public mutating func harvest(keyID: String, at date: Date = Date(), calendar: Calendar = .current) -> Int? {
        guard let index = state.keyPlots.firstIndex(where: { $0.keyID == keyID }),
              let crop = cropsByID[state.keyPlots[index].cropID],
              state.keyPlots[index].progress >= crop.growRequirement else {
            return nil
        }

        let price = salePrice(for: crop)
        state.coins += price
        state.progression.experience += 10
        state.progression.harvests[crop.id, default: 0] += 1
        state.progression.dailyHarvests[DateKey.key(for: date, calendar: calendar), default: 0] += 1
        state.keyPlots[index].progress = 0
        state.keyPlots[index].cropID = state.selectedCropID
        return price
    }

    @discardableResult
    public mutating func autoHarvestMaturePlot() -> HarvestResult? {
        guard let result = firstMatureHarvestCandidate(),
              harvest(keyID: result.keyID) != nil else {
            return nil
        }

        return result
    }

    public func firstMatureHarvestCandidate(excluding excludedKeyIDs: Set<String> = []) -> HarvestResult? {
        guard let plot = state.keyPlots.first(where: { plot in
            guard !excludedKeyIDs.contains(plot.keyID) else {
                return false
            }
            guard state.unlockedCropIDs.contains(plot.cropID),
                  let crop = cropsByID[plot.cropID] else {
                return false
            }
            return plot.progress >= crop.growRequirement
        }), let crop = cropsByID[plot.cropID] else {
            return nil
        }

        return HarvestResult(
            keyID: plot.keyID,
            keyCode: plot.keyCode,
            cropID: crop.id,
            coins: salePrice(for: crop)
        )
    }

    @discardableResult
    public mutating func adoptPet(definitionID: String, adoptedAt: Date = Date()) -> Bool {
        guard let pet = petsByID[definitionID],
              state.coins >= pet.adoptionPrice else {
            return false
        }

        state.coins -= pet.adoptionPrice
        state.adoptedPets.append(PetState(definitionID: definitionID, adoptedAt: adoptedAt))
        return true
    }

    @discardableResult
    public mutating func unlockCrop(id: String) -> Bool {
        guard let crop = cropsByID[id],
              !state.unlockedCropIDs.contains(id),
              state.coins >= crop.unlockPrice else {
            return false
        }

        state.coins -= crop.unlockPrice
        state.unlockedCropIDs.insert(id)
        return true
    }

    @discardableResult
    public mutating func selectCrop(id: String) -> Bool {
        guard state.unlockedCropIDs.contains(id), cropsByID[id] != nil else {
            return false
        }
        state.selectedCropID = id
        return true
    }

    @discardableResult
    public mutating func plant(cropID: String, in keyID: String) -> Bool {
        guard state.unlockedCropIDs.contains(cropID),
              cropsByID[cropID] != nil,
              let index = state.keyPlots.firstIndex(where: { $0.keyID == keyID }),
              state.keyPlots[index].progress == 0 else {
            return false
        }

        state.keyPlots[index].cropID = cropID
        state.keyPlots[index].progress = 0
        return true
    }

    public mutating func addTask(title: String, createdAt: Date = Date()) {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            return
        }
        state.tasks.append(FarmTask(title: trimmed, createdAt: createdAt))
    }

    @discardableResult
    public mutating func toggleTask(id: UUID) -> Bool {
        guard let index = state.tasks.firstIndex(where: { $0.id == id }) else {
            return false
        }
        state.tasks[index].isDone.toggle()
        return true
    }

    @discardableResult
    public mutating func deleteTask(id: UUID) -> Bool {
        let originalCount = state.tasks.count
        state.tasks.removeAll { $0.id == id }
        return state.tasks.count != originalCount
    }

    public mutating func recordFocusSession(at date: Date = Date(), calendar: Calendar = .current) {
        let key = DateKey.key(for: date, calendar: calendar)
        var stats = state.dailyStats[key] ?? DailyStats(dateKey: key)
        stats.focusSessions += 1
        state.dailyStats[key] = stats
    }

    @discardableResult
    public mutating func completeFocusSession(
        at date: Date = Date(),
        calendar: Calendar = .current,
        rewardCoins: Int = FarmEngine.focusSessionReward
    ) -> Int {
        let reward = max(0, rewardCoins)
        recordFocusSession(at: date, calendar: calendar)
        state.coins += reward
        return reward
    }

    public func todayStats(now: Date = Date(), calendar: Calendar = .current) -> DailyStats {
        let key = DateKey.key(for: now, calendar: calendar)
        return state.dailyStats[key] ?? DailyStats(dateKey: key)
    }

    public func salePrice(for crop: CropDefinition) -> Int {
        crop.sellPrice + crop.sellPrice * state.progression.upgrades["market", default: 0] / 10
    }

    @discardableResult
    public mutating func harvestAll(at date: Date = Date()) -> [HarvestResult] {
        let candidates = state.keyPlots.filter { $0.isMature(using: cropsByID) }
        return candidates.compactMap { plot in
            guard let coins = harvest(keyID: plot.keyID, at: date) else { return nil }
            return HarvestResult(keyID: plot.keyID, keyCode: plot.keyCode, cropID: plot.cropID, coins: coins)
        }
    }

    @discardableResult
    public mutating func plantEmptyPlots() -> Int {
        let empty = state.keyPlots.filter { $0.progress == 0 }
        for plot in empty { _ = plant(cropID: state.selectedCropID, in: plot.keyID) }
        return empty.count
    }

    @discardableResult
    public mutating func buyUpgrade(id: String) -> Bool {
        guard let upgrade = FarmUpgrade.all.first(where: { $0.id == id }) else { return false }
        let level = state.progression.upgrades[id, default: 0]
        let price = upgrade.price(level: level)
        guard level < upgrade.maxLevel, state.coins >= price else { return false }
        state.coins -= price
        state.progression.upgrades[id] = level + 1
        return true
    }

    @discardableResult
    public mutating func buyDecoration(id: String) -> Bool {
        guard let item = FarmDecoration.all.first(where: { $0.id == id }),
              !state.progression.ownedDecorations.contains(id), state.coins >= item.price else { return false }
        state.coins -= item.price
        state.progression.ownedDecorations.insert(id)
        if let slot = (0..<6).first(where: { state.progression.decorationSlots[String($0)] == nil }) {
            state.progression.decorationSlots[String(slot)] = id
        }
        return true
    }

    @discardableResult
    public mutating func placeDecoration(id: String?, slot: Int) -> Bool {
        guard (0..<6).contains(slot) else { return false }
        if let id {
            guard state.progression.ownedDecorations.contains(id) else { return false }
            // A purchased object has one placement; moving it frees its previous slot.
            state.progression.decorationSlots = state.progression.decorationSlots.filter { $0.value != id }
        }
        state.progression.decorationSlots[String(slot)] = id
        return true
    }

    @discardableResult
    public mutating func claimObjective(id: String, daily: Bool, at date: Date = Date()) -> Int {
        let objectives = daily ? dailyObjectives(at: date) : achievementObjectives
        guard let objective = objectives.first(where: { $0.id == id }),
              objective.complete, !objective.claimed else { return 0 }
        if daily { state.progression.claimedDailyRewards.insert(id) }
        else { state.progression.claimedAchievements.insert(id) }
        state.coins += objective.reward
        state.progression.experience += 20
        return objective.reward
    }

    private mutating func recordStats(for event: InputEvent, calendar: Calendar) {
        let key = DateKey.key(for: event.timestamp, calendar: calendar)
        var stats = state.dailyStats[key] ?? DailyStats(dateKey: key)
        switch event.kind {
        case .keyboard:
            stats.keyboardCount += event.count
        case .mouse:
            stats.mouseCount += event.count
        }
        state.dailyStats[key] = stats
        if event.kind == .keyboard, let code = event.keyCode {
            state.progression.keyCounts[String(code), default: 0] += event.count
        }
        var hours = state.progression.hourlyInputs[key] ?? Array(repeating: 0, count: 24)
        if hours.count != 24 { hours = Array(repeating: 0, count: 24) }
        hours[calendar.component(.hour, from: event.timestamp)] += event.count
        state.progression.hourlyInputs[key] = hours
        // Detailed hourly history is bounded; daily totals and collection progress remain permanent.
        for old in state.progression.hourlyInputs.keys.sorted().dropLast(90) {
            state.progression.hourlyInputs.removeValue(forKey: old)
        }
    }
}
