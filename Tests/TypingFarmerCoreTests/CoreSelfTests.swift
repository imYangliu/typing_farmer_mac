import Foundation
@testable import TypingFarmerCore

private let runCoreSelfTests: Void = {
    var engine = FarmEngine(state: .defaultState())
    let date = Date(timeIntervalSince1970: 1_735_689_600)
    engine.apply(InputEvent(kind: .keyboard, timestamp: date, count: 5, keyCode: 0, keyLabel: "A"))

    precondition(engine.state.keyPlots.first { $0.keyCode == 0 }?.progress == 5)
    precondition(engine.state.keyPlots.first { $0.keyCode == 1 }?.progress == 0)
    precondition(engine.todayStats(now: date).keyboardCount == 5)
    precondition(engine.state.keyPlots.count == KeyboardLayout.allKeys.count)
}()
