import Foundation
import TypingFarmerCore

public struct WindowSettings: Codable, Equatable, Sendable {
    public var isSoundEnabled: Bool
    public var isCompact: Bool
    public var scene: String
    public var isAlwaysOnTop: Bool
    public var isVisible: Bool
    public var isMusicEnabled: Bool
    public var x: Double?
    public var y: Double?
    public var width: Double
    public var height: Double

    public init(
        isAlwaysOnTop: Bool = false,
        isCompact: Bool = false,
        isSoundEnabled: Bool = true,
        scene: String = "白昼",
        isVisible: Bool = true,
        isMusicEnabled: Bool = false,
        x: Double? = nil,
        y: Double? = nil,
        width: Double = 1040,
        height: Double = 680
    ) {
        self.isSoundEnabled = isSoundEnabled
        self.isCompact = isCompact
        self.scene = ["白昼", "黄昏", "夜晚"].contains(scene) ? scene : "白昼"
        self.isAlwaysOnTop = isAlwaysOnTop
        self.isVisible = isVisible
        self.isMusicEnabled = isMusicEnabled
        self.x = x
        self.y = y
        self.width = max(1040, width)
        self.height = max(680, height)
    }

    enum CodingKeys: String, CodingKey {
        case isAlwaysOnTop
        case isCompact
        case isSoundEnabled
        case scene
        case isVisible
        case isMusicEnabled
        case x
        case y
        case width
        case height
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.init(
            isAlwaysOnTop: try container.decodeIfPresent(Bool.self, forKey: .isAlwaysOnTop) ?? false,
            isCompact: try container.decodeIfPresent(Bool.self, forKey: .isCompact) ?? false,
            isSoundEnabled: try container.decodeIfPresent(Bool.self, forKey: .isSoundEnabled) ?? true,
            scene: try container.decodeIfPresent(String.self, forKey: .scene) ?? "白昼",
            isVisible: try container.decodeIfPresent(Bool.self, forKey: .isVisible) ?? true,
            isMusicEnabled: try container.decodeIfPresent(Bool.self, forKey: .isMusicEnabled) ?? false,
            x: try container.decodeIfPresent(Double.self, forKey: .x),
            y: try container.decodeIfPresent(Double.self, forKey: .y),
            width: try container.decodeIfPresent(Double.self, forKey: .width) ?? 1040,
            height: try container.decodeIfPresent(Double.self, forKey: .height) ?? 680
        )
    }
}

public struct AppPersistedState: Codable, Equatable, Sendable {
    public static let currentVersion = 1

    public var version: Int
    public var gameState: GameState
    public var windowSettings: WindowSettings

    public init(
        version: Int = AppPersistedState.currentVersion,
        gameState: GameState = .defaultState(),
        windowSettings: WindowSettings = WindowSettings()
    ) {
        self.version = version
        self.gameState = gameState
        self.windowSettings = windowSettings
    }

    public static func defaultState() -> AppPersistedState {
        AppPersistedState()
    }

    enum CodingKeys: String, CodingKey {
        case version
        case gameState
        case windowSettings
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        if let decodedGameState = try container.decodeIfPresent(GameState.self, forKey: .gameState) {
            version = try container.decodeIfPresent(Int.self, forKey: .version) ?? AppPersistedState.currentVersion
            gameState = decodedGameState
            windowSettings = try container.decodeIfPresent(WindowSettings.self, forKey: .windowSettings) ?? WindowSettings()
            migrate()
            return
        }

        // Older builds wrote GameState directly at the top level. Keep that
        // shape readable so existing local farms survive the wrapper migration.
        version = AppPersistedState.currentVersion
        gameState = try GameState(from: decoder)
        windowSettings = try container.decodeIfPresent(WindowSettings.self, forKey: .windowSettings) ?? WindowSettings()
        migrate()
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(version, forKey: .version)
        try container.encode(gameState, forKey: .gameState)
        try container.encode(windowSettings, forKey: .windowSettings)
    }

