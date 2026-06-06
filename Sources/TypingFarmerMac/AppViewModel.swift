import AppKit
import Foundation
import SwiftUI
import TypingFarmerCore
import TypingFarmerMacSupport

@MainActor
final class AppViewModel: ObservableObject {
    @Published private(set) var state: GameState
    @Published private(set) var windowSettings: WindowSettings
    @Published private(set) var permissionStatus: InputMonitor.PermissionStatus = .notAuthorized
    @Published private(set) var pomodoro: PomodoroTimerModel
    @Published private(set) var harvestAnimationEvent: HarvestAnimationEvent?
    @Published var newTaskTitle = ""
    @Published var selectedTab: AppTab = .farm
    @Published var lastError: String?

    let crops = CropDefinition.defaults

    private let store: PersistenceStore
    private lazy var monitor = InputMonitor { [weak self] event in
        DispatchQueue.main.async {
            self?.applyInput(event)
        }
    }
    private var timer: Timer?
    private var petDogTimer: Timer?

    init(store: PersistenceStore) {
        self.store = store
        do {
            let loadedState = try store.load()
            state = loadedState.gameState
            windowSettings = loadedState.windowSettings
            pomodoro = PomodoroTimerModel(settings: loadedState.gameState.pomodoroSettings)
        } catch {
            state = .defaultState()
            windowSettings = WindowSettings()
            pomodoro = PomodoroTimerModel()
            lastError = "读取存档失败，已使用默认农场。"
        }
        schedulePetDogTimer()
    }

    deinit {
        timer?.invalidate()
        petDogTimer?.invalidate()
    }

    var cropsByID: [String: CropDefinition] {
        Dictionary(uniqueKeysWithValues: crops.map { ($0.id, $0) })
    }

    var unlockedCrops: [CropDefinition] {
        crops.filter { state.unlockedCropIDs.contains($0.id) }
    }

    var lockedCrops: [CropDefinition] {
        crops.filter { !state.unlockedCropIDs.contains($0.id) }
    }

    var todayStats: DailyStats {
        FarmEngine(state: state, cropDefinitions: crops).todayStats()
    }

    var selectedCrop: CropDefinition? {
        cropsByID[state.selectedCropID]
    }

    func startInputMonitoring() {
        permissionStatus = monitor.refreshPermissionStatus()
        guard permissionStatus == .authorized else {
            return
        }
        if !monitor.start() {
            lastError = "输入监听启动失败，请确认辅助功能权限。"
        }
    }

    func requestAccessibilityPermission() {
        InputMonitor.requestAccessibilityPermissionPrompt()
        permissionStatus = monitor.refreshPermissionStatus()
    }

    func refreshPermission() {
        startInputMonitoring()
    }

    func applyInput(_ event: InputEvent) {
        guard permissionStatus == .authorized else {
            return
        }
        updateState { engine in
            engine.apply(event)
        }
    }

    func harvest(keyID: String) {
        var animationEvent: HarvestAnimationEvent?
        updateState { engine in
            if let plot = engine.state.keyPlots.first(where: { $0.keyID == keyID }),
               let coins = engine.harvest(keyID: keyID) {
                animationEvent = HarvestAnimationEvent(
                    keyID: plot.keyID,
                    keyCode: plot.keyCode,
                    coins: coins,
                    source: .player
                )
            }
        }
        if let animationEvent {
            harvestAnimationEvent = animationEvent
        }
    }

    func plant(cropID: String, in keyID: String) {
        updateState { engine in
            _ = engine.plant(cropID: cropID, in: keyID)
        }
    }

    func unlockCrop(id: String) {
        updateState { engine in
            _ = engine.unlockCrop(id: id)
        }
    }

    func selectCrop(id: String) {
        updateState { engine in
            _ = engine.selectCrop(id: id)
        }
    }

    func addTask() {
        let title = newTaskTitle
        newTaskTitle = ""
        updateState { engine in
            engine.addTask(title: title)
        }
    }

    func toggleTask(id: UUID) {
        updateState { engine in
            _ = engine.toggleTask(id: id)
        }
    }

    func deleteTask(id: UUID) {
        updateState { engine in
            _ = engine.deleteTask(id: id)
        }
    }

    func setPomodoroDuration(_ minutes: Int) {
        pomodoro.setDurationMinutes(minutes)
        state.pomodoroSettings = PomodoroSettings(durationMinutes: pomodoro.durationMinutes)
        save()
    }

    func startPomodoro() {
        pomodoro.start()
        scheduleTimer()
    }

    func pausePomodoro() {
        pomodoro.pause()
        timer?.invalidate()
        timer = nil
    }

    func resetPomodoro() {
        pomodoro.reset()
        timer?.invalidate()
        timer = nil
    }

    func resetFarm() {
        state = .defaultState()
        windowSettings = WindowSettings()
        pomodoro = PomodoroTimerModel()
        harvestAnimationEvent = nil
        newTaskTitle = ""
        save()
    }

    func quit() {
        NSApplication.shared.terminate(nil)
    }

    func setAlwaysOnTop(_ isAlwaysOnTop: Bool) {
        windowSettings.isAlwaysOnTop = isAlwaysOnTop
        save()
        NotificationCenter.default.post(name: .typingFarmerAlwaysOnTopChanged, object: nil)
    }

    func setWindowVisible(_ isVisible: Bool) {
        windowSettings.isVisible = isVisible
        save()
    }

    func updateWindowFrame(x: Double, y: Double, width: Double, height: Double) {
        windowSettings.x = x
        windowSettings.y = y
        windowSettings.width = width
        windowSettings.height = height
        save()
    }

    private func scheduleTimer() {
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] timer in
            Task { @MainActor in
                guard let self else {
                    timer.invalidate()
                    return
                }
                let completed = self.pomodoro.advance(seconds: 1)
                if completed > 0 {
                    timer.invalidate()
                    self.timer = nil
                    self.updateState { engine in
                        engine.recordFocusSession()
                    }
                }
            }
        }
    }

    private func schedulePetDogTimer() {
        petDogTimer?.invalidate()
        petDogTimer = Timer.scheduledTimer(withTimeInterval: 24, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.performPetDogHarvest()
            }
        }
        petDogTimer?.tolerance = 6
    }

    private func performPetDogHarvest() {
        var engine = FarmEngine(state: state, cropDefinitions: crops)
        guard let result = engine.autoHarvestMaturePlot() else {
            return
        }

        state = engine.state
        harvestAnimationEvent = HarvestAnimationEvent(
            keyID: result.keyID,
            keyCode: result.keyCode,
            coins: result.coins,
            source: .petDog
        )
        save()
    }

    private func updateState(_ mutation: (inout FarmEngine) -> Void) {
        var engine = FarmEngine(state: state, cropDefinitions: crops)
        mutation(&engine)
        state = engine.state
        save()
    }

    private func save() {
        do {
            try store.save(AppPersistedState(gameState: state, windowSettings: windowSettings))
            lastError = nil
        } catch {
            lastError = "保存失败：\(error.localizedDescription)"
        }
    }
}

extension Notification.Name {
    static let typingFarmerAlwaysOnTopChanged = Notification.Name("typingFarmerAlwaysOnTopChanged")
}

enum AppTab: String, CaseIterable, Identifiable {
    case farm = "农场"
    case focus = "专注"
    case settings = "设置"

    var id: String {
        rawValue
    }
}

struct HarvestAnimationEvent: Equatable, Identifiable {
    enum Source: Equatable {
        case player
        case petDog
    }

    let id = UUID()
    let keyID: String
    let keyCode: Int
    let coins: Int
    let source: Source
    let timestamp = Date()
}
