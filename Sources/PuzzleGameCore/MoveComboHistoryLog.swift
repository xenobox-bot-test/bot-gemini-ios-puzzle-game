import Foundation

public struct MoveComboHistoryEntry: Codable, Equatable, Sendable, Identifiable {
    public let id: String
    public let comboLength: Int
    public let bonusPoints: Int
    public let highestTile: Int
    public let recordedAt: Date

    public init(
        id: String = UUID().uuidString,
        comboLength: Int,
        bonusPoints: Int,
        highestTile: Int,
        recordedAt: Date = Date()
    ) {
        self.id = id
        self.comboLength = max(2, comboLength)
        self.bonusPoints = max(0, bonusPoints)
        self.highestTile = max(2, highestTile)
        self.recordedAt = recordedAt
    }

    public var summaryLabel: String {
        "\(comboLength)x combo · +\(bonusPoints) pts · Tile \(highestTile)"
    }
}

public struct MoveComboHistoryLogSnapshot: Codable, Equatable, Sendable {
    public let entries: [MoveComboHistoryEntry]
    public let maxEntries: Int

    public init(entries: [MoveComboHistoryEntry] = [], maxEntries: Int = 20) {
        let clampedCap = max(1, maxEntries)
        self.maxEntries = clampedCap
        self.entries = Array(entries.prefix(clampedCap))
    }

    public var isEmpty: Bool {
        entries.isEmpty
    }

    public var bestComboLength: Int {
        entries.map(\.comboLength).max() ?? 0
    }

    public var totalBonusPoints: Int {
        entries.reduce(0) { sum, entry in
            let (next, overflow) = sum.addingReportingOverflow(entry.bonusPoints)
            return overflow ? Int.max : next
        }
    }
}

public enum MoveComboHistoryLogError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed
    case invalidComboLength
    case invalidBonusPoints
    case invalidHighestTile
    case invalidID
    case duplicateID

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Move combo history could not be loaded."
        case .saveFailed:
            return "Move combo history could not be saved."
        case .invalidComboLength:
            return "Combo length must be at least 2."
        case .invalidBonusPoints:
            return "Bonus points must not be negative."
        case .invalidHighestTile:
            return "Highest tile must be at least 2."
        case .invalidID:
            return "Combo entry ID must not be empty."
        case .duplicateID:
            return "A combo entry with this ID already exists."
        }
    }
}

public protocol MoveComboHistoryLogStore: AnyObject {
    func load() throws -> MoveComboHistoryLogSnapshot?
    func save(_ snapshot: MoveComboHistoryLogSnapshot) throws
    func clear()
}

public final class InMemoryMoveComboHistoryLogStore: MoveComboHistoryLogStore {
    private var snapshot: MoveComboHistoryLogSnapshot?

    public init(initialSnapshot: MoveComboHistoryLogSnapshot? = nil) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> MoveComboHistoryLogSnapshot? {
        snapshot
    }

    public func save(_ snapshot: MoveComboHistoryLogSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = nil
    }
}

