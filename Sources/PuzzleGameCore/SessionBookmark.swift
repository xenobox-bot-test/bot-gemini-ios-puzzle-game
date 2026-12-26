import Foundation

public struct SessionBookmarkEntry: Codable, Equatable, Identifiable, Sendable {
    public let id: String
    public let label: String
    public let score: Int
    public let highestTile: Int
    public let boardSize: Int
    public let savedAt: Date

    public init(
        id: String = UUID().uuidString,
        label: String,
        score: Int,
        highestTile: Int,
        boardSize: Int,
        savedAt: Date = Date()
    ) {
        self.id = id
        self.label = label
        self.score = max(0, score)
        self.highestTile = max(0, highestTile)
        self.boardSize = max(2, boardSize)
        self.savedAt = savedAt
    }
}

public struct SessionBookmarkSnapshot: Codable, Equatable, Sendable {
    public static let defaultMaxEntries = 5

    public let entries: [SessionBookmarkEntry]
    public let maxEntries: Int

    public init(
        entries: [SessionBookmarkEntry] = [],
        maxEntries: Int = SessionBookmarkSnapshot.defaultMaxEntries
    ) {
        let clampedMax = max(1, maxEntries)
        self.maxEntries = clampedMax
        self.entries = Array(entries.prefix(clampedMax))
    }

    public var isFull: Bool {
        entries.count >= maxEntries
    }

    public var highestSavedScore: Int {
        entries.map(\.score).max() ?? 0
    }
}

public enum SessionBookmarkError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed
    case limitReached(maxEntries: Int)
    case emptyLabel

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Saved bookmarks could not be loaded."
        case .saveFailed:
            return "Bookmark changes could not be saved."
        case .limitReached(let maxEntries):
            return "Bookmark limit reached (\(maxEntries) max)."
        case .emptyLabel:
            return "Enter a label before saving a bookmark."
        }
    }
}

public protocol SessionBookmarkStore {
    func load() throws -> SessionBookmarkSnapshot
    func save(_ snapshot: SessionBookmarkSnapshot) throws
    func clear()
}

public final class InMemorySessionBookmarkStore: SessionBookmarkStore {
    private var snapshot: SessionBookmarkSnapshot

