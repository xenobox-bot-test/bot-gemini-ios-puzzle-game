import Foundation

public enum GamePersistenceError: Error, Equatable, Sendable {
    case unsupportedSchemaVersion(Int)
    case invalidScore(Int)
    case invalidBestScore(Int)
    case invalidBoardSize(Int)
    case corruptedData
}

public struct PersistedGameState: Codable, Equatable, Sendable {
    public static let currentSchemaVersion = 1

    public let schemaVersion: Int
    public let board: GameBoard
    public let bestScore: Int
    public let previousSnapshot: GameSessionSnapshot?
    public let selectedSize: BoardSizeOption

    public init(
        schemaVersion: Int = PersistedGameState.currentSchemaVersion,
        board: GameBoard,
        bestScore: Int,
        previousSnapshot: GameSessionSnapshot?,
        selectedSize: BoardSizeOption
    ) {
        self.schemaVersion = schemaVersion
        self.board = board
        self.bestScore = bestScore
        self.previousSnapshot = previousSnapshot
        self.selectedSize = selectedSize
    }

    public init(session: GameSession, schemaVersion: Int = PersistedGameState.currentSchemaVersion) {
        self.init(
            schemaVersion: schemaVersion,
            board: session.board,
            bestScore: session.bestScore,
            previousSnapshot: session.previousSnapshot,
            selectedSize: session.selectedSize
        )
    }

    public func validate() throws {
        guard schemaVersion == Self.currentSchemaVersion else {
            throw GamePersistenceError.unsupportedSchemaVersion(schemaVersion)
        }
        guard board.score >= 0 else {
            throw GamePersistenceError.invalidScore(board.score)
        }
        guard bestScore >= 0 else {
            throw GamePersistenceError.invalidBestScore(bestScore)
        }
        guard BoardSizeOption(rawValue: board.size) != nil, board.size == selectedSize.rawValue else {
            throw GamePersistenceError.invalidBoardSize(board.size)
        }
        if let snapshot = previousSnapshot {
            guard snapshot.board.score >= 0 else {
                throw GamePersistenceError.invalidScore(snapshot.board.score)
            }
            guard snapshot.bestScore >= 0 else {
                throw GamePersistenceError.invalidBestScore(snapshot.bestScore)
            }
            guard snapshot.board.size == selectedSize.rawValue else {
                throw GamePersistenceError.invalidBoardSize(snapshot.board.size)
            }
        }
    }

    public func makeSession() throws -> GameSession {
        try validate()
        return GameSession.restoring(
            board: board,
            bestScore: bestScore,
            previousSnapshot: previousSnapshot,
            selectedSize: selectedSize
        )
    }
}

public protocol GameStateStore {
    func save(_ session: GameSession) throws
    func load() throws -> GameSession?
    func clear() throws
}

public final class InMemoryGameStateStore: GameStateStore {
    private var storedData: Data?
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init() {}

    public func storeRawData(_ data: Data) {
        storedData = data
    }

    public func save(_ session: GameSession) throws {
        let payload = PersistedGameState(session: session)
        try payload.validate()
        storedData = try encoder.encode(payload)
    }

    public func load() throws -> GameSession? {
        guard let data = storedData else {
            return nil
        }
        let payload: PersistedGameState
        do {
            payload = try decoder.decode(PersistedGameState.self, from: data)
        } catch {
            throw GamePersistenceError.corruptedData
        }
        return try payload.makeSession()
    }

    public func clear() throws {
        storedData = nil
    }
}

public final class FileGameStateStore: GameStateStore {
    public let fileURL: URL
    private let fileManager: FileManager
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(fileURL: URL, fileManager: FileManager = .default) {
        self.fileURL = fileURL
        self.fileManager = fileManager
    }

    public func save(_ session: GameSession) throws {
        let payload = PersistedGameState(session: session)
        try payload.validate()
        let data = try encoder.encode(payload)
        let directory = fileURL.deletingLastPathComponent()
        try fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
        try data.write(to: fileURL, options: .atomic)
    }

    public func load() throws -> GameSession? {
        guard fileManager.fileExists(atPath: fileURL.path) else {
            return nil
        }
        let data = try Data(contentsOf: fileURL)
        let payload: PersistedGameState
        do {
            payload = try decoder.decode(PersistedGameState.self, from: data)
        } catch {
            throw GamePersistenceError.corruptedData
        }
        return try payload.makeSession()
    }

    public func clear() throws {
        if fileManager.fileExists(atPath: fileURL.path) {
            try fileManager.removeItem(at: fileURL)
        }
    }
}