public final class UserDefaultsMoveComboHistoryLogStore: MoveComboHistoryLogStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.move_combo_history_log.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> MoveComboHistoryLogSnapshot? {
        guard let data = userDefaults.data(forKey: key) else {
            return nil
        }
        do {
            let decoded = try decoder.decode(MoveComboHistoryLogSnapshot.self, from: data)
            let trimmedIDs = decoded.entries.map { $0.id.trimmingCharacters(in: .whitespacesAndNewlines) }
            guard decoded.maxEntries >= 1,
                  decoded.entries.count <= decoded.maxEntries,
                  trimmedIDs.allSatisfy({ !$0.isEmpty }),
                  Set(trimmedIDs).count == decoded.entries.count,
                  decoded.entries.allSatisfy({
                      $0.comboLength >= 2 && $0.bonusPoints >= 0 && $0.highestTile >= 2
                  }) else {
                throw MoveComboHistoryLogError.corruptedData
            }
            return decoded
        } catch let error as MoveComboHistoryLogError {
            throw error
        } catch {
            throw MoveComboHistoryLogError.corruptedData
        }
    }

    public func save(_ snapshot: MoveComboHistoryLogSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw MoveComboHistoryLogError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class MoveComboHistoryLogController {
    private let store: MoveComboHistoryLogStore
    public private(set) var snapshot: MoveComboHistoryLogSnapshot
    public private(set) var lastError: MoveComboHistoryLogError?

    public init(
        store: MoveComboHistoryLogStore = InMemoryMoveComboHistoryLogStore(),
        maxEntries: Int = 20
    ) {
        self.store = store
        do {
            if let loaded = try store.load() {
                self.snapshot = MoveComboHistoryLogSnapshot(entries: loaded.entries, maxEntries: maxEntries)
            } else {
                self.snapshot = MoveComboHistoryLogSnapshot(maxEntries: maxEntries)
            }
            self.lastError = nil
        } catch let error as MoveComboHistoryLogError {
            self.snapshot = MoveComboHistoryLogSnapshot(maxEntries: maxEntries)
            self.lastError = error
        } catch {
            self.snapshot = MoveComboHistoryLogSnapshot(maxEntries: maxEntries)
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func recordCombo(
        id: String = UUID().uuidString,
        comboLength: Int,
        bonusPoints: Int,
        highestTile: Int,
        recordedAt: Date = Date()
    ) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard comboLength >= 2 else {
            lastError = .invalidComboLength
            return false
        }
        guard bonusPoints >= 0 else {
            lastError = .invalidBonusPoints
            return false
        }
        guard highestTile >= 2 else {
            lastError = .invalidHighestTile
            return false
        }
        let trimmedID = id.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedID.isEmpty else {
            lastError = .invalidID
            return false
        }
        guard !snapshot.entries.contains(where: { $0.id.trimmingCharacters(in: .whitespacesAndNewlines) == trimmedID }) else {
            lastError = .duplicateID
            return false
        }
        let entry = MoveComboHistoryEntry(
            id: trimmedID,
            comboLength: comboLength,
            bonusPoints: bonusPoints,
            highestTile: highestTile,
            recordedAt: recordedAt
        )
        return persist(MoveComboHistoryLogSnapshot(
            entries: [entry] + snapshot.entries,
            maxEntries: snapshot.maxEntries
        ))
    }

    @discardableResult
    public func removeEntry(id: String) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        let filtered = snapshot.entries.filter { $0.id != id }
        guard filtered.count != snapshot.entries.count else {
            return false
        }
        return persist(MoveComboHistoryLogSnapshot(entries: filtered, maxEntries: snapshot.maxEntries))
    }

    public func reset() {
        store.clear()
        snapshot = MoveComboHistoryLogSnapshot(maxEntries: snapshot.maxEntries)
        lastError = nil
    }

    private func persist(_ updated: MoveComboHistoryLogSnapshot) -> Bool {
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
        } catch let error as MoveComboHistoryLogError {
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

public enum MoveComboHistoryLogVisualState: String, Equatable, Sendable {
    case empty
    case populated
}

@available(macOS 11.0, iOS 14.0, *)
public struct MoveComboHistoryLogCardView: View {
    public let snapshot: MoveComboHistoryLogSnapshot
    public let onRemove: ((String) -> Void)?

    public init(snapshot: MoveComboHistoryLogSnapshot, onRemove: ((String) -> Void)? = nil) {
        self.snapshot = snapshot
        self.onRemove = onRemove
    }

    public var visualState: MoveComboHistoryLogVisualState {
        snapshot.isEmpty ? .empty : .populated
    }

    public var accessibilitySummary: String {
        snapshot.isEmpty
            ? "No move combos recorded"
            : "Best \(snapshot.bestComboLength)x combo, \(snapshot.totalBonusPoints) total bonus points"
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Move Combo History")
                .font(.headline)
            if snapshot.isEmpty {
                Text("Chain consecutive merges to log combo history.")
                    .font(.caption)
                    .foregroundColor(.secondary)
            } else {
                Text("Best: \(snapshot.bestComboLength)x · Total Bonus: +\(snapshot.totalBonusPoints)")
                    .font(.caption)
                    .foregroundColor(.secondary)
                ForEach(snapshot.entries.prefix(5)) { entry in
                    HStack {
                        Text(entry.summaryLabel)
                            .font(.caption)
                        Spacer()
                        if let onRemove {
                            Button("Remove") {
                                onRemove(entry.id)
                            }
                            .accessibilityLabel("Remove combo \(entry.comboLength)x")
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
public struct MoveComboHistoryLogErrorBannerView: View {
    public let error: MoveComboHistoryLogError
    public let onReset: () -> Void

    public init(error: MoveComboHistoryLogError, onReset: @escaping () -> Void) {
        self.error = error
        self.onReset = onReset
    }

    public var body: some View {
        HStack {
            Text(error.userFacingMessage)
                .font(.footnote)
            Spacer()
            Button("Reset", action: onReset)
                .accessibilityLabel("Reset move combo history")
        }
        .padding(10)
    }
}
#endif
