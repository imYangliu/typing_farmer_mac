import AppKit
import SwiftUI
import TypingFarmerCore
import TypingFarmerMacSupport

struct SnapshotRequest {
    var outputURL: URL
    var size: CGSize
    var surface: SnapshotSurface
    var selectedTab: AppTab
}

enum SnapshotSurface {
    case farm
    case controlPanel
    case journal
}

enum SnapshotRenderer {
    static func request(from arguments: [String]) -> SnapshotRequest? {
        guard let snapshotIndex = arguments.firstIndex(of: "--snapshot"),
              arguments.indices.contains(snapshotIndex + 1) else {
            return nil
        }

        let outputURL = URL(fileURLWithPath: arguments[snapshotIndex + 1])
        let surfaceName = stringValue(after: "--snapshot-surface", in: arguments)
        let surface: SnapshotSurface = surfaceName == "journal" ? .journal : surfaceName == "control-panel" ? .controlPanel : .farm
        let defaultSize: CGSize
        switch surface {
        case .farm:
            defaultSize = CGSize(width: 1040, height: 680)
        case .journal:
            defaultSize = CGSize(width: 660, height: 580)
        case .controlPanel:
            defaultSize = CGSize(width: 360, height: 640)
        }
        let width = numberValue(after: "--snapshot-width", in: arguments) ?? defaultSize.width
        let height = numberValue(after: "--snapshot-height", in: arguments) ?? defaultSize.height
        return SnapshotRequest(
            outputURL: outputURL,
            size: CGSize(width: width, height: height),
            surface: surface,
            selectedTab: tabValue(after: "--snapshot-tab", in: arguments)
        )
    }

    @MainActor
    static func render(_ request: SnapshotRequest) throws {
        let app = NSApplication.shared
        app.setActivationPolicy(.prohibited)

        let model = try makeSnapshotModel()
        model.selectedTab = request.selectedTab
        if CommandLine.arguments.contains("--snapshot-compact") { model.setCompact(true) }
        if let scene = stringValue(after: "--snapshot-scene", in: CommandLine.arguments) { model.setScene(scene) }
        let content: AnyView
        switch request.surface {
        case .journal:
            model.journalTab = stringValue(after: "--snapshot-journal-tab", in: CommandLine.arguments) ?? "集市"
            content = AnyView(FarmJournalView(model: model))
        case .farm:
            content = AnyView(FarmGameWindowView(model: model))
        case .controlPanel:
            content = AnyView(FarmControlPanelView(model: model))
        }
        let rootView = content
            .frame(width: request.size.width, height: request.size.height)
            .environment(\.colorScheme, .light)

        let hostingView = NSHostingView(rootView: rootView)
        hostingView.frame = NSRect(origin: .zero, size: request.size)
        hostingView.appearance = NSAppearance(named: .aqua)
        hostingView.wantsLayer = true

        let window = NSWindow(
            contentRect: hostingView.frame,
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )
        window.contentView = hostingView
        window.displayIfNeeded()
        hostingView.layoutSubtreeIfNeeded()
        hostingView.displayIfNeeded()
        RunLoop.main.run(until: Date().addingTimeInterval(0.8))

        guard let bitmap = hostingView.bitmapImageRepForCachingDisplay(in: hostingView.bounds) else {
            throw SnapshotError.bitmapCreationFailed
        }
        hostingView.cacheDisplay(in: hostingView.bounds, to: bitmap)

        guard let data = bitmap.representation(using: .png, properties: [:]) else {
            throw SnapshotError.pngEncodingFailed
        }

        try FileManager.default.createDirectory(
            at: request.outputURL.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        try data.write(to: request.outputURL, options: [.atomic])
    }

    private static func numberValue(after flag: String, in arguments: [String]) -> Double? {
        stringValue(after: flag, in: arguments).flatMap(Double.init)
    }

    private static func stringValue(after flag: String, in arguments: [String]) -> String? {
        guard let flagIndex = arguments.firstIndex(of: flag),
              arguments.indices.contains(flagIndex + 1) else {
            return nil
        }
        return arguments[flagIndex + 1]
    }

    private static func tabValue(after flag: String, in arguments: [String]) -> AppTab {
        switch stringValue(after: flag, in: arguments) {
        case "focus":
            return .focus
        case "settings":
            return .settings
        default:
            return .farm
        }
    }

    @MainActor
    private static func makeSnapshotModel() throws -> AppViewModel {
        let store = PersistenceStore(fileURL: snapshotStateURL())
        // Snapshot rendering should never depend on the developer's real save
        // file, so seed a temporary store with deterministic sample state.
        try store.save(AppPersistedState(gameState: snapshotGameState(), windowSettings: WindowSettings()))
        return AppViewModel(store: store)
    }

    private static func snapshotStateURL() -> URL {
        FileManager.default.temporaryDirectory
            .appendingPathComponent("typing-farmer-snapshot-\(UUID().uuidString)", isDirectory: true)
            .appendingPathComponent("state.json")
    }

    static func snapshotGameState() -> GameState {
        var state = GameState.defaultState()
        state.coins = 1268
        state.progression.experience = 370
        state.progression.harvests = ["wheat": 42, "tomato": 26, "corn": 13, "strawberry": 7]
        state.progression.ownedDecorations = Set(FarmDecoration.all.map(\.id))
        for (index, item) in FarmDecoration.all.enumerated() { state.progression.decorationSlots[String(index)] = item.id }
        for offset in -6...0 {
            let day = Calendar.current.date(byAdding: .day, value: offset, to: Date())!
            let key = DateKey.key(for: day)
            state.dailyStats[key] = DailyStats(dateKey: key, keyboardCount: 840 + (offset + 6) * 179, mouseCount: 75 + (offset + 6) * 43, focusSessions: 2)
        }
        state.progression.hourlyInputs[DateKey.key(for: Date())] = (0..<24).map { (8...19).contains($0) ? ($0 * 137) % 400 : 0 }
        for key in KeyboardLayout.allKeys { state.progression.keyCounts[String(key.keyCode)] = (key.keyCode * 197) % 1000 }
        state.unlockedCropIDs = Set(CropDefinition.defaults.map(\.id))
        state.selectedCropID = "tomato"
        state.adoptedPets = [
            PetState(definitionID: "dog", adoptedAt: Date(timeIntervalSince1970: 1)),
            PetState(definitionID: "cat", adoptedAt: Date(timeIntervalSince1970: 2)),
            PetState(definitionID: "dog", adoptedAt: Date(timeIntervalSince1970: 3))
        ]

        // Mix mature and growing plots across crop types to exercise the visual
        // states that are most likely to regress in the offscreen renderer.
        let crops = Dictionary(uniqueKeysWithValues: CropDefinition.defaults.map { ($0.id, $0) })
        let cropIDs = CropDefinition.defaults.map(\.id)
        for index in state.keyPlots.indices {
            let cropID = cropIDs[(index / 5) % cropIDs.count]
            state.keyPlots[index].cropID = cropID
            let requirement = crops[cropID]?.growRequirement ?? 10
            if index % 11 < 2 {
                state.keyPlots[index].progress = requirement
            } else {
                state.keyPlots[index].progress = max(1, requirement * (3 + index % 6) / 10)
            }
        }

        state.tasks = [
            FarmTask(title: "整理今日输入目标"),
            FarmTask(title: "完成 2 轮专注")
        ]
        return state
    }
}

enum SnapshotError: Error {
    case bitmapCreationFailed
    case pngEncodingFailed
}
