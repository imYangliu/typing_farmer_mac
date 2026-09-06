import Foundation
import Testing
@testable import TypingFarmerCore

@Suite("TypingFarmerCore")
struct CoreTests {
    @Test
    func gameStateDefaultsAreFarmOnly() throws {
        let state = GameState.defaultState()

        #expect(state.coins == 0)
        #expect(state.unlockedCropIDs == Set(["wheat"]))
        #expect(state.keyPlots.count == KeyboardLayout.allKeys.count)
        #expect(state.version == GameState.currentVersion)

        let data = try JSONEncoder().encode(state)
        let json = String(decoding: data, as: UTF8.self)
        #expect(!json.contains("windowSettings"))
    }

    @Test
    func gameStateDefaultsIncludeOneDog() {
        let state = GameState.defaultState()

        #expect(state.adoptedPets.count == 1)
        #expect(state.adoptedPets.first?.definitionID == "dog")
    }

    @Test
    func legacyGameStateMigratesDefaultDog() throws {
        let json = """
        {
          "version": 2,
          "coins": 0,
          "unlockedCropIDs": ["wheat"],
          "keyPlots": [],
          "selectedCropID": "wheat",
          "tasks": [],
          "dailyStats": {},
          "pomodoroSettings": {"durationMinutes": 25}
        }
        """

        let decoded = try JSONDecoder().decode(GameState.self, from: Data(json.utf8))

        #expect(decoded.version == GameState.currentVersion)
        #expect(decoded.adoptedPets.count == 1)
        #expect(decoded.adoptedPets.first?.definitionID == "dog")
    }

    @Test
    func keyboardInputGrowsMatchingKeyAndRecordsStats() {
        var engine = FarmEngine(state: .defaultState())
        let date = Date(timeIntervalSince1970: 1_735_689_600)

        engine.apply(InputEvent(kind: .keyboard, timestamp: date, count: 5, keyCode: 0, keyLabel: "A"))

        #expect(engine.state.keyPlots.first { $0.keyCode == 0 }?.progress == 5)
        #expect(engine.state.keyPlots.first { $0.keyCode == 1 }?.progress == 0)
        #expect(engine.todayStats(now: date).keyboardCount == 5)
        #expect(engine.state.keyPlots.count == KeyboardLayout.allKeys.count)
    }

    @Test
    func growthClampsAtRequirementAndIgnoresLockedCrop() throws {
        var state = GameState.defaultState()
        let aIndex = try #require(state.keyPlots.firstIndex { $0.keyCode == 0 })
        state.keyPlots[aIndex].cropID = "tomato"
        var engine = FarmEngine(state: state)

        engine.apply(InputEvent(kind: .keyboard, count: 100, keyCode: 0))
        #expect(engine.state.keyPlots[aIndex].progress == 0)

        state.coins = 50
        engine = FarmEngine(state: state)
        let didUnlock = engine.unlockCrop(id: "tomato")
        #expect(didUnlock)
        engine.apply(InputEvent(kind: .keyboard, count: 100, keyCode: 0))

        #expect(engine.state.keyPlots[aIndex].progress == 45)
    }

    @Test
    func plantUnlockHarvestAndAutoHarvestBehaviorsStayStable() {
        var state = GameState.defaultState()
        state.coins = 50
        var engine = FarmEngine(state: state)

        let didUnlock = engine.unlockCrop(id: "tomato")
        let didUnlockAgain = engine.unlockCrop(id: "tomato")
        let didSelect = engine.selectCrop(id: "tomato")
        let didPlant = engine.plant(cropID: "tomato", in: "kc_0")
        #expect(didUnlock)
        #expect(!didUnlockAgain)
        #expect(didSelect)
        #expect(didPlant)
        #expect(engine.state.coins == 0)
        #expect(engine.state.selectedCropID == "tomato")
        #expect(engine.state.keyPlots.first { $0.keyID == "kc_0" }?.cropID == "tomato")

        engine.apply(InputEvent(kind: .keyboard, count: 45, keyCode: 0, keyLabel: "A"))
        let result = engine.autoHarvestMaturePlot()

        #expect(result?.keyID == "kc_0")
        #expect(result?.cropID == "tomato")
        #expect(result?.coins == 18)
        #expect(engine.state.coins == 18)
        #expect(engine.state.keyPlots.first { $0.keyID == "kc_0" }?.progress == 0)
        #expect(engine.state.keyPlots.first { $0.keyID == "kc_0" }?.cropID == "tomato")
    }

