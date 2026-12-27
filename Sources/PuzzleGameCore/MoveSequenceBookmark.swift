import Foundation

public struct MoveSequenceBookmarkEntry: Codable, Equatable, Sendable, Identifiable {
    public let id: String
    public let title: String
    public let moveCount: Int
    public let score: Int
    public let highestTile: Int
    public let savedAt: Date

    public init(
        id: String = UUID().uuidString,
        title: String,
        moveCount: Int,
        score: Int,
        highestTile: Int,
        savedAt: Date = Date()
    ) {
        self.id = id
        self.title = title.trimmingCharacters(in: .whitespacesAndNewlines)
        self.moveCount = max(0, moveCount)
        self.score = max(0, score)
        self.highestTile = max(0, highestTile)
        self.savedAt = savedAt
    }

    public var summaryLabel: String {
        "\(title) · Move \(moveCount) · \(score)"
    }
}

public struct MoveSequenceBookmarkSnapshot: Codable, Equatable, Sendable {
    public let entries: [MoveSequenceBookmarkEntry]
    public let maxEntries: Int

    public init(entries: [MoveSequenceBookmarkEntry] = [], maxEntries: Int = 10) {
        let clampedCap = max(1, maxEntries)
        self.maxEntries = clampedCap
        self.entries = Array(entries.prefix(clampedCap))
    }

    public var isEmpty: Bool {
        entries.isEmpty
    }

    public var isFull: Bool {
        entries.count >= maxEntries
    }
}

public enum MoveSequenceBookmarkError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed
    case invalidTitle
    case capacityReached
    case duplicateID

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Move sequence bookmarks could not be loaded."
        case .saveFailed:
            return "Move sequence bookmarks could not be saved."
        case .invalidTitle:
            return "Bookmark title must not be empty."
        case .capacityReached:
            return "Move sequence bookmark list is full."
        case .duplicateID:
            return "A bookmark with this ID already exists."
        }
    }
}

public protocol MoveSequenceBookmarkStore: AnyObject {
    func load() throws -> MoveSequenceBookmarkSnapshot?
    func save(_ snapshot: MoveSequenceBookmarkSnapshot) throws
    func clear()
}

public final class InMemoryMoveSequenceBookmarkStore: MoveSequenceBookmarkStore {
    private var snapshot: MoveSequenceBookmarkSnapshot?

    public init(initialSnapshot: MoveSequenceBookmarkSnapshot? = nil) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> MoveSequenceBookmarkSnapshot? {
        snapshot
    }

    public func save(_ snapshot: MoveSequenceBookmarkSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = nil
    }
}

