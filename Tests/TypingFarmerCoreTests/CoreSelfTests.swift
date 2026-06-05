import Foundation
@testable import TypingFarmerCore

private let runCoreSelfTests: Void = {
    testKeyboardInputGrowsMatchingKeyAndRecordsStats()
    testAutoHarvestMaturePlotCollectsOneCrop()
    testAutoHarvestMaturePlotDoesNothingWithoutMatureCrop()
    testAutoHarvestMaturePlotSkipsLockedCrop()
}()

private func testKeyboardInputGrowsMatchingKeyAndRecordsStats() {
    var engine = FarmEngine(state: .defaultState())
    let date = Date(timeIntervalSince1970: 1_735_689_600)

    engine.apply(InputEvent(kind: .keyboard, timestamp: date, count: 5, keyCode: 0, keyLabel: "A"))

    precondition(engine.state.keyPlots.first { $0.keyCode == 0 }?.progress == 5)
    precondition(engine.state.keyPlots.first { $0.keyCode == 1 }?.progress == 0)
    precondition(engine.todayStats(now: date).keyboardCount == 5)
    precondition(engine.state.keyPlots.count == KeyboardLayout.allKeys.count)
}

private func testAutoHarvestMaturePlotCollectsOneCrop() {
    var state = GameState.defaultState()
    let keyCode = 0
    guard let index = state.keyPlots.firstIndex(where: { $0.keyCode == keyCode }) else {
        preconditionFailure("Expected default keyboard plot for key code \(keyCode).")
    }
    state.keyPlots[index].progress = 24

    var engine = FarmEngine(state: state)
    let result = engine.autoHarvestMaturePlot()

    precondition(result?.keyCode == keyCode)
    precondition(result?.cropID == "wheat")
    precondition(result?.coins == 8)
    precondition(engine.state.coins == 8)
    precondition(engine.state.keyPlots[index].progress == 0)
    precondition(engine.state.keyPlots[index].cropID == engine.state.selectedCropID)
}

private func testAutoHarvestMaturePlotDoesNothingWithoutMatureCrop() {
    var state = GameState.defaultState()
    guard let index = state.keyPlots.firstIndex(where: { $0.keyCode == 0 }) else {
        preconditionFailure("Expected default keyboard plot for A key.")
    }
    state.keyPlots[index].progress = 23

    var engine = FarmEngine(state: state)
    let result = engine.autoHarvestMaturePlot()

    precondition(result == nil)
    precondition(engine.state.coins == 0)
    precondition(engine.state.keyPlots[index].progress == 23)
}

private func testAutoHarvestMaturePlotSkipsLockedCrop() {
    var state = GameState.defaultState()
    guard let index = state.keyPlots.firstIndex(where: { $0.keyCode == 0 }) else {
        preconditionFailure("Expected default keyboard plot for A key.")
    }
    state.keyPlots[index].cropID = "tomato"
    state.keyPlots[index].progress = 45

    var engine = FarmEngine(state: state)
    let result = engine.autoHarvestMaturePlot()

    precondition(result == nil)
    precondition(engine.state.coins == 0)
    precondition(engine.state.keyPlots[index].cropID == "tomato")
    precondition(engine.state.keyPlots[index].progress == 45)
}
