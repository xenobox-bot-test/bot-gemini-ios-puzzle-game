import Foundation

public struct TileMergeMilestoneFeedEntry: Codable, Equatable, Sendable, Identifiable {
    public let id: String
    public let tileValue: Int
    public let moveCount: Int
    public let recordedAt: Date

    public init(
        id: String? = nil,
        tileValue: Int,
        moveCount: Int,
        recordedAt: Date = Date()
    ) {
        self.id = id ?? "\(tileValue)-\(moveCount)"
        self.tileValue = max(2, tileValue)
        self.moveCount = max(0, moveCount)
        self.recordedAt = recordedAt
    }

    public var label: String {
        "Reached \(tileValue) in \(moveCount) moves"
    }
}

public struct TileMergeMilestoneFeedSnapshot: Codable, Equatable, Sendable {
    public let entries: [TileMergeMilestoneFeedEntry]
    public let maxEntries: Int
    public let pinnedEntryID: String?

    public init(
        entries: [TileMergeMilestoneFeedEntry] = [],
        maxEntries: Int = 8,
        pinnedEntryID: String? = nil
    ) {
        let clampedCap = max(1, maxEntries)
        self.maxEntries = clampedCap
        self.entries = Array(entries.prefix(clampedCap))
        if let pinnedEntryID, self.entries.contains(where: { $0.id == pinnedEntryID }) {
            self.pinnedEntryID = pinnedEntryID
        } else {
            self.pinnedEntryID = nil
        }
    }

    public var isEmpty: Bool {
        entries.isEmpty
    }

    public var highestTileReached: Int {
        entries.map(\.tileValue).max() ?? 0
    }

    public var pinnedEntry: TileMergeMilestoneFeedEntry? {
        guard let pinnedEntryID else { return nil }
        return entries.first(where: { $0.id == pinnedEntryID })
    }
}

public enum TileMergeMilestoneFeedError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed
    case invalidMilestone

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Tile milestone feed could not be loaded."
        case .saveFailed:
            return "Tile milestone feed could not be saved."
        case .invalidMilestone:
            return "Tile milestone value must be a power of two greater than or equal to 4 and move count non-negative."
        }
    }
}

public protocol TileMergeMilestoneFeedStore: AnyObject {
    func load() throws -> TileMergeMilestoneFeedSnapshot?
    func save(_ snapshot: TileMergeMilestoneFeedSnapshot) throws
    func clear()
}

public final class InMemoryTileMergeMilestoneFeedStore: TileMergeMilestoneFeedStore {
    private var snapshot: TileMergeMilestoneFeedSnapshot?

    public init(initialSnapshot: TileMergeMilestoneFeedSnapshot? = nil) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> TileMergeMilestoneFeedSnapshot? {
        snapshot
    }

    public func save(_ snapshot: TileMergeMilestoneFeedSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = nil
    }
}

