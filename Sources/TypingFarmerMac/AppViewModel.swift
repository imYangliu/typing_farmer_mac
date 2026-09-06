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
    @Published private(set) var harvestAnimationEvents: [HarvestAnimationEvent] = []
    @Published private(set) var lastFocusReward = 0
    @Published private(set) var isBreak = false
    @Published private(set) var currentDay = DateKey.key(for: Date())
    @Published var isJournalPresented = false
    @Published var journalTab = "集市"
    @Published var isDecorating = false
    @Published var selectedDecorationID: String?
    @Published var activityMessage: String?
    @Published var newTaskTitle = ""
    @Published var selectedTab: AppTab = .farm
    @Published var lastError: String?

    let isDemo = CommandLine.arguments.contains("--demo")
    let crops = CropDefinition.defaults
    let petDefinitions = PetDefinition.defaults

    private let store: PersistenceStore
    private lazy var monitor = InputMonitor { [weak self] event in
        DispatchQueue.main.async {
            self?.applyInput(event)
        }
    }
    private var timer: Timer?
    private var petHarvestTimer: Timer?
    private var pomodoroLastTickAt: Date?
    private var nextPetHarvestAt: [UUID: Date] = [:]
    private var pendingInputEvents: [InputEvent] = []
    private var inputFlushWorkItem: DispatchWorkItem?
    private var saveWorkItem: DispatchWorkItem?
    private var petHarvestInterval: TimeInterval { 24 - Double(state.progression.upgrades["pets", default: 0] * 3) }
    private let petHarvestCheckInterval: TimeInterval = 4
    private let inputFlushInterval: TimeInterval = 0.08
    private let saveThrottleInterval: TimeInterval = 1

    init(store: PersistenceStore) {
        self.store = store
        do {
            let loadedState = try store.load()
            state = loadedState.gameState
            windowSettings = loadedState.windowSettings
            pomodoro = PomodoroTimerModel(settings: loadedState.gameState.pomodoroSettings)
        } catch let primaryError {
            let recoveredState = try? store.loadLastKnownGood()
            var didQuarantinePrimary = false
            do {
                didQuarantinePrimary = try store.quarantineCorruptPrimaryFile() != nil
            } catch {
                didQuarantinePrimary = false
            }

            if let recoveredState {
                state = recoveredState.gameState
                windowSettings = recoveredState.windowSettings
                pomodoro = PomodoroTimerModel(settings: recoveredState.gameState.pomodoroSettings)
                lastError = didQuarantinePrimary
                    ? "存档损坏，已隔离原文件并恢复上一次有效进度。"
                    : "存档损坏，已载入上一次有效进度；原文件无法隔离。"
            } else {
                state = .defaultState()
                windowSettings = WindowSettings()
                pomodoro = PomodoroTimerModel()
                lastError = didQuarantinePrimary
                    ? "存档损坏，已隔离原文件并创建新农场。"
                    : "读取存档失败：\(primaryError.localizedDescription)"
            }
        }
        GameAudio.shared.isEnabled = windowSettings.isSoundEnabled
        schedulePetHarvestTimer()
    }

    deinit {
        timer?.invalidate()
        petHarvestTimer?.invalidate()
        inputFlushWorkItem?.cancel()
        saveWorkItem?.cancel()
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

    var petDefinitionsByID: [String: PetDefinition] {
        Dictionary(uniqueKeysWithValues: petDefinitions.map { ($0.id, $0) })
    }

    func petDefinition(for pet: PetState) -> PetDefinition? {
        petDefinitionsByID[pet.definitionID]
    }

    func startInputMonitoring() {
        guard !isDemo else { return }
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
        pendingInputEvents.append(event)
        scheduleInputFlush()
    }

    func tendPlot(keyID: String) {
        var changed = false
        updateState { changed = $0.tendPlot(keyID: keyID) }
        if changed { GameAudio.shared.play("water") }
    }

    func setSoundEnabled(_ value: Bool) {
        windowSettings.isSoundEnabled = value
        GameAudio.shared.isEnabled = value
        scheduleSave()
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
            GameAudio.shared.play("harvest")
            appendHarvestEvents([animationEvent])
        }
    }

    var engine: FarmEngine { FarmEngine(state: state) }
    var matureCount: Int { state.keyPlots.filter { $0.isMature(using: cropsByID) }.count }

    func openJournal(_ tab: String = "集市") {
        if windowSettings.isCompact { setCompact(false) }
        NotificationCenter.default.post(name: .typingFarmerShowFarm, object: nil)
        journalTab = tab
        isJournalPresented = true
    }

    func demoGrowth() {
        guard isDemo else { return }
        updateState { engine in
            for key in KeyboardLayout.allKeys { engine.apply(InputEvent(kind: .keyboard, count: 8, keyCode: key.keyCode)) }
        }
    }

    func pricedCrop(_ crop: CropDefinition) -> CropDefinition {
        var display = crop
        display.sellPrice = engine.salePrice(for: crop)
        return display
    }

    func harvestAll() {
        var results: [HarvestResult] = []
        updateState { results = $0.harvestAll() }
        if !results.isEmpty { GameAudio.shared.play("harvest") }
        appendHarvestEvents(results.map { HarvestAnimationEvent(keyID: $0.keyID, keyCode: $0.keyCode, coins: $0.coins, source: .player) })
        announce(results.isEmpty ? "作物正在慢慢长大" : "收获 \(results.count) 块田地 · +\(results.reduce(0) { $0 + $1.coins }) 金币")
    }

    func plantAllEmpty() {
        var count = 0
        updateState { count = $0.plantEmptyPlots() }
        announce("已为 \(count) 块空田播种\(selectedCrop?.displayName ?? "")")
    }

    func buyUpgrade(_ id: String) {
        var success = false
        updateState { success = $0.buyUpgrade(id: id) }
        if success { announce("农场升级成功") }
    }

    func buyDecoration(_ id: String) {
        var success = false
        updateState { success = $0.buyDecoration(id: id) }
        if success { announce("新装饰已摆进农场") }
    }

    func placeDecoration(slot: Int) {
        updateState { _ = $0.placeDecoration(id: selectedDecorationID, slot: slot) }
    }

    func claimObjective(_ id: String, daily: Bool) {
        var reward = 0
        updateState { reward = $0.claimObjective(id: id, daily: daily) }
        if reward > 0 { announce("目标达成 · +\(reward) 金币 · +20 经验") }
    }

    func announce(_ text: String) {
        activityMessage = text
        DispatchQueue.main.asyncAfter(deadline: .now() + 4) { [weak self] in
            if self?.activityMessage == text { self?.activityMessage = nil }
        }
    }

    func setCompact(_ value: Bool) {
        windowSettings.isCompact = value
        scheduleSave()
        NotificationCenter.default.post(name: .typingFarmerPresentationChanged, object: nil)
    }

    func setScene(_ scene: String) {
        windowSettings.scene = scene
        scheduleSave()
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

    func adoptPet(definitionID: String) {
        updateState { engine in
            _ = engine.adoptPet(definitionID: definitionID)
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
        isBreak = false
        pomodoroLastTickAt = nil
        pomodoro.setDurationMinutes(minutes)
        state.pomodoroSettings = PomodoroSettings(durationMinutes: pomodoro.durationMinutes)
        scheduleSave()
    }

    func startPomodoro() {
        lastFocusReward = 0
        pomodoro.start()
        pomodoroLastTickAt = Date()
        scheduleTimer()
    }

    func pausePomodoro() {
        advancePomodoro(to: Date())
        pomodoro.pause()
        pomodoroLastTickAt = nil
        timer?.invalidate()
        timer = nil
    }

    func startBreak(minutes: Int) {
        guard !pomodoro.isRunning else { return }
        isBreak = true
        pomodoro.setDurationMinutes(minutes)
        pomodoro.start()
        pomodoroLastTickAt = Date()
        scheduleTimer()
    }

    func resetPomodoro() {
        isBreak = false
        pomodoro.setDurationMinutes(state.pomodoroSettings.durationMinutes)
        pomodoroLastTickAt = nil
        timer?.invalidate()
        timer = nil
    }

    func resetFarm() {
        inputFlushWorkItem?.cancel()
        inputFlushWorkItem = nil
        pendingInputEvents = []
        isBreak = false
        timer?.invalidate()
        timer = nil
        state = .defaultState()
        windowSettings = WindowSettings()
        GameAudio.shared.isEnabled = windowSettings.isSoundEnabled
        pomodoro = PomodoroTimerModel()
        pomodoroLastTickAt = nil
        harvestAnimationEvents = []
        lastFocusReward = 0
        nextPetHarvestAt = [:]
        newTaskTitle = ""
        syncPetHarvestSchedule()
        saveImmediately()
        NotificationCenter.default.post(name: .typingFarmerAlwaysOnTopChanged, object: nil)
        NotificationCenter.default.post(name: .typingFarmerMusicSettingChanged, object: nil)
    }

    func quit() {
        flushForTermination()
        NSApplication.shared.terminate(nil)
    }

    func setAlwaysOnTop(_ isAlwaysOnTop: Bool) {
        windowSettings.isAlwaysOnTop = isAlwaysOnTop
        scheduleSave()
        NotificationCenter.default.post(name: .typingFarmerAlwaysOnTopChanged, object: nil)
    }

    func setMusicEnabled(_ isMusicEnabled: Bool) {
        windowSettings.isMusicEnabled = isMusicEnabled
        scheduleSave()
        NotificationCenter.default.post(name: .typingFarmerMusicSettingChanged, object: nil)
    }

    func setWindowVisible(_ isVisible: Bool) {
        windowSettings.isVisible = isVisible
        scheduleSave()
    }

    func updateWindowFrame(x: Double, y: Double, width: Double, height: Double) {
        windowSettings.x = x
        windowSettings.y = y
        windowSettings.width = width
        windowSettings.height = height
        scheduleSave()
    }

    private func scheduleTimer() {
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] timer in
            Task { @MainActor in
                guard let self else {
                    timer.invalidate()
                    return
                }
                if self.advancePomodoro(to: Date()) {
                    timer.invalidate()
                    self.timer = nil
                }
            }
        }
        timer?.tolerance = 0.2
    }

    @discardableResult
    private func advancePomodoro(to now: Date) -> Bool {
        guard pomodoro.isRunning else {
            pomodoroLastTickAt = nil
            return false
        }

        guard let lastTick = pomodoroLastTickAt else {
            pomodoroLastTickAt = now
            return false
        }

        let elapsed = now.timeIntervalSince(lastTick)
        guard elapsed >= 1 else {
            if elapsed < 0 {
                pomodoroLastTickAt = now
            }
            return false
        }

        let wholeSeconds = Int(elapsed)
        pomodoroLastTickAt = lastTick.addingTimeInterval(Double(wholeSeconds))
        guard pomodoro.advance(seconds: wholeSeconds) > 0 else {
            return false
        }

        pomodoroLastTickAt = nil
        if isBreak {
            isBreak = false
            pomodoro.setDurationMinutes(state.pomodoroSettings.durationMinutes)
            announce("休息结束，准备好再开始一轮了吗？")
            return true
        }
        var reward = 0
        updateState { engine in
            reward = engine.completeFocusSession(at: now)
        }
        lastFocusReward = reward
        announce("专注完成 · +\(reward) 金币，记得休息一下")
        return true
    }

    private func schedulePetHarvestTimer() {
        syncPetHarvestSchedule()
        petHarvestTimer?.invalidate()
        petHarvestTimer = Timer.scheduledTimer(withTimeInterval: petHarvestCheckInterval, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.performPetHarvestChecks()
            }
        }
        petHarvestTimer?.tolerance = 1.5
    }

    private func syncPetHarvestSchedule(now: Date = Date()) {
        let adoptedIDs = Set(state.adoptedPets.map(\.id))
        nextPetHarvestAt = nextPetHarvestAt.filter { adoptedIDs.contains($0.key) }

        let stagger = state.adoptedPets.isEmpty
            ? 0
            : min(6, petHarvestInterval / Double(max(1, state.adoptedPets.count)))
        for (index, pet) in state.adoptedPets.enumerated() where nextPetHarvestAt[pet.id] == nil {
            nextPetHarvestAt[pet.id] = now.addingTimeInterval(petHarvestInterval + Double(index) * stagger)
        }
    }

    private func performPetHarvestChecks(now: Date = Date()) {
        let day = DateKey.key(for: now)
        if currentDay != day { currentDay = day }
        let didCommitInputs = commitPendingInputs()
        syncPetHarvestSchedule(now: now)
        var engine = FarmEngine(state: state, cropDefinitions: crops, petDefinitions: petDefinitions)
        var events: [HarvestAnimationEvent] = []

        for pet in state.adoptedPets {
            guard (nextPetHarvestAt[pet.id] ?? now) <= now,
                  let definition = petDefinition(for: pet) else {
                continue
            }

            nextPetHarvestAt[pet.id] = now.addingTimeInterval(petHarvestInterval)
            guard let result = engine.firstMatureHarvestCandidate(),
                  engine.harvest(keyID: result.keyID) != nil else {
                continue
            }

            // Commit the reward in the domain model first. The animation is a
            // visual consequence and may safely be skipped while the window is hidden.
            events.append(HarvestAnimationEvent(
                keyID: result.keyID,
                keyCode: result.keyCode,
                coins: result.coins,
                source: .pet(PetHarvestSource(
                    petID: pet.id,
                    species: definition.species,
                    assetPrefix: definition.assetPrefix
                ))
            ))
        }

        guard !events.isEmpty else {
            if didCommitInputs {
                scheduleSave()
            }
            return
        }
        state = engine.state
        scheduleSave()
        appendHarvestEvents(events)
    }

    private func appendHarvestEvents(_ events: [HarvestAnimationEvent]) {
        guard !events.isEmpty else {
            return
        }
        harvestAnimationEvents = Array((harvestAnimationEvents + events).suffix(24))
    }

    private func updateState(_ mutation: (inout FarmEngine) -> Void) {
        commitPendingInputs()
        var engine = FarmEngine(state: state, cropDefinitions: crops, petDefinitions: petDefinitions)
        mutation(&engine)
        state = engine.state
        syncPetHarvestSchedule()
        scheduleSave()
    }

    private func scheduleInputFlush() {
        guard inputFlushWorkItem == nil else {
            return
        }

        let workItem = DispatchWorkItem { [weak self] in
            guard let self else {
                return
            }
            self.inputFlushWorkItem = nil
            self.commitPendingInputs()
            self.scheduleSave()
        }
        inputFlushWorkItem = workItem
        DispatchQueue.main.asyncAfter(deadline: .now() + inputFlushInterval, execute: workItem)
    }

    @discardableResult
    private func commitPendingInputs() -> Bool {
        inputFlushWorkItem?.cancel()
        inputFlushWorkItem = nil
        guard !pendingInputEvents.isEmpty else {
            return false
        }

        let events = pendingInputEvents
        pendingInputEvents.removeAll(keepingCapacity: true)
        var engine = FarmEngine(state: state, cropDefinitions: crops, petDefinitions: petDefinitions)
        for event in events {
            engine.apply(event)
        }
        state = engine.state
        syncPetHarvestSchedule()
        return true
    }

    private func scheduleSave() {
        guard saveWorkItem == nil else {
            return
        }

        // Throttle rather than debounce so continuous typing is checkpointed
        // regularly without rewriting the full JSON file for every event.
        let workItem = DispatchWorkItem { [weak self] in
            guard let self else {
                return
            }
            self.saveWorkItem = nil
            self.saveImmediately()
        }
        saveWorkItem = workItem
        DispatchQueue.main.asyncAfter(deadline: .now() + saveThrottleInterval, execute: workItem)
    }

    func flushForTermination() {
        commitPendingInputs()
        saveImmediately()
    }

    private func saveImmediately() {
        saveWorkItem?.cancel()
        saveWorkItem = nil
        do {
            try store.save(AppPersistedState(gameState: state, windowSettings: windowSettings))
            lastError = nil
        } catch {
            lastError = "保存失败：\(error.localizedDescription)"
        }
    }
}

extension Notification.Name {
    static let typingFarmerShowFarm = Notification.Name("typingFarmerShowFarm")
    static let typingFarmerPresentationChanged = Notification.Name("typingFarmerPresentationChanged")
    static let typingFarmerAlwaysOnTopChanged = Notification.Name("typingFarmerAlwaysOnTopChanged")
    static let typingFarmerMusicSettingChanged = Notification.Name("typingFarmerMusicSettingChanged")
    static let typingFarmerShowControlPanel = Notification.Name("typingFarmerShowControlPanel")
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
        case pet(PetHarvestSource)
    }

    let id = UUID()
    let keyID: String
    let keyCode: Int
    let coins: Int
    let source: Source
    let timestamp = Date()
}

struct PetHarvestSource: Equatable {
    let petID: UUID
    let species: PetSpecies
    let assetPrefix: String
}
