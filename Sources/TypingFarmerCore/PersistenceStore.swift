import Foundation

public final class PersistenceStore {
    public let fileURL: URL

    public init(fileURL: URL? = nil) {
        if let fileURL {
            self.fileURL = fileURL
            return
        }

        let baseURL = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.homeDirectoryForCurrentUser
        self.fileURL = baseURL
            .appendingPathComponent("TypingFarmerMac", isDirectory: true)
            .appendingPathComponent("state.json")
    }

    public func load() throws -> GameState {
        guard FileManager.default.fileExists(atPath: fileURL.path) else {
            return .defaultState()
        }

        let data = try Data(contentsOf: fileURL)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        var state = try decoder.decode(GameState.self, from: data)
        migrate(&state)
        return state
    }

    public func save(_ state: GameState) throws {
        let directoryURL = fileURL.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: directoryURL, withIntermediateDirectories: true)

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(state)
        try data.write(to: fileURL, options: [.atomic])
    }

    private func migrate(_ state: inout GameState) {
        if state.version < GameState.currentVersion {
            state.version = GameState.currentVersion
        }
        if state.unlockedCropIDs.isEmpty {
            state.unlockedCropIDs = ["wheat"]
        }
        if state.keyPlots.isEmpty {
            state.keyPlots = KeyboardLayout.defaultKeyPlots(cropID: state.selectedCropID)
        } else {
            state.keyPlots = GameState.normalizedKeyPlots(state.keyPlots)
        }
        if !state.unlockedCropIDs.contains(state.selectedCropID) {
            state.selectedCropID = "wheat"
        }
    }
}
