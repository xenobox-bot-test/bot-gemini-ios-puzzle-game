import Foundation

public enum PuzzleTheme: String, Codable, CaseIterable, Equatable, Sendable {
    case classic
    case highContrast
    case dark
}

public struct PuzzleSettings: Codable, Equatable, Sendable {
    public static let defaultSettings = PuzzleSettings()

    public var soundEnabled: Bool
    public var hapticsEnabled: Bool
    public var reducedMotion: Bool
    public var theme: PuzzleTheme

    public init(
        soundEnabled: Bool = true,
        hapticsEnabled: Bool = true,
        reducedMotion: Bool = false,
        theme: PuzzleTheme = .classic
    ) {
        self.soundEnabled = soundEnabled
        self.hapticsEnabled = hapticsEnabled
        self.reducedMotion = reducedMotion
        self.theme = theme
    }

    public mutating func toggleSound() {
        soundEnabled.toggle()
    }

    public mutating func toggleHaptics() {
        hapticsEnabled.toggle()
    }

    public mutating func toggleReducedMotion() {
        reducedMotion.toggle()
    }

    public mutating func selectTheme(_ newTheme: PuzzleTheme) {
        theme = newTheme
    }
}

public enum PuzzleSettingsPersistenceError: Error, Equatable, Sendable {
    case unsupportedSchemaVersion(Int)
    case corruptedData
}

public struct PersistedPuzzleSettings: Codable, Equatable, Sendable {
    public static let currentSchemaVersion = 1

    public let schemaVersion: Int
    public let settings: PuzzleSettings

    public init(
        schemaVersion: Int = PersistedPuzzleSettings.currentSchemaVersion,
        settings: PuzzleSettings
    ) {
        self.schemaVersion = schemaVersion
        self.settings = settings
    }

    public func validate() throws {
        guard schemaVersion == Self.currentSchemaVersion else {
            throw PuzzleSettingsPersistenceError.unsupportedSchemaVersion(schemaVersion)
        }
    }
}

public protocol PuzzleSettingsStore {
    func save(_ settings: PuzzleSettings) throws
    func load() throws -> PuzzleSettings?
    func clear() throws
}

public final class InMemoryPuzzleSettingsStore: PuzzleSettingsStore {
    private var storedData: Data?
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init() {}

    public func storeRawData(_ data: Data) {
        storedData = data
    }

    public func save(_ settings: PuzzleSettings) throws {
        let payload = PersistedPuzzleSettings(settings: settings)
        try payload.validate()
        storedData = try encoder.encode(payload)
    }

    public func load() throws -> PuzzleSettings? {
        guard let data = storedData else {
            return nil
        }
        let payload: PersistedPuzzleSettings
        do {
            payload = try decoder.decode(PersistedPuzzleSettings.self, from: data)
        } catch {
            throw PuzzleSettingsPersistenceError.corruptedData
        }
        try payload.validate()
        return payload.settings
    }

    public func clear() throws {
        storedData = nil
    }
}

public final class FilePuzzleSettingsStore: PuzzleSettingsStore {
    public let fileURL: URL
    private let fileManager: FileManager
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(fileURL: URL, fileManager: FileManager = .default) {
        self.fileURL = fileURL
        self.fileManager = fileManager
    }

    public func save(_ settings: PuzzleSettings) throws {
        let payload = PersistedPuzzleSettings(settings: settings)
        try payload.validate()
        let data = try encoder.encode(payload)
        let directory = fileURL.deletingLastPathComponent()
        try fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
        try data.write(to: fileURL, options: .atomic)
    }

    public func load() throws -> PuzzleSettings? {
        guard fileManager.fileExists(atPath: fileURL.path) else {
            return nil
        }
        let data = try Data(contentsOf: fileURL)
        let payload: PersistedPuzzleSettings
        do {
            payload = try decoder.decode(PersistedPuzzleSettings.self, from: data)
        } catch {
            throw PuzzleSettingsPersistenceError.corruptedData
        }
        try payload.validate()
        return payload.settings
    }

    public func clear() throws {
        if fileManager.fileExists(atPath: fileURL.path) {
            try fileManager.removeItem(at: fileURL)
        }
    }
}