    @Test
    func plantRejectsGrowingPlotWithoutMutatingItAndAllowsIdlePlot() throws {
        var growingState = GameState(
            unlockedCropIDs: ["wheat", "tomato"],
            selectedCropID: "tomato"
        )
        let aIndex = try #require(growingState.keyPlots.firstIndex { $0.keyCode == 0 })
        growingState.keyPlots[aIndex].progress = 7
        growingState.keyPlots[aIndex].lastHitAt = Date(timeIntervalSince1970: 10)
        var growingEngine = FarmEngine(state: growingState)
        let before = growingEngine.state

        let didPlantGrowingPlot = growingEngine.plant(cropID: "tomato", in: "kc_0")

        #expect(!didPlantGrowingPlot)
        #expect(growingEngine.state == before)

        var idleState = growingState
        idleState.keyPlots[aIndex].progress = 0
        var idleEngine = FarmEngine(state: idleState)
        let didPlantIdlePlot = idleEngine.plant(cropID: "tomato", in: "kc_0")

        #expect(didPlantIdlePlot)
        #expect(idleEngine.state.keyPlots[aIndex].cropID == "tomato")
        #expect(idleEngine.state.keyPlots[aIndex].progress == 0)
    }

    @Test
    func unlockAndHarvestFailuresDoNotMutateState() {
        var engine = FarmEngine(state: .defaultState())

        let didUnlockUnaffordableCrop = engine.unlockCrop(id: "tomato")
        let didUnlockUnknownCrop = engine.unlockCrop(id: "unknown")
        #expect(!didUnlockUnaffordableCrop)
        #expect(!didUnlockUnknownCrop)
        #expect(engine.state.coins == 0)
        #expect(engine.state.unlockedCropIDs == Set(["wheat"]))

        let before = engine.state
        let immatureHarvest = engine.harvest(keyID: "kc_0")
        let unknownHarvest = engine.harvest(keyID: "unknown")
        #expect(immatureHarvest == nil)
        #expect(unknownHarvest == nil)
        #expect(engine.state == before)
    }

    @Test
    func matureHarvestCandidateDoesNotMutateState() throws {
        var state = GameState.defaultState()
        let index = try #require(state.keyPlots.firstIndex { $0.keyCode == 0 })
        state.keyPlots[index].progress = 24
        let engine = FarmEngine(state: state)

        let candidate = engine.firstMatureHarvestCandidate()

        #expect(candidate?.keyID == state.keyPlots[index].keyID)
        #expect(candidate?.coins == 8)
        #expect(engine.state.coins == 0)
        #expect(engine.state.keyPlots[index].progress == 24)
    }

    @Test
    func matureHarvestCandidateCanExcludePendingKeys() throws {
        var state = GameState.defaultState()
        let firstIndex = try #require(state.keyPlots.firstIndex { $0.keyCode == 0 })
        let secondIndex = try #require(state.keyPlots.firstIndex { $0.keyCode == 1 })
        state.keyPlots[firstIndex].progress = 24
        state.keyPlots[secondIndex].progress = 24
        let engine = FarmEngine(state: state)
        let firstKeyID = state.keyPlots[firstIndex].keyID

        let candidate = engine.firstMatureHarvestCandidate(excluding: [firstKeyID])

        #expect(candidate?.keyID == state.keyPlots[secondIndex].keyID)
    }

    @Test
    func adoptPetSpendsCoinsAllowsRepeatsAndRoundTrips() throws {
        var state = GameState.defaultState()
        state.coins = 400
        var engine = FarmEngine(state: state)

        let firstAdoption = engine.adoptPet(
            definitionID: "cat",
            adoptedAt: Date(timeIntervalSince1970: 10)
        )
        let secondAdoption = engine.adoptPet(
            definitionID: "cat",
            adoptedAt: Date(timeIntervalSince1970: 20)
        )
        #expect(firstAdoption)
        #expect(secondAdoption)
        #expect(engine.state.adoptedPets.map(\.definitionID) == ["dog", "cat", "cat"])
        #expect(engine.state.coins == 120)

        let data = try JSONEncoder().encode(engine.state)
        let decoded = try JSONDecoder().decode(GameState.self, from: data)
        #expect(decoded.adoptedPets.map(\.definitionID) == ["dog", "cat", "cat"])
    }

