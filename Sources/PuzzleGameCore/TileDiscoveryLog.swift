import Foundation

public struct TileDiscoveryEntry: Codable, Equatable, Sendable {
    public let tileValue: Int
    public let firstDiscoveredAt: Date
    public let discoveryCount: Int

    public init(tileValue: Int, firstDiscoveredAt: Date, discoveryCount: Int = 1) {
        self.tileValue = tileValue
        self.firstDiscoveredAt = firstDiscoveredAt
        self.discoveryCount = max(1, discoveryCount)
    }
}

public struct TileDiscoveryLogSnapshot: Codable, Equatable, Sendable {
    public let entries: [TileDiscoveryEntry]

    public static func isValidTileValue(_ value: Int) -> Bool {
        value >= 2 && (value & (value - 1)) == 0
    }

    public init(entries: [TileDiscoveryEntry] = []) {
        var merged: [Int: TileDiscoveryEntry] = [:]
        for entry in entries where Self.isValidTileValue(entry.tileValue) {
            if let existing = merged[entry.tileValue] {
                let earliest = min(existing.firstDiscoveredAt, entry.firstDiscoveredAt)
                merged[entry.tileValue] = TileDiscoveryEntry(
                    tileValue: entry.tileValue,
                    firstDiscoveredAt: earliest,
                    discoveryCount: existing.discoveryCount + max(1, entry.discoveryCount)
                )
            } else {
                merged[entry.tileValue] = entry
            }
        }
        self.entries = merged.values.sorted { $0.tileValue < $1.tileValue }
    }

    public var highestDiscoveredTile: Int {
        entries.last?.tileValue ?? 0
    }

    public var totalUniqueTiles: Int {
        entries.count
    }

    public var latestDiscovery: TileDiscoveryEntry? {
        entries.max { lhs, rhs in
            if lhs.firstDiscoveredAt == rhs.firstDiscoveredAt {
                return lhs.tileValue < rhs.tileValue
            }
            return lhs.firstDiscoveredAt < rhs.firstDiscoveredAt
        }
    }

    public func hasDiscovered(_ tileValue: Int) -> Bool {
        entries.contains { $0.tileValue == tileValue }
    }

    public func entry(for tileValue: Int) -> TileDiscoveryEntry? {
        entries.first { $0.tileValue == tileValue }
    }
}

public enum TileDiscoveryLogError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed
    case invalidTileValue

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Tile discovery log could not be loaded."
        case .saveFailed:
            return "Tile discovery log could not be saved."
        case .invalidTileValue:
            return "Discovered tile value must be a power of 2 (at least 2)."
        }
    }
}

public protocol TileDiscoveryLogStore {
    func load() throws -> TileDiscoveryLogSnapshot
    func save(_ snapshot: TileDiscoveryLogSnapshot) throws
    func clear()
}

public final class InMemoryTileDiscoveryLogStore: TileDiscoveryLogStore {
    private var snapshot: TileDiscoveryLogSnapshot