public final class UserDefaultsTileMergeMilestoneFeedStore: TileMergeMilestoneFeedStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.tile_merge_milestone_feed.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> TileMergeMilestoneFeedSnapshot? {
        guard let data = userDefaults.data(forKey: key) else {
            return nil
        }
        do {
            return try decoder.decode(TileMergeMilestoneFeedSnapshot.self, from: data)
        } catch {
            throw TileMergeMilestoneFeedError.corruptedData
        }
    }

    public func save(_ snapshot: TileMergeMilestoneFeedSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw TileMergeMilestoneFeedError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class TileMergeMilestoneFeedController {
    private let store: TileMergeMilestoneFeedStore
    public private(set) var snapshot: TileMergeMilestoneFeedSnapshot
    public private(set) var lastError: TileMergeMilestoneFeedError?

    public init(
        store: TileMergeMilestoneFeedStore = InMemoryTileMergeMilestoneFeedStore(),
        maxEntries: Int = 8
    ) {
        self.store = store
        do {
            if let loaded = try store.load() {
                self.snapshot = TileMergeMilestoneFeedSnapshot(
                    entries: loaded.entries,
                    maxEntries: maxEntries,
                    pinnedEntryID: loaded.pinnedEntryID
                )
            } else {
                self.snapshot = TileMergeMilestoneFeedSnapshot(maxEntries: maxEntries)
            }
            self.lastError = nil
        } catch let error as TileMergeMilestoneFeedError {
            self.snapshot = TileMergeMilestoneFeedSnapshot(maxEntries: maxEntries)
            self.lastError = error
        } catch {
            self.snapshot = TileMergeMilestoneFeedSnapshot(maxEntries: maxEntries)
            self.lastError = .corruptedData
        }
    }

    public static func isValidMilestoneTile(_ value: Int) -> Bool {
        value >= 4 && (value & (value - 1)) == 0
    }

    @discardableResult
    public func recordMilestone(tileValue: Int, moveCount: Int, at date: Date = Date()) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard Self.isValidMilestoneTile(tileValue), moveCount >= 0 else {
            lastError = .invalidMilestone
            return false
        }
        let entry = TileMergeMilestoneFeedEntry(tileValue: tileValue, moveCount: moveCount, recordedAt: date)
        if snapshot.entries.contains(where: { $0.id == entry.id }) {
            return false
        }
        var updated = snapshot.entries
        updated.insert(entry, at: 0)
        return persist(TileMergeMilestoneFeedSnapshot(
            entries: updated,
            maxEntries: snapshot.maxEntries,
            pinnedEntryID: snapshot.pinnedEntryID
        ))
    }

    @discardableResult
    public func pinEntry(id: String) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.entries.contains(where: { $0.id == id }), snapshot.pinnedEntryID != id else {
            return false
        }
        return persist(TileMergeMilestoneFeedSnapshot(
            entries: snapshot.entries,
            maxEntries: snapshot.maxEntries,
            pinnedEntryID: id
        ))
    }

    @discardableResult
    public func unpin() -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.pinnedEntryID != nil else {
            return false
        }
        return persist(TileMergeMilestoneFeedSnapshot(
            entries: snapshot.entries,
            maxEntries: snapshot.maxEntries,
            pinnedEntryID: nil
        ))
    }

    public func reset() {
        store.clear()
        snapshot = TileMergeMilestoneFeedSnapshot(maxEntries: snapshot.maxEntries)
        lastError = nil
    }

    private func persist(_ updated: TileMergeMilestoneFeedSnapshot) -> Bool {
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
        } catch let error as TileMergeMilestoneFeedError {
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

public enum TileMergeMilestoneFeedVisualState: String, Equatable, Sendable {
    case empty
    case populated
    case pinned
}

@available(macOS 11.0, iOS 14.0, *)
public struct TileMergeMilestoneFeedCardView: View {
    public let snapshot: TileMergeMilestoneFeedSnapshot
    public let onPin: ((String) -> Void)?
    public let onUnpin: (() -> Void)?

    public init(
        snapshot: TileMergeMilestoneFeedSnapshot,
        onPin: ((String) -> Void)? = nil,
        onUnpin: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onPin = onPin
        self.onUnpin = onUnpin
    }

    public var visualState: TileMergeMilestoneFeedVisualState {
        if snapshot.pinnedEntry != nil {
            return .pinned
        }
        return snapshot.isEmpty ? .empty : .populated
    }

    public var accessibilitySummary: String {
        switch visualState {
        case .empty:
            return "No tile milestones recorded yet"
        case .populated:
            return "\(snapshot.entries.count) milestones recorded, highest tile \(snapshot.highestTileReached)"
        case .pinned:
            return "Pinned milestone \(snapshot.pinnedEntry?.tileValue ?? 0), total \(snapshot.entries.count)"
        }
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Tile Milestone Feed")
                .font(.headline)
            if let pinned = snapshot.pinnedEntry {
                HStack {
                    Text("Pinned: \(pinned.label)")
                        .font(.subheadline)
                    if let onUnpin {
                        Button("Unpin", action: onUnpin)
                            .accessibilityLabel("Unpin milestone \(pinned.tileValue)")
                    }
                }
            }
            if snapshot.isEmpty {
                Text("Merge tiles to record milestones.")
                    .font(.caption)
                    .foregroundColor(.secondary)
            } else {
                ForEach(snapshot.entries.prefix(3)) { entry in
                    HStack {
                        Text(entry.label)
                            .font(.caption)
                        Spacer()
                        if let onPin, snapshot.pinnedEntryID != entry.id {
                            Button("Pin") {
                                onPin(entry.id)
                            }
                            .accessibilityLabel("Pin milestone \(entry.tileValue)")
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
public struct TileMergeMilestoneFeedErrorBannerView: View {
    public let error: TileMergeMilestoneFeedError
    public let onReset: () -> Void

    public init(error: TileMergeMilestoneFeedError, onReset: @escaping () -> Void) {
        self.error = error
        self.onReset = onReset
    }

    public var body: some View {
        HStack {
            Text(error.userFacingMessage)
                .font(.footnote)
            Spacer()
            Button("Reset", action: onReset)
                .accessibilityLabel("Reset tile milestone feed")
        }
        .padding(10)
    }
}
#endif