    public init(initialSnapshot: SessionBookmarkSnapshot = SessionBookmarkSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> SessionBookmarkSnapshot {
        snapshot
    }

    public func save(_ snapshot: SessionBookmarkSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = SessionBookmarkSnapshot(maxEntries: snapshot.maxEntries)
    }
}

public final class UserDefaultsSessionBookmarkStore: SessionBookmarkStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.session_bookmarks.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> SessionBookmarkSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return SessionBookmarkSnapshot()
        }
        do {
            return try decoder.decode(SessionBookmarkSnapshot.self, from: data)
        } catch {
            throw SessionBookmarkError.corruptedData
        }
    }

    public func save(_ snapshot: SessionBookmarkSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw SessionBookmarkError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class SessionBookmarkController {
    private let store: SessionBookmarkStore
    public private(set) var snapshot: SessionBookmarkSnapshot
    public private(set) var lastError: SessionBookmarkError?

    public init(store: SessionBookmarkStore = InMemorySessionBookmarkStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as SessionBookmarkError {
            self.snapshot = SessionBookmarkSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = SessionBookmarkSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func addBookmark(
        label: String,
        score: Int,
        highestTile: Int,
        boardSize: Int,
        savedAt: Date = Date()
    ) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        let trimmed = label.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            lastError = .emptyLabel
            return false
        }
        guard !snapshot.isFull else {
            lastError = .limitReached(maxEntries: snapshot.maxEntries)
            return false
        }
        let entry = SessionBookmarkEntry(
            label: trimmed,
            score: score,
            highestTile: highestTile,
            boardSize: boardSize,
            savedAt: savedAt
        )
        var updatedEntries = [entry]
        updatedEntries.append(contentsOf: snapshot.entries)
        let updated = SessionBookmarkSnapshot(entries: updatedEntries, maxEntries: snapshot.maxEntries)
        return persist(updated)
    }

    @discardableResult
    public func removeBookmark(id: String) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        let remaining = snapshot.entries.filter { $0.id != id }
        let updated = SessionBookmarkSnapshot(entries: remaining, maxEntries: snapshot.maxEntries)
        return persist(updated)
    }

    public func reset() {
        store.clear()
        snapshot = SessionBookmarkSnapshot(maxEntries: snapshot.maxEntries)
        lastError = nil
    }

    private func persist(_ updated: SessionBookmarkSnapshot) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        do {
            try store.save(updated)
            snapshot = updated
            lastError = nil
            return true
        } catch let error as SessionBookmarkError {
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

public enum SessionBookmarkVisualState: String, Equatable, Sendable {
    case empty
    case populated
    case full
}

@available(macOS 11.0, iOS 14.0, *)
public struct SessionBookmarkCardView: View {
    public let snapshot: SessionBookmarkSnapshot
    public let onRemove: ((String) -> Void)?

    public init(snapshot: SessionBookmarkSnapshot, onRemove: ((String) -> Void)? = nil) {
        self.snapshot = snapshot
        self.onRemove = onRemove
    }

    public var visualState: SessionBookmarkVisualState {
        if snapshot.entries.isEmpty {
            return .empty
        }
        return snapshot.isFull ? .full : .populated
    }

    public var accessibilitySummary: String {
        switch visualState {
        case .empty:
            return "No session bookmarks saved"
        case .populated:
            let noun = snapshot.entries.count == 1 ? "bookmark" : "bookmarks"
            return "\(snapshot.entries.count) session \(noun) saved, best score \(snapshot.highestSavedScore)"
        case .full:
            return "Session bookmarks full, \(snapshot.entries.count) of \(snapshot.maxEntries) saved"
        }
    }

    public var accessibilityHintText: String {
        switch visualState {
        case .empty:
            return "Save a run snapshot to revisit your best moments."
        case .populated:
            return "Review or remove saved bookmarks below."
        case .full:
            return "Remove an existing bookmark to save a new one."
        }
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label("Bookmarks", systemImage: visualState == .full ? "bookmark.fill" : "bookmark")
                    .font(.caption.weight(.semibold))
                    .foregroundColor(visualState == .full ? .orange : .primary)
                Spacer()
                Text("\(snapshot.entries.count)/\(snapshot.maxEntries)")
                    .font(.caption2.monospacedDigit())
                    .foregroundColor(.secondary)
            }
            if snapshot.entries.isEmpty {
                Text("No saved runs yet.")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            } else {
                ForEach(snapshot.entries) { entry in
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(entry.label)
                                .font(.caption.weight(.medium))
                                .lineLimit(1)
                            Text("\(entry.boardSize)x\(entry.boardSize) · \(entry.score) pts · tile \(entry.highestTile)")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                        }
                        Spacer()
                        if let onRemove {
                            Button(action: { onRemove(entry.id) }) {
                                Image(systemName: "trash")
                                    .font(.caption2)
                            }
                            .buttonStyle(PlainButtonStyle())
                            .accessibilityLabel(Text("Remove \(entry.label)"))
                        }
                    }
                }
            }
        }
        .padding(12)
        .background(Color.secondary.opacity(0.08))
        .cornerRadius(10)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text(accessibilitySummary))
        .accessibilityHint(Text(accessibilityHintText))
    }
}

@available(macOS 11.0, iOS 14.0, *)
public struct SessionBookmarkErrorBannerView: View {
    public let error: SessionBookmarkError
    public let onReset: (() -> Void)?

    public init(error: SessionBookmarkError, onReset: (() -> Void)? = nil) {
        self.error = error
        self.onReset = onReset
    }

    public var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundColor(.orange)
            Text(error.userFacingMessage)
                .font(.caption)
                .foregroundColor(.primary)
            Spacer()
            if let onReset {
                Button("Reset", action: onReset)
                    .font(.caption.weight(.semibold))
            }
        }
        .padding(10)
        .background(Color.orange.opacity(0.12))
        .cornerRadius(10)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text(error.userFacingMessage))
        .accessibilityHint(Text("Activate Reset to clear corrupted bookmarks."))
    }
}
#endif
