import Foundation
import Testing
import TypingFarmerCore
@testable import TypingFarmerMacSupport

@Suite("TypingFarmerMacSupport persistence")
struct PersistenceTests {
    @Test
    func missingFileLoadsDefaultAppState() throws {
        let temporaryDirectory = try TemporaryDirectory()
        let state = try PersistenceStore(fileURL: temporaryDirectory.fileURL()).load()

        #expect(state.version == AppPersistedState.currentVersion)
        #expect(state.gameState.coins == 0)
        #expect(state.gameState.unlockedCropIDs == Set(["wheat"]))
        #expect(state.gameState.keyPlots.count == MacKeyboardLayout.allKeys.count)
        #expect(state.gameState.adoptedPets.map(\.definitionID) == ["dog"])
        #expect(state.windowSettings == WindowSettings())
    }

    @Test
    func newEnvelopeRoundTripsGameAndWindowState() throws {
        let temporaryDirectory = try TemporaryDirectory()
        let store = PersistenceStore(fileURL: temporaryDirectory.fileURL())
        var gameState = GameState.defaultState()
        gameState.coins = 123
        gameState.tasks = [
            FarmTask(
                id: UUID(uuidString: "AAAAAAAA-BBBB-CCCC-DDDD-EEEEEEEEEEEE")!,
                title: "写日报",
                isDone: true,
                createdAt: Date(timeIntervalSince1970: 10)
            )
        ]
        gameState.keyPlots[0].progress = 7
        gameState.adoptedPets.append(PetState(definitionID: "cat", adoptedAt: Date(timeIntervalSince1970: 20)))
        gameState.pomodoroSettings = PomodoroSettings(durationMinutes: 45)
        let windowSettings = WindowSettings(
            isAlwaysOnTop: false,
            isVisible: false,
            isMusicEnabled: true,
            x: 10,
            y: 20,
            width: 1200,
            height: 720
        )

        try store.save(AppPersistedState(gameState: gameState, windowSettings: windowSettings))
        let loaded = try store.load()

        #expect(loaded.version == AppPersistedState.currentVersion)
        #expect(loaded.gameState.coins == 123)
        #expect(loaded.gameState.tasks == gameState.tasks)
        #expect(loaded.gameState.keyPlots[0].progress == 7)
        #expect(loaded.gameState.adoptedPets == gameState.adoptedPets)
        #expect(loaded.gameState.pomodoroSettings.durationMinutes == 45)
        #expect(loaded.windowSettings == windowSettings)
        #expect(loaded.windowSettings.isMusicEnabled)
    }

    @Test
    func legacyTopLevelGameStateDecodesAndPreservesWindowSettings() throws {
        let temporaryDirectory = try TemporaryDirectory()
        let stateURL = temporaryDirectory.fileURL()
        let json = """
        {
          "version": 2,
          "coins": 77,
          "unlockedCropIDs": ["wheat", "tomato"],
          "keyPlots": [
            {"keyID": "kc_0", "keyCode": 0, "keyLabel": "A", "widthUnits": 1, "cropID": "tomato", "progress": 11}
          ],
          "selectedCropID": "tomato",
          "tasks": [{"id": "\(UUID())", "title": "旧任务", "isDone": false, "createdAt": "2026-06-05T08:00:00Z"}],
          "dailyStats": {},
          "pomodoroSettings": {"durationMinutes": 30},
          "windowSettings": {"isAlwaysOnTop": false, "isVisible": false, "x": 31, "y": 42, "width": 1200, "height": 720}
        }
        """

        try write(json, to: stateURL)
        let loaded = try PersistenceStore(fileURL: stateURL).load()

        #expect(loaded.version == AppPersistedState.currentVersion)
        #expect(loaded.gameState.version == GameState.currentVersion)
        #expect(loaded.gameState.coins == 77)
        #expect(loaded.gameState.selectedCropID == "tomato")
        #expect(loaded.gameState.tasks.map(\.title) == ["旧任务"])
        #expect(loaded.gameState.pomodoroSettings.durationMinutes == 30)
        #expect(loaded.gameState.keyPlots.count == MacKeyboardLayout.allKeys.count)
        #expect(loaded.gameState.keyPlots.first { $0.keyCode == 0 }?.progress == 11)
        #expect(loaded.gameState.adoptedPets.map(\.definitionID) == ["dog"])
        #expect(!loaded.windowSettings.isAlwaysOnTop)
        #expect(!loaded.windowSettings.isVisible)
        #expect(!loaded.windowSettings.isMusicEnabled)
        #expect(loaded.windowSettings.x == 31)
        #expect(loaded.windowSettings.y == 42)
        #expect(loaded.windowSettings.width == 1200)
        #expect(loaded.windowSettings.height == 720)
    }