public final class UserDefaultsMoveSequenceBookmarkStore: MoveSequenceBookmarkStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.move_sequence_bookmark.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> MoveSequenceBookmarkSnapshot? {
        guard let data = userDefaults.data(forKey: key) else {
            return nil
        }
        do {
            let decoded = try decoder.decode(MoveSequenceBookmarkSnapshot.self, from: data)
            guard decoded.entries.allSatisfy({ !$0.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }),
                  Set(decoded.entries.map(\.id)).count == decoded.entries.count else {
                throw MoveSequenceBookmarkError.corruptedData
            }
            return decoded
        } catch let error as MoveSequenceBookmarkError {
            throw error
        } catch {
            throw MoveSequenceBookmarkError.corruptedData
        }
    }

    public func save(_ snapshot: MoveSequenceBookmarkSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw MoveSequenceBookmarkError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class MoveSequenceBookmarkController {
    private let store: MoveSequenceBookmarkStore
    public private(set) var snapshot: MoveSequenceBookmarkSnapshot
    public private(set) var lastError: MoveSequenceBookmarkError?

    public init(
        store: MoveSequenceBookmarkStore = InMemoryMoveSequenceBookmarkStore(),
        maxEntries: Int = 10
    ) {
        self.store = store
        do {
            if let loaded = try store.load() {
                self.snapshot = MoveSequenceBookmarkSnapshot(entries: loaded.entries, maxEntries: maxEntries)
            } else {
                self.snapshot = MoveSequenceBookmarkSnapshot(maxEntries: maxEntries)
            }
            self.lastError = nil
        } catch let error as MoveSequenceBookmarkError {
            self.snapshot = MoveSequenceBookmarkSnapshot(maxEntries: maxEntries)
            self.lastError = error
        } catch {
            self.snapshot = MoveSequenceBookmarkSnapshot(maxEntries: maxEntries)
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func addBookmark(
        id: String = UUID().uuidString,
        title: String,
        moveCount: Int,
        score: Int,
        highestTile: Int,
        savedAt: Date = Date()
    ) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            lastError = .invalidTitle
            return false
        }
        guard !snapshot.entries.contains(where: { $0.id == id }) else {
            lastError = .duplicateID
            return false
        }
        guard !snapshot.isFull else {
            lastError = .capacityReached
            return false
        }
        let entry = MoveSequenceBookmarkEntry(
            id: id,
            title: trimmed,
            moveCount: moveCount,
            score: score,
            highestTile: highestTile,
            savedAt: savedAt
        )
        return persist(MoveSequenceBookmarkSnapshot(
            entries: [entry] + snapshot.entries,
            maxEntries: snapshot.maxEntries
        ))
    }

    @discardableResult
    public func renameBookmark(id: String, to newTitle: String) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        let trimmed = newTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            lastError = .invalidTitle
            return false
        }
        guard let index = snapshot.entries.firstIndex(where: { $0.id == id }) else {
            return false
        }
        let existing = snapshot.entries[index]
        guard existing.title != trimmed else {
            return false
        }
        var updated = snapshot.entries
        updated[index] = MoveSequenceBookmarkEntry(
            id: existing.id,
            title: trimmed,
            moveCount: existing.moveCount,
            score: existing.score,
            highestTile: existing.highestTile,
            savedAt: existing.savedAt
        )
        return persist(MoveSequenceBookmarkSnapshot(entries: updated, maxEntries: snapshot.maxEntries))
    }

    @discardableResult
    public func removeBookmark(id: String) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        let updated = snapshot.entries.filter { $0.id != id }
        guard updated.count != snapshot.entries.count else {
            return false
        }
        return persist(MoveSequenceBookmarkSnapshot(entries: updated, maxEntries: snapshot.maxEntries))
    }

    public func reset() {
        store.clear()
        snapshot = MoveSequenceBookmarkSnapshot(maxEntries: snapshot.maxEntries)
        lastError = nil
    }

    private func persist(_ updated: MoveSequenceBookmarkSnapshot) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard updated != snapshot else {
            return false
        }
        do {
            try store.save(updated)
            snapshot = updated
            lastError = nil
            return true
        } catch let error as MoveSequenceBookmarkError {
            lastError = error
            return false
        } catch {
            lastError = .saveFailed
            return false
        }
    }
}

#if canImport(SwiftUI)
import SwiftUI

public enum MoveSequenceBookmarkVisualState: String, Equatable, Sendable {
    case empty
    case populated
    case full
}

@available(macOS 11.0, iOS 14.0, *)
public struct MoveSequenceBookmarkCardView: View {
    public let snapshot: MoveSequenceBookmarkSnapshot
    public let onRemove: ((String) -> Void)?

    public init(snapshot: MoveSequenceBookmarkSnapshot, onRemove: ((String) -> Void)? = nil) {
        self.snapshot = snapshot
        self.onRemove = onRemove
    }

    public var visualState: MoveSequenceBookmarkVisualState {
        if snapshot.isEmpty {
            return .empty
        }
        return snapshot.isFull ? .full : .populated
    }

    public var accessibilitySummary: String {
        snapshot.isEmpty
            ? "No move sequence bookmarks saved"
            : "\(snapshot.entries.count) of \(snapshot.maxEntries) move sequence bookmarks saved"
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Move Sequence Bookmarks")
                .font(.headline)
            if snapshot.isEmpty {
                Text("Save key board moments to revisit later.")
                    .font(.caption)
                    .foregroundColor(.secondary)
            } else {
                ForEach(snapshot.entries.prefix(3)) { entry in
                    HStack {
                        Text(entry.summaryLabel)
                            .font(.caption)
                        Spacer()
                        if let onRemove {
                            Button("Remove") {
                                onRemove(entry.id)
                            }
                            .accessibilityLabel("Remove bookmark \(entry.title)")
                        }
                    }
                }
            }
        }
        .padding(12)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(accessibilitySummary)
    }
}

@available(macOS 11.0, iOS 14.0, *)
public struct MoveSequenceBookmarkErrorBannerView: View {
    public let error: MoveSequenceBookmarkError
    public let onReset: () -> Void

    public init(error: MoveSequenceBookmarkError, onReset: @escaping () -> Void) {
        self.error = error
        self.onReset = onReset
    }

    public var body: some View {
        HStack {
            Text(error.userFacingMessage)
                .font(.footnote)
            Spacer()
            Button("Reset", action: onReset)
                .accessibilityLabel("Reset move sequence bookmarks")
        }
        .padding(10)
    }
}
#endif