    @Test
    func adoptPetRejectsUnknownOrUnaffordablePet() {
        var engine = FarmEngine(state: .defaultState())

        let unaffordableAdoption = engine.adoptPet(definitionID: "cat")
        let unknownAdoption = engine.adoptPet(definitionID: "unknown")
        #expect(!unaffordableAdoption)
        #expect(!unknownAdoption)
        #expect(engine.state.adoptedPets.map(\.definitionID) == ["dog"])
        #expect(engine.state.coins == 0)
    }

    @Test
    func taskLifecycleTrimsRejectsBlankTogglesAndDeletes() throws {
        var engine = FarmEngine(state: .defaultState())
        let createdAt = Date(timeIntervalSince1970: 1_735_689_600)

        engine.addTask(title: "  写日报 \n", createdAt: createdAt)
        engine.addTask(title: " \n\t ", createdAt: createdAt)

        let task = try #require(engine.state.tasks.first)
        #expect(engine.state.tasks.count == 1)
        #expect(task.title == "写日报")
        #expect(task.createdAt == createdAt)
        #expect(!task.isDone)

        let didToggle = engine.toggleTask(id: task.id)
        #expect(didToggle)
        #expect(try #require(engine.state.tasks.first).isDone)
        let didToggleMissingTask = engine.toggleTask(id: UUID())
        #expect(!didToggleMissingTask)

        let didDelete = engine.deleteTask(id: task.id)
        #expect(didDelete)
        #expect(engine.state.tasks.isEmpty)
        let didDeleteAgain = engine.deleteTask(id: task.id)
        #expect(!didDeleteAgain)
    }

    @Test
    func pomodoroSettingsClampAndRoundTripThroughGameState() throws {
        let state = GameState(pomodoroSettings: PomodoroSettings(durationMinutes: 240))

        #expect(state.pomodoroSettings.durationMinutes == 180)

        let data = try JSONEncoder().encode(state)
        let decoded = try JSONDecoder().decode(GameState.self, from: data)
        #expect(decoded.pomodoroSettings.durationMinutes == 180)
    }

    @Test
    func pomodoroTimerLifecycleAndFocusStats() {
        var timer = PomodoroTimerModel(settings: PomodoroSettings(durationMinutes: 1))

        #expect(timer.formattedRemainingTime == "01:00")
        let completionsWhileStopped = timer.advance(seconds: 10)
        #expect(completionsWhileStopped == 0)
        #expect(timer.remainingSeconds == 60)

        timer.start()
        let partialCompletions = timer.advance(seconds: 25)
        #expect(partialCompletions == 0)
        #expect(timer.remainingSeconds == 35)
        timer.pause()
        let completionsWhilePaused = timer.advance(seconds: 10)
        #expect(completionsWhilePaused == 0)
        #expect(timer.remainingSeconds == 35)

        timer.start()
        let completedSessions = timer.advance(seconds: 35)
        #expect(completedSessions == 1)
        #expect(!timer.isRunning)
        #expect(timer.remainingSeconds == 60)

        timer.setDurationMinutes(240)
        #expect(timer.durationMinutes == 180)
        #expect(timer.formattedRemainingTime == "180:00")
        timer.setDurationMinutes(0)
        #expect(timer.durationMinutes == 1)

        var engine = FarmEngine(state: .defaultState())
        let date = Date(timeIntervalSince1970: 1_735_689_600)
        engine.recordFocusSession(at: date)
        engine.recordFocusSession(at: date)
        #expect(engine.todayStats(now: date).focusSessions == 2)
    }

    @Test
    func completeFocusSessionRecordsStatsAndClampsNegativeReward() {
        var state = GameState.defaultState()
        state.coins = 5
        var engine = FarmEngine(state: state)
        let date = Date(timeIntervalSince1970: 1_735_689_600)
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!

        let defaultReward = engine.completeFocusSession(at: date, calendar: calendar)

        #expect(FarmEngine.focusSessionReward == 20)
        #expect(defaultReward == 20)
        #expect(engine.state.coins == 25)
        #expect(engine.todayStats(now: date, calendar: calendar).focusSessions == 1)

        let clampedReward = engine.completeFocusSession(
            at: date,
            calendar: calendar,
            rewardCoins: -100
        )

        #expect(clampedReward == 0)
        #expect(engine.state.coins == 25)
        #expect(engine.todayStats(now: date, calendar: calendar).focusSessions == 2)
    }