    public init(initialSnapshot: TileDiscoveryLogSnapshot = TileDiscoveryLogSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> TileDiscoveryLogSnapshot {
        snapshot
    }

    public func save(_ snapshot: TileDiscoveryLogSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = TileDiscoveryLogSnapshot()
    }
}

public final class UserDefaultsTileDiscoveryLogStore: TileDiscoveryLogStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.tile_discovery_log.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> TileDiscoveryLogSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return TileDiscoveryLogSnapshot()
        }
        do {
            return try decoder.decode(TileDiscoveryLogSnapshot.self, from: data)
        } catch {
            throw TileDiscoveryLogError.corruptedData
        }
    }

    public func save(_ snapshot: TileDiscoveryLogSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw TileDiscoveryLogError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class TileDiscoveryLogController {
    private let store: TileDiscoveryLogStore
    public private(set) var snapshot: TileDiscoveryLogSnapshot
    public private(set) var lastError: TileDiscoveryLogError?

    public init(store: TileDiscoveryLogStore = InMemoryTileDiscoveryLogStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as TileDiscoveryLogError {
            self.snapshot = TileDiscoveryLogSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = TileDiscoveryLogSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func record(tileValue: Int, at date: Date = Date()) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard TileDiscoveryLogSnapshot.isValidTileValue(tileValue) else {
            lastError = .invalidTileValue
            return false
        }
        let updatedEntries: [TileDiscoveryEntry]
        if let existing = snapshot.entry(for: tileValue) {
            let replaced = TileDiscoveryEntry(
                tileValue: existing.tileValue,
                firstDiscoveredAt: min(existing.firstDiscoveredAt, date),
                discoveryCount: existing.discoveryCount + 1
            )
            updatedEntries = snapshot.entries.map { $0.tileValue == tileValue ? replaced : $0 }
        } else {
            updatedEntries = snapshot.entries + [
                TileDiscoveryEntry(tileValue: tileValue, firstDiscoveredAt: date, discoveryCount: 1)
            ]
        }
        return persist(TileDiscoveryLogSnapshot(entries: updatedEntries))
    }

    @discardableResult
    public func recordBoardValues(_ values: [Int], at date: Date = Date()) -> Int {
        guard lastError != .corruptedData else {
            return 0
        }
        let uniqueValid = Array(Set(values.filter { TileDiscoveryLogSnapshot.isValidTileValue($0) })).sorted()
        guard !uniqueValid.isEmpty else {
            lastError = nil
            return 0
        }
        var existingByTile: [Int: TileDiscoveryEntry] = Dictionary(
            uniqueKeysWithValues: snapshot.entries.map { ($0.tileValue, $0) }
        )
        var newlyDiscoveredCount = 0
        for value in uniqueValid {
            if let existing = existingByTile[value] {
                existingByTile[value] = TileDiscoveryEntry(
                    tileValue: value,
                    firstDiscoveredAt: min(existing.firstDiscoveredAt, date),
                    discoveryCount: existing.discoveryCount + 1
                )
            } else {
                existingByTile[value] = TileDiscoveryEntry(
                    tileValue: value,
                    firstDiscoveredAt: date,
                    discoveryCount: 1
                )
                newlyDiscoveredCount += 1
            }
        }
        let updated = TileDiscoveryLogSnapshot(entries: Array(existingByTile.values))
        return persist(updated) ? newlyDiscoveredCount : 0
    }

    public func reset() {
        store.clear()
        snapshot = TileDiscoveryLogSnapshot()
        lastError = nil
    }

    private func persist(_ updated: TileDiscoveryLogSnapshot) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        do {
            try store.save(updated)
            snapshot = updated
            lastError = nil
            return true
        } catch let error as TileDiscoveryLogError {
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

public enum TileDiscoveryLogVisualState: String, Equatable, Sendable {
    case empty
    case populated
}

@available(macOS 11.0, iOS 14.0, *)
public struct TileDiscoveryLogCardView: View {
    public let snapshot: TileDiscoveryLogSnapshot

    public init(snapshot: TileDiscoveryLogSnapshot) {
        self.snapshot = snapshot
    }

    public var visualState: TileDiscoveryLogVisualState {
        snapshot.entries.isEmpty ? .empty : .populated
    }

    public var accessibilitySummary: String {
        guard let latest = snapshot.latestDiscovery else {
            return "No tiles discovered yet"
        }
        return "Discovered \(snapshot.totalUniqueTiles) unique tiles, highest \(snapshot.highestDiscoveredTile), latest \(latest.tileValue)"
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Tile Discovery Log")
                    .font(.caption.weight(.semibold))
                Spacer()
                Text("\(snapshot.totalUniqueTiles) unique")
                    .font(.caption2.monospacedDigit())
                    .foregroundColor(.secondary)
            }
            if snapshot.entries.isEmpty {
                Text("Play to unlock your first tile entry.")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            } else {
                HStack(spacing: 12) {
                    Text("Highest: \(snapshot.highestDiscoveredTile)")
                        .font(.caption2.monospacedDigit().weight(.semibold))
                    if let latest = snapshot.latestDiscovery {
                        Text("Latest: \(latest.tileValue)")
                            .font(.caption2.monospacedDigit())
                            .foregroundColor(.secondary)
                    }
                }
            }
        }
        .padding(12)
        .background(Color.secondary.opacity(0.08))
        .cornerRadius(10)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text(accessibilitySummary))
    }
}

@available(macOS 11.0, iOS 14.0, *)
public struct TileDiscoveryLogErrorBannerView: View {
    public let error: TileDiscoveryLogError
    public let onReset: (() -> Void)?

    public init(error: TileDiscoveryLogError, onReset: (() -> Void)? = nil) {
        self.error = error
        self.onReset = onReset
    }

    public var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundColor(.orange)
            Text(error.userFacingMessage)
                .font(.caption)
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
        .accessibilityHint(Text("Activate Reset to clear corrupted tile discovery history."))
    }
}
#endif
