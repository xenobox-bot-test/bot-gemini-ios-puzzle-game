import Foundation

public enum DailyChallengeStatsPersistenceError: Error, Equatable, Sendable {
    case unsupportedSchemaVersion(Int)
    case corruptedData
}

public struct PersistedDailyChallengeStats: Codable, Equatable, Sendable {
    public static let currentSchemaVersion = 1

    public let schemaVersion: Int
    public let stats: DailyChallengeStats

    public init(
        schemaVersion: Int = PersistedDailyChallengeStats.currentSchemaVersion,
        stats: DailyChallengeStats
    ) {
        self.schemaVersion = schemaVersion
        self.stats = stats
    }

    public func validate() throws {
        guard schemaVersion == Self.currentSchemaVersion else {
            throw DailyChallengeStatsPersistenceError.unsupportedSchemaVersion(schemaVersion)
        }
    }
}

public protocol DailyChallengeStatsStore {
    func save(_ stats: DailyChallengeStats) throws
    func load() throws -> DailyChallengeStats?
    func clear() throws
}

public final class InMemoryDailyChallengeStatsStore: DailyChallengeStatsStore {
    private var storedData: Data?
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init() {}

    public func storeRawData(_ data: Data) {
        storedData = data
    }

    public func save(_ stats: DailyChallengeStats) throws {
        let payload = PersistedDailyChallengeStats(stats: stats)
        try payload.validate()
        storedData = try encoder.encode(payload)
    }

    public func load() throws -> DailyChallengeStats? {
        guard let data = storedData else {
            return nil
        }
        let payload: PersistedDailyChallengeStats
        do {
            payload = try decoder.decode(PersistedDailyChallengeStats.self, from: data)
        } catch {
            throw DailyChallengeStatsPersistenceError.corruptedData
        }
        try payload.validate()
        return payload.stats
    }

    public func clear() throws {
        storedData = nil
    }
}

public final class FileDailyChallengeStatsStore: DailyChallengeStatsStore {
    public let fileURL: URL
    private let fileManager: FileManager
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(fileURL: URL, fileManager: FileManager = .default) {
        self.fileURL = fileURL
        self.fileManager = fileManager
    }

    public func save(_ stats: DailyChallengeStats) throws {
        let payload = PersistedDailyChallengeStats(stats: stats)
        try payload.validate()
        let data = try encoder.encode(payload)
        let directory = fileURL.deletingLastPathComponent()
        try fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
        try data.write(to: fileURL, options: .atomic)
    }

    public func load() throws -> DailyChallengeStats? {
        guard fileManager.fileExists(atPath: fileURL.path) else {
            return nil
        }
        let data = try Data(contentsOf: fileURL)
        let payload: PersistedDailyChallengeStats
        do {
            payload = try decoder.decode(PersistedDailyChallengeStats.self, from: data)
        } catch {
            throw DailyChallengeStatsPersistenceError.corruptedData
        }
        try payload.validate()
        return payload.stats
    }

    public func clear() throws {
        if fileManager.fileExists(atPath: fileURL.path) {
            try fileManager.removeItem(at: fileURL)
        }
    }
}