    @Test
    func legacyVersionOneSaveMigratesToKeyboardPlots() throws {
        let temporaryDirectory = try TemporaryDirectory()
        let stateURL = temporaryDirectory.fileURL()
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

        try write(json, to: stateURL)
        let loaded = try PersistenceStore(fileURL: stateURL).load()

        #expect(loaded.gameState.version == GameState.currentVersion)
        #expect(loaded.gameState.coins == 77)
        #expect(loaded.gameState.unlockedCropIDs.contains("tomato"))
        #expect(loaded.gameState.tasks.map(\.title) == ["旧任务"])
        #expect(loaded.gameState.pomodoroSettings.durationMinutes == 30)
        #expect(loaded.gameState.keyPlots.count == MacKeyboardLayout.allKeys.count)
        #expect(loaded.gameState.adoptedPets.map(\.definitionID) == ["dog"])
        #expect(loaded.windowSettings == WindowSettings())
    }

    @Test
    func corruptFileStillThrowsForViewModelFallback() throws {
        let temporaryDirectory = try TemporaryDirectory()
        let stateURL = temporaryDirectory.fileURL()
        try write("{not json", to: stateURL)

        #expect(throws: DecodingError.self) {
            _ = try PersistenceStore(fileURL: stateURL).load()
        }
    }

    @Test
    func savingLegacyStateMigratesToEnvelopeFormat() throws {
        let temporaryDirectory = try TemporaryDirectory()
        let stateURL = temporaryDirectory.fileURL()
        let legacyJSON = """
        {
          "version": 2,
          "coins": 12,
          "unlockedCropIDs": ["wheat"],
          "keyPlots": [],
          "selectedCropID": "wheat",
          "tasks": [],
          "dailyStats": {},
          "pomodoroSettings": {"durationMinutes": 25},
          "windowSettings": {"isAlwaysOnTop": false, "isVisible": true, "width": 1040, "height": 680}
        }
        """
        let store = PersistenceStore(fileURL: stateURL)

        try write(legacyJSON, to: stateURL)
        try store.save(store.load())

        let data = try Data(contentsOf: stateURL)
        let decodedObject = try JSONSerialization.jsonObject(with: data)
        let object = try #require(decodedObject as? [String: Any])
        #expect(object["gameState"] != nil)
        #expect(object["windowSettings"] != nil)
    }

    @Test
    func duplicateKeyCodesPersistFirstEntryAndNormalizeCanonicalLayout() throws {
        let temporaryDirectory = try TemporaryDirectory()
        let stateURL = temporaryDirectory.fileURL()
        let json = """
        {
          "version": 1,
          "gameState": {
            "version": 3,
            "coins": 9,
            "unlockedCropIDs": ["wheat", "tomato"],
            "keyPlots": [
              {
                "keyID": "legacy-first",
                "keyCode": 0,
                "keyLabel": "Old A",
                "widthUnits": 4,
                "cropID": "tomato",
                "progress": 17,
                "lastHitAt": "2026-06-05T08:00:00Z"
              },
              {
                "keyID": "legacy-duplicate",
                "keyCode": 0,
                "keyLabel": "Duplicate A",
                "widthUnits": 2,
                "cropID": "wheat",
                "progress": 3,
                "lastHitAt": "2026-06-06T08:00:00Z"
              }
            ],
            "selectedCropID": "tomato",
            "tasks": [],
            "dailyStats": {},
            "pomodoroSettings": {"durationMinutes": 25}
          },
          "windowSettings": {
            "isAlwaysOnTop": true,
            "isVisible": true,
            "width": 1040,
            "height": 680
          }
        }
        """
        let store = PersistenceStore(fileURL: stateURL)

        try write(json, to: stateURL)
        let loaded = try store.load()
        let plot = try #require(loaded.gameState.keyPlots.first { $0.keyCode == 0 })
        let canonical = try #require(MacKeyboardLayout.key(forKeyCode: 0))

        #expect(loaded.gameState.keyPlots.count == MacKeyboardLayout.allKeys.count)
        #expect(Set(loaded.gameState.keyPlots.map(\.keyCode)).count == MacKeyboardLayout.allKeys.count)
        #expect(plot.cropID == "tomato")
        #expect(plot.progress == 17)
        #expect(plot.keyID == canonical.keyID)
        #expect(plot.keyLabel == canonical.label)
        #expect(plot.widthUnits == canonical.widthUnits)

        try store.save(loaded)
        let reloaded = try store.load()
        let reloadedPlot = try #require(reloaded.gameState.keyPlots.first { $0.keyCode == 0 })
        #expect(reloadedPlot.cropID == "tomato")
        #expect(reloadedPlot.progress == 17)
        #expect(Set(reloaded.gameState.keyPlots.map(\.keyCode)).count == MacKeyboardLayout.allKeys.count)
    }

    @Test
    func saveBacksUpPreviousValidStateBeforeOverwrite() throws {
        let temporaryDirectory = try TemporaryDirectory()
        let lastKnownGoodURL = temporaryDirectory.fileURL("state.last-known-good.json")
        let store = PersistenceStore(
            fileURL: temporaryDirectory.fileURL(),
            lastKnownGoodFileURL: lastKnownGoodURL
        )
        var first = AppPersistedState.defaultState()
        first.gameState.coins = 10
        var second = AppPersistedState.defaultState()
        second.gameState.coins = 20

        #expect(try store.loadLastKnownGood() == nil)
        try store.save(first)
        #expect(try store.loadLastKnownGood() == nil)

        try store.save(second)

        #expect(try store.load().gameState.coins == 20)
        let lastKnownGood = try store.loadLastKnownGood()
        #expect(try #require(lastKnownGood).gameState.coins == 10)
        #expect(store.lastKnownGoodFileURL == lastKnownGoodURL)
    }

    @Test
    func corruptPrimaryMustBeQuarantinedBeforeSavingReplacement() throws {
        let temporaryDirectory = try TemporaryDirectory()
        let corruptData = Data("{not json".utf8)
        let store = PersistenceStore(
            fileURL: temporaryDirectory.fileURL(),
            lastKnownGoodFileURL: temporaryDirectory.fileURL("state.last-known-good.json")
        )
        var replacement = AppPersistedState.defaultState()
        replacement.gameState.coins = 42
        try corruptData.write(to: store.fileURL)

        do {
            try store.save(replacement)
            Issue.record("Expected corrupt primary save to be rejected")
        } catch PersistenceStoreError.corruptPrimaryFileRequiresQuarantine(let url) {
            #expect(url == store.fileURL)
        } catch {
            Issue.record("Unexpected save error: \(error)")
        }
        #expect(try Data(contentsOf: store.fileURL) == corruptData)
        #expect(!FileManager.default.fileExists(atPath: store.lastKnownGoodFileURL.path))

        let quarantinedPrimaryURL = try store.quarantineCorruptPrimaryFile()
        let quarantineURL = try #require(quarantinedPrimaryURL)
        #expect(!FileManager.default.fileExists(atPath: store.fileURL.path))
        #expect(try Data(contentsOf: quarantineURL) == corruptData)

        try store.save(replacement)
        #expect(try store.load().gameState.coins == 42)
        let validPrimaryQuarantineURL = try store.quarantineCorruptPrimaryFile()
        #expect(validPrimaryQuarantineURL == nil)
    }
}

private final class TemporaryDirectory {
    let url: URL

    init() throws {
        url = FileManager.default.temporaryDirectory
            .appendingPathComponent("TypingFarmerMacTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    }

    deinit {
        try? FileManager.default.removeItem(at: url)
    }

    func fileURL(_ name: String = "state.json") -> URL {
        url.appendingPathComponent(name)
    }
}

private func write(_ string: String, to url: URL) throws {
    try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
    try Data(string.utf8).write(to: url)
}

@Suite("Presentation settings migration")
struct PresentationSettingsTests {
    @Test func compactAndSceneRoundTripAndLegacyDefaults() throws {
        let settings = WindowSettings(isCompact: true, scene: "夜晚", width: 1200, height: 800)
        let state = AppPersistedState(windowSettings: settings)
        let decoded = try JSONDecoder().decode(AppPersistedState.self, from: JSONEncoder().encode(state))
        #expect(decoded.windowSettings == settings)
        let legacy = try JSONDecoder().decode(WindowSettings.self, from: Data("{}".utf8))
        #expect(!legacy.isCompact)
        #expect(legacy.scene == "白昼")
        #expect(WindowSettings(scene: "invalid").scene == "白昼")
    }
}
