import Foundation
@testable import TypingFarmerCore

private let runCoreTests: Void = {
    testGameStateDefaultsAreFarmOnly()
    testKeyboardInputGrowsMatchingKeyAndRecordsStats()
    testPlantUnlockHarvestAndAutoHarvestBehaviorsStayStable()
    testPomodoroSettingsClampAndRoundTripThroughGameState()
}()

private func testGameStateDefaultsAreFarmOnly() {
    let state = GameState.defaultState()

    precondition(state.coins == 0)
    precondition(state.unlockedCropIDs == ["wheat"])
    precondition(state.keyPlots.count == KeyboardLayout.allKeys.count)
    precondition(state.version == GameState.currentVersion)

    do {
        let data = try JSONEncoder().encode(state)
        let json = String(decoding: data, as: UTF8.self)
        precondition(!json.contains("windowSettings"))
    } catch {
        preconditionFailure("GameState should encode without app window settings: \(error)")
    }
}

private func testKeyboardInputGrowsMatchingKeyAndRecordsStats() {
    var engine = FarmEngine(state: .defaultState())
    let date = Date(timeIntervalSince1970: 1_735_689_600)

    engine.apply(InputEvent(kind: .keyboard, timestamp: date, count: 5, keyCode: 0, keyLabel: "A"))

    precondition(engine.state.keyPlots.first { $0.keyCode == 0 }?.progress == 5)
    precondition(engine.state.keyPlots.first { $0.keyCode == 1 }?.progress == 0)
    precondition(engine.todayStats(now: date).keyboardCount == 5)
    precondition(engine.state.keyPlots.count == KeyboardLayout.allKeys.count)
}

private func testPlantUnlockHarvestAndAutoHarvestBehaviorsStayStable() {
    var state = GameState.defaultState()
    state.coins = 50
    var engine = FarmEngine(state: state)

    precondition(engine.unlockCrop(id: "tomato"))
    precondition(engine.selectCrop(id: "tomato"))
    precondition(engine.plant(cropID: "tomato", in: "kc_0"))
    precondition(engine.state.coins == 0)
    precondition(engine.state.selectedCropID == "tomato")
    precondition(engine.state.keyPlots.first { $0.keyID == "kc_0" }?.cropID == "tomato")

    engine.apply(InputEvent(kind: .keyboard, count: 45, keyCode: 0, keyLabel: "A"))

    let result = engine.autoHarvestMaturePlot()

    precondition(result?.keyID == "kc_0")
    precondition(result?.cropID == "tomato")
    precondition(result?.coins == 18)
    precondition(engine.state.coins == 18)
    precondition(engine.state.keyPlots.first { $0.keyID == "kc_0" }?.progress == 0)
    precondition(engine.state.keyPlots.first { $0.keyID == "kc_0" }?.cropID == "tomato")
}

private func testPomodoroSettingsClampAndRoundTripThroughGameState() {
    let state = GameState(pomodoroSettings: PomodoroSettings(durationMinutes: 240))

    precondition(state.pomodoroSettings.durationMinutes == 180)

    do {
        let data = try JSONEncoder().encode(state)
        let decoded = try JSONDecoder().decode(GameState.self, from: data)
        precondition(decoded.pomodoroSettings.durationMinutes == 180)
    } catch {
        preconditionFailure("GameState pomodoro settings should round trip: \(error)")
    }
}