    private mutating func migrate() {
        if version < AppPersistedState.currentVersion {
            version = AppPersistedState.currentVersion
        }
    }
}

public enum PersistenceStoreError: LocalizedError {
    case corruptPrimaryFileRequiresQuarantine(URL)

    public var errorDescription: String? {
        switch self {
        case .corruptPrimaryFileRequiresQuarantine(let fileURL):
            return "The primary save at \(fileURL.path) is corrupt and must be quarantined before it can be replaced."
        }
    }
}

public final class PersistenceStore {
    public let fileURL: URL
    public let lastKnownGoodFileURL: URL

    public init(fileURL: URL? = nil, lastKnownGoodFileURL: URL? = nil) {
        let resolvedFileURL: URL
        if let fileURL {
            resolvedFileURL = fileURL
        } else {
            let baseURL = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
                ?? FileManager.default.homeDirectoryForCurrentUser
            resolvedFileURL = baseURL
                .appendingPathComponent("TypingFarmerMac", isDirectory: true)
                .appendingPathComponent("state.json")
        }

        self.fileURL = resolvedFileURL
        self.lastKnownGoodFileURL = lastKnownGoodFileURL
            ?? Self.lastKnownGoodURL(for: resolvedFileURL)
    }

    public func load() throws -> AppPersistedState {
        guard FileManager.default.fileExists(atPath: fileURL.path) else {
            return .defaultState()
        }

        let data = try Data(contentsOf: fileURL)
        return try Self.decode(data)
    }

    public func loadLastKnownGood() throws -> AppPersistedState? {
        guard FileManager.default.fileExists(atPath: lastKnownGoodFileURL.path) else {
            return nil
        }

        let data = try Data(contentsOf: lastKnownGoodFileURL)
        return try Self.decode(data)
    }

    @discardableResult
    public func quarantineCorruptPrimaryFile() throws -> URL? {
        guard FileManager.default.fileExists(atPath: fileURL.path) else {
            return nil
        }

        let data = try Data(contentsOf: fileURL)
        do {
            _ = try Self.decode(data)
            return nil
        } catch {
            let quarantineURL = Self.quarantineURL(for: fileURL)
            try FileManager.default.moveItem(at: fileURL, to: quarantineURL)
            return quarantineURL
        }
    }

    public func save(_ state: AppPersistedState) throws {
        let directoryURL = fileURL.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: directoryURL, withIntermediateDirectories: true)

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(state)

        if FileManager.default.fileExists(atPath: fileURL.path) {
            let existingData = try Data(contentsOf: fileURL)
            do {
                _ = try Self.decode(existingData)
            } catch {
                throw PersistenceStoreError.corruptPrimaryFileRequiresQuarantine(fileURL)
            }
            try FileManager.default.createDirectory(
                at: lastKnownGoodFileURL.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
            try existingData.write(to: lastKnownGoodFileURL, options: [.atomic])
        }

        try data.write(to: fileURL, options: [.atomic])
    }

    private static func decode(_ data: Data) throws -> AppPersistedState {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode(AppPersistedState.self, from: data)
    }

    private static func lastKnownGoodURL(for fileURL: URL) -> URL {
        let baseName = fileURL.deletingPathExtension().lastPathComponent
        let pathExtension = fileURL.pathExtension
        let fileName = "\(baseName).last-known-good"
            + (pathExtension.isEmpty ? "" : ".\(pathExtension)")
        return fileURL.deletingLastPathComponent().appendingPathComponent(fileName)
    }

    private static func quarantineURL(for fileURL: URL) -> URL {
        let baseName = fileURL.deletingPathExtension().lastPathComponent
        let pathExtension = fileURL.pathExtension
        let fileName = "\(baseName).corrupt-\(UUID().uuidString)"
            + (pathExtension.isEmpty ? "" : ".\(pathExtension)")
        return fileURL.deletingLastPathComponent().appendingPathComponent(fileName)
    }
}
