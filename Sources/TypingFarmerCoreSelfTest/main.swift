import Foundation
import TypingFarmerCore

testKeyInputAdvancesOnlyMatchingPlot()
testUnmappedKeyOnlyUpdatesStats()
testHarvestMatureKeyAddsCoinsAndResetsPlot()
testCannotUnlockCropWithoutEnoughCoins()
testUnlockCropSpendsCoins()
testDailyStatsStaySeparatedByDate()
testMissingFileLoadsDefaultState()
testSaveAndLoadRoundTripsState()
testVersionOneSaveMigratesToKeyboardPlots()
testPomodoroStartPauseAndReset()
testPomodoroCompletesOneSessionAndStops()
testChangingDurationClampsAndResets()

print("TypingFarmerCoreSelfTest passed")

private func testKeyInputAdvancesOnlyMatchingPlot() {
    var engine = FarmEngine(state: .defaultState())
    let date = Date(timeIntervalSince1970: 1_735_689_600)
    let aCode = 0
    let sCode = 1

    engine.apply(InputEvent(kind: .keyboard, timestamp: date, count: 5, keyCode: aCode, keyLabel: "A"))

    let aPlot = engine.state.keyPlots.first { $0.keyCode == aCode }
    let sPlot = engine.state.keyPlots.first { $0.keyCode == sCode }
    precondition(aPlot?.progress == 5)
    precondition(sPlot?.progress == 0)
    precondition(aPlot?.lastHitAt == date)
    precondition(engine.todayStats(now: date).keyboardCount == 5)
}

private func testUnmappedKeyOnlyUpdatesStats() {
    var engine = FarmEngine(state: .defaultState())
    let originalPlots = engine.state.keyPlots
    let date = Date(timeIntervalSince1970: 1_735_689_600)

    engine.apply(InputEvent(kind: .keyboard, timestamp: date, count: 3, keyCode: 999, keyLabel: nil))

    precondition(engine.state.keyPlots == originalPlots)
    precondition(engine.todayStats(now: date).keyboardCount == 3)
}

private func testHarvestMatureKeyAddsCoinsAndResetsPlot() {
    var state = GameState.defaultState()
    guard let index = state.keyPlots.firstIndex(where: { $0.keyCode == 0 }) else {
        preconditionFailure("Default keyboard must include A.")
    }
    let keyID = state.keyPlots[index].keyID
    state.keyPlots[index].progress = 24
    var engine = FarmEngine(state: state)

    let earned = engine.harvest(keyID: keyID)

    precondition(earned == 8)
    precondition(engine.state.coins == 8)
    precondition(engine.state.keyPlots[index].progress == 0)
}

private func testCannotUnlockCropWithoutEnoughCoins() {
    var engine = FarmEngine(state: .defaultState())

    let unlocked = engine.unlockCrop(id: "tomato")

    precondition(!unlocked)
    precondition(!engine.state.unlockedCropIDs.contains("tomato"))
}

private func testUnlockCropSpendsCoins() {
    var state = GameState.defaultState()
    state.coins = 50
    var engine = FarmEngine(state: state)

    let unlocked = engine.unlockCrop(id: "tomato")

    precondition(unlocked)
    precondition(engine.state.unlockedCropIDs.contains("tomato"))
    precondition(engine.state.coins == 0)
}

private func testDailyStatsStaySeparatedByDate() {
    var engine = FarmEngine(state: .defaultState())
    let dayOne = Date(timeIntervalSince1970: 1_735_689_600)
    let dayTwo = Date(timeIntervalSince1970: 1_735_776_000)

    engine.apply(InputEvent(kind: .keyboard, timestamp: dayOne, count: 3, keyCode: 0, keyLabel: "A"))
    engine.apply(InputEvent(kind: .mouse, timestamp: dayTwo, count: 4))

    precondition(engine.todayStats(now: dayOne).keyboardCount == 3)
    precondition(engine.todayStats(now: dayOne).mouseCount == 0)
    precondition(engine.todayStats(now: dayTwo).keyboardCount == 0)
    precondition(engine.todayStats(now: dayTwo).mouseCount == 4)
}

private func testMissingFileLoadsDefaultState() {
    let url = temporaryFileURL()
    let store = PersistenceStore(fileURL: url)
    let state: GameState
    do {
        state = try store.load()
    } catch {
        preconditionFailure("Loading a missing file should not throw: \(error)")
    }

    precondition(state.coins == 0)
    precondition(state.unlockedCropIDs == ["wheat"])
    precondition(state.keyPlots.count == KeyboardLayout.allKeys.count)
    precondition(state.version == GameState.currentVersion)
}

private func testSaveAndLoadRoundTripsState() {
    let url = temporaryFileURL()
    let store = PersistenceStore(fileURL: url)
    var state = GameState.defaultState()
    state.coins = 123
    state.tasks = [FarmTask(title: "写日报")]
    state.keyPlots[0].progress = 7

    do {
        try store.save(state)
        let loaded = try store.load()
        precondition(loaded.coins == 123)
        precondition(loaded.tasks.map(\.title) == ["写日报"])
        precondition(loaded.keyPlots[0].progress == 7)
    } catch {
        preconditionFailure("Save/load round trip should not throw: \(error)")
    }
}

private func testVersionOneSaveMigratesToKeyboardPlots() {
    let url = temporaryFileURL()
    let json = """
    {
      "version": 1,
      "coins": 77,
      "unlockedCropIDs": ["wheat", "tomato"],
      "plots": [{"id": "\(UUID())", "cropID": "wheat", "progress": 9}],
      "tasks": [{"id": "\(UUID())", "title": "旧任务", "isDone": false, "createdAt": "2026-06-05T08:00:00Z"}],
      "dailyStats": {},
      "pomodoroSettings": {"durationMinutes": 30}
    }
    """

    do {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data(json.utf8).write(to: url)
        let state = try PersistenceStore(fileURL: url).load()
        precondition(state.version == GameState.currentVersion)
        precondition(state.coins == 77)
        precondition(state.unlockedCropIDs.contains("tomato"))
        precondition(state.tasks.map(\.title) == ["旧任务"])
        precondition(state.pomodoroSettings.durationMinutes == 30)
        precondition(state.keyPlots.count == KeyboardLayout.allKeys.count)
    } catch {
        preconditionFailure("V1 migration should not throw: \(error)")
    }
}

private func testPomodoroStartPauseAndReset() {
    var timer = PomodoroTimerModel(settings: PomodoroSettings(durationMinutes: 1))

    timer.start()
    precondition(timer.isRunning)

    timer.pause()
    precondition(!timer.isRunning)

    timer.reset()
    precondition(timer.remainingSeconds == 60)
}

private func testPomodoroCompletesOneSessionAndStops() {
    var timer = PomodoroTimerModel(settings: PomodoroSettings(durationMinutes: 1))

    timer.start()
    let completed = timer.advance(seconds: 60)

    precondition(completed == 1)
    precondition(!timer.isRunning)
    precondition(timer.remainingSeconds == 60)
}

private func testChangingDurationClampsAndResets() {
    var timer = PomodoroTimerModel(settings: PomodoroSettings(durationMinutes: 25))

    timer.setDurationMinutes(0)
    precondition(timer.durationMinutes == 1)
    precondition(timer.remainingSeconds == 60)

    timer.setDurationMinutes(240)
    precondition(timer.durationMinutes == 180)
    precondition(timer.remainingSeconds == 10_800)
}

private func temporaryFileURL() -> URL {
    FileManager.default.temporaryDirectory
        .appendingPathComponent(UUID().uuidString, isDirectory: true)
        .appendingPathComponent("state.json")
}
