import Foundation

public struct BoardSnapshotRecord: Codable, Equatable, Sendable, Identifiable {
    public let id: String
    public let dateKey: String
    public let boardSize: Int
    public let score: Int
    public let highestTile: Int
    public let moveCount: Int
    public let savedAt: Date

    public init(
        id: String? = nil,
        dateKey: String,
        boardSize: Int,
        score: Int,
        highestTile: Int,
        moveCount: Int,
        savedAt: Date = Date()
    ) {
        self.id = id ?? dateKey
        self.dateKey = dateKey
        self.boardSize = max(2, boardSize)
        self.score = max(0, score)
        self.highestTile = max(0, highestTile)
        self.moveCount = max(0, moveCount)
        self.savedAt = savedAt
    }

    public var summaryText: String {
        "\(dateKey) · \(boardSize)x\(boardSize) · \(score) pts · max \(highestTile)"
    }
}

public enum BoardSnapshotGalleryError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed
}

public struct BoardSnapshotGallerySnapshot: Codable, Equatable, Sendable {
    public var records: [BoardSnapshotRecord]
    public var maxCapacity: Int

    public init(records: [BoardSnapshotRecord] = [], maxCapacity: Int = 14) {
        self.maxCapacity = max(1, maxCapacity)
        self.records = Array(records.prefix(self.maxCapacity))
    }

    public var bestScore: Int {
        records.map(\.score).max() ?? 0
    }

    public var highestTileEver: Int {
        records.map(\.highestTile).max() ?? 0
    }

    public var isEmpty: Bool {
        records.isEmpty
    }
}

public protocol BoardSnapshotGalleryStore {
    func load() throws -> BoardSnapshotGallerySnapshot?
    func save(_ snapshot: BoardSnapshotGallerySnapshot) throws
    func clear()
}

public final class InMemoryBoardSnapshotGalleryStore: BoardSnapshotGalleryStore {
    public var storedSnapshot: BoardSnapshotGallerySnapshot?
    public var shouldThrowCorrupted: Bool
    public var shouldThrowOnSave: Bool

    public init(
        storedSnapshot: BoardSnapshotGallerySnapshot? = nil,
        shouldThrowCorrupted: Bool = false,
        shouldThrowOnSave: Bool = false
    ) {
        self.storedSnapshot = storedSnapshot
        self.shouldThrowCorrupted = shouldThrowCorrupted
        self.shouldThrowOnSave = shouldThrowOnSave
    }

    public func load() throws -> BoardSnapshotGallerySnapshot? {
        if shouldThrowCorrupted {
            throw BoardSnapshotGalleryError.corruptedData
        }
        return storedSnapshot
    }

    public func save(_ snapshot: BoardSnapshotGallerySnapshot) throws {
        if shouldThrowOnSave {
            throw BoardSnapshotGalleryError.saveFailed
        }
        storedSnapshot = snapshot
    }

    public func clear() {
        storedSnapshot = nil
    }
}

public final class UserDefaultsBoardSnapshotGalleryStore: BoardSnapshotGalleryStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(userDefaults: UserDefaults = .standard, key: String = "puzzle.board_snapshot_gallery.v1") {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> BoardSnapshotGallerySnapshot? {
        guard let data = userDefaults.data(forKey: key) else {
            return nil
        }
        do {
            return try decoder.decode(BoardSnapshotGallerySnapshot.self, from: data)
        } catch {
            throw BoardSnapshotGalleryError.corruptedData
        }
    }