    @Test
    func duplicateKeyCodesNormalizeFirstEntryAndCanonicalLayoutWins() throws {
        let first = KeyPlotState(
            keyID: "legacy-first",
            keyCode: 0,
            keyLabel: "Old A",
            widthUnits: 4,
            cropID: "tomato",
            progress: 17,
            lastHitAt: Date(timeIntervalSince1970: 10)
        )
        let duplicate = KeyPlotState(
            keyID: "legacy-duplicate",
            keyCode: 0,
            keyLabel: "Duplicate A",
            widthUnits: 2,
            cropID: "wheat",
            progress: 3,
            lastHitAt: Date(timeIntervalSince1970: 20)
        )

        let state = GameState(
            unlockedCropIDs: ["wheat", "tomato"],
            keyPlots: [first, duplicate],
            selectedCropID: "tomato"
        )
        let plot = try #require(state.keyPlots.first { $0.keyCode == 0 })
        let canonical = try #require(KeyboardLayout.key(forKeyCode: 0))

        #expect(state.keyPlots.count == KeyboardLayout.allKeys.count)
        #expect(Set(state.keyPlots.map(\.keyCode)).count == KeyboardLayout.allKeys.count)
        #expect(plot.cropID == "tomato")
        #expect(plot.progress == 17)
        #expect(plot.lastHitAt == Date(timeIntervalSince1970: 10))
        #expect(plot.keyID == canonical.keyID)
        #expect(plot.keyLabel == canonical.label)
        #expect(plot.widthUnits == canonical.widthUnits)
    }

    @Test
    func decodedPersistedValuesRestoreClampedInvariants() throws {
        var invalidPlot = KeyPlotState(
            keyID: "kc_0",
            keyCode: 0,
            keyLabel: "A"
        )
        invalidPlot.widthUnits = -10
        invalidPlot.progress = -99

        var invalidStats = DailyStats(dateKey: "2026-07-25")
        invalidStats.keyboardCount = -1
        invalidStats.mouseCount = -2
        invalidStats.focusSessions = -3

        var invalidSettings = PomodoroSettings()
        invalidSettings.durationMinutes = Int.max

        let decoder = JSONDecoder()
        let decodedPlot = try decoder.decode(
            KeyPlotState.self,
            from: JSONEncoder().encode(invalidPlot)
        )
        let decodedStats = try decoder.decode(
            DailyStats.self,
            from: JSONEncoder().encode(invalidStats)
        )
        let decodedSettings = try decoder.decode(
            PomodoroSettings.self,
            from: JSONEncoder().encode(invalidSettings)
        )

        #expect(decodedPlot.widthUnits == 0.75)
        #expect(decodedPlot.progress == 0)
        #expect(decodedStats.keyboardCount == 0)
        #expect(decodedStats.mouseCount == 0)
        #expect(decodedStats.focusSessions == 0)
        #expect(decodedSettings.durationMinutes == 180)

        var invalidState = GameState.defaultState()
        let plotIndex = try #require(invalidState.keyPlots.firstIndex { $0.keyCode == 0 })
        invalidState.keyPlots[plotIndex] = invalidPlot
        invalidState.dailyStats[invalidStats.dateKey] = invalidStats
        invalidState.pomodoroSettings = invalidSettings

        let decodedState = try decoder.decode(
            GameState.self,
            from: JSONEncoder().encode(invalidState)
        )
        let persistedPlot = try #require(decodedState.keyPlots.first { $0.keyCode == 0 })
        let persistedStats = try #require(decodedState.dailyStats[invalidStats.dateKey])

        #expect(persistedPlot.progress == 0)
        #expect(persistedStats.keyboardCount == 0)
        #expect(persistedStats.mouseCount == 0)
        #expect(persistedStats.focusSessions == 0)
        #expect(decodedState.pomodoroSettings.durationMinutes == 180)

        invalidSettings.durationMinutes = Int.min
        let decodedNegativeSettings = try decoder.decode(
            PomodoroSettings.self,
            from: JSONEncoder().encode(invalidSettings)
        )
        #expect(decodedNegativeSettings.durationMinutes == 1)
    }

    @Test
    func pomodoroTimerDefensivelyClampsExternallyMutatedSettings() {
        var invalidSettings = PomodoroSettings()
        invalidSettings.durationMinutes = Int.max

        let maximumTimer = PomodoroTimerModel(settings: invalidSettings)

        #expect(maximumTimer.durationMinutes == 180)
        #expect(maximumTimer.remainingSeconds == 10_800)

        invalidSettings.durationMinutes = Int.min
        let minimumTimer = PomodoroTimerModel(settings: invalidSettings)

        #expect(minimumTimer.durationMinutes == 1)
        #expect(minimumTimer.remainingSeconds == 60)
    }
}