    public func save(_ snapshot: BoardSnapshotGallerySnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw BoardSnapshotGalleryError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class BoardSnapshotGalleryController {
    private let store: BoardSnapshotGalleryStore
    public private(set) var snapshot: BoardSnapshotGallerySnapshot
    public private(set) var lastError: BoardSnapshotGalleryError?

    public init(store: BoardSnapshotGalleryStore, maxCapacity: Int = 14) {
        self.store = store
        do {
            if let loaded = try store.load() {
                self.snapshot = BoardSnapshotGallerySnapshot(
                    records: loaded.records,
                    maxCapacity: max(1, loaded.maxCapacity)
                )
            } else {
                self.snapshot = BoardSnapshotGallerySnapshot(records: [], maxCapacity: maxCapacity)
            }
            self.lastError = nil
        } catch let error as BoardSnapshotGalleryError {
            self.snapshot = BoardSnapshotGallerySnapshot(records: [], maxCapacity: maxCapacity)
            self.lastError = error
        } catch {
            self.snapshot = BoardSnapshotGallerySnapshot(records: [], maxCapacity: maxCapacity)
            self.lastError = .corruptedData
        }
    }

    public func record(_ entry: BoardSnapshotRecord) {
        if let existing = snapshot.records.first(where: { $0.id == entry.id }),
           existing.score > entry.score {
            return
        }
        var updated = snapshot.records.filter { $0.id != entry.id }
        updated.insert(entry, at: 0)
        updated.sort { $0.savedAt > $1.savedAt }
        let next = BoardSnapshotGallerySnapshot(records: updated, maxCapacity: snapshot.maxCapacity)
        guard next != snapshot else {
            return
        }
        persist(next)
    }

    public func reset() {
        store.clear()
        snapshot = BoardSnapshotGallerySnapshot(records: [], maxCapacity: snapshot.maxCapacity)
        lastError = nil
    }

    private func persist(_ next: BoardSnapshotGallerySnapshot) {
        guard lastError != .corruptedData else {
            return
        }
        do {
            try store.save(next)
            snapshot = next
            lastError = nil
        } catch let error as BoardSnapshotGalleryError {
            lastError = error
        } catch {
            lastError = .saveFailed
        }
    }
}

#if canImport(SwiftUI)
import SwiftUI

@available(macOS 11.0, iOS 14.0, *)
public struct BoardSnapshotGalleryCardView: View {
    public enum VisualState: Equatable, Sendable {
        case normal
        case warning
        case error
    }

    public let snapshot: BoardSnapshotGallerySnapshot
    public let error: BoardSnapshotGalleryError?
    public let onReset: (() -> Void)?

    public init(
        snapshot: BoardSnapshotGallerySnapshot,
        error: BoardSnapshotGalleryError? = nil,
        onReset: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.error = error
        self.onReset = onReset
    }

    public var isAtCapacity: Bool {
        snapshot.records.count >= snapshot.maxCapacity
    }

    public var visualState: VisualState {
        if error != nil {
            return .error
        }
        if isAtCapacity {
            return .warning
        }
        return .normal
    }

    public var headerText: String {
        "Snapshot Gallery (\(snapshot.records.count)/\(snapshot.maxCapacity))"
    }

    public var statusAccessibilityLabel: String {
        if let error {
            return "Snapshot gallery error: \(error == .corruptedData ? "corrupted data" : "save failed")"
        }
        if snapshot.isEmpty {
            return "Snapshot gallery empty"
        }
        let base = "Snapshot gallery, \(snapshot.records.count) of \(snapshot.maxCapacity) saved, best score \(snapshot.bestScore)"
        if isAtCapacity {
            return "\(base), storage limit reached"
        }
        return base
    }

    public var accessibilityHint: String {
        if error != nil {
            return "Clear to recover saved snapshot gallery"
        }
        if snapshot.isEmpty {
            return "Complete a game to record a snapshot"
        }
        if isAtCapacity {
            return "Oldest snapshots will be replaced or Clear to free space"
        }
        return "Shows your most recent saved board snapshots"
    }

    public var body: some View {
        let backgroundColor: Color
        switch visualState {
        case .error:
            backgroundColor = Color.red.opacity(0.12)
        case .warning:
            backgroundColor = Color.orange.opacity(0.14)
        case .normal:
            backgroundColor = Color.secondary.opacity(0.08)
        }
        return VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(headerText)
                    .font(.caption.weight(.semibold))
                Spacer()
                if let onReset, (!snapshot.isEmpty || error != nil) {
                    Button("Clear", action: onReset)
                        .font(.caption2.weight(.semibold))
                        .accessibilityLabel("Clear snapshot gallery")
                }
            }
            if error != nil {
                Text("Saved snapshot data could not be loaded. Clear to recover.")
                    .font(.caption2)
                    .foregroundColor(.red)
            } else if snapshot.isEmpty {
                Text("Complete a game to record a snapshot.")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            } else {
                if isAtCapacity {
                    Text("Storage limit reached")
                        .font(.caption2.weight(.semibold))
                        .foregroundColor(.orange)
                }
                ForEach(snapshot.records.prefix(3)) { item in
                    Text(item.summaryText)
                        .font(.caption2)
                        .lineLimit(1)
                }
            }
        }
        .padding(10)
        .background(backgroundColor)
        .cornerRadius(10)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(statusAccessibilityLabel)
        .accessibilityHint(accessibilityHint)
    }
}
#endif
