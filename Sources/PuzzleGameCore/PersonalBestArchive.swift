import Foundation

public struct PersonalBestEntry: Codable, Equatable, Sendable {
    public let boardSize: Int
    public let bestScore: Int
    public let highestTile: Int
    public let achievedAt: Date

    public init(
        boardSize: Int,
        bestScore: Int,
        highestTile: Int,
        achievedAt: Date = Date()
    ) {
        self.boardSize = max(2, boardSize)
        self.bestScore = max(0, bestScore)
        self.highestTile = max(0, highestTile)
        self.achievedAt = achievedAt
    }
}

public struct PersonalBestArchiveSnapshot: Codable, Equatable, Sendable {
    public let entriesBySize: [Int: PersonalBestEntry]

    public init(entriesBySize: [Int: PersonalBestEntry] = [:]) {
        self.entriesBySize = entriesBySize
    }

    public var sortedEntries: [PersonalBestEntry] {
        entriesBySize.keys.sorted().compactMap { entriesBySize[$0] }
    }

    public var overallBestScore: Int {
        entriesBySize.values.map(\.bestScore).max() ?? 0
    }
}

public enum PersonalBestArchiveError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed
    case invalidBoardSize

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Personal best archive could not be loaded."
        case .saveFailed:
            return "Personal best archive could not be saved."
        case .invalidBoardSize:
            return "Board size must be at least 2."
        }
    }
}

public protocol PersonalBestArchiveStore {
    func load() throws -> PersonalBestArchiveSnapshot
    func save(_ snapshot: PersonalBestArchiveSnapshot) throws
    func clear()
}

public final class InMemoryPersonalBestArchiveStore: PersonalBestArchiveStore {
    private var snapshot: PersonalBestArchiveSnapshot

    public init(initialSnapshot: PersonalBestArchiveSnapshot = PersonalBestArchiveSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> PersonalBestArchiveSnapshot {
        snapshot
    }

    public func save(_ snapshot: PersonalBestArchiveSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = PersonalBestArchiveSnapshot()
    }
}

public final class UserDefaultsPersonalBestArchiveStore: PersonalBestArchiveStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.personal_best_archive.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> PersonalBestArchiveSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return PersonalBestArchiveSnapshot()
        }
        do {
            return try decoder.decode(PersonalBestArchiveSnapshot.self, from: data)
        } catch {
            throw PersonalBestArchiveError.corruptedData
        }
    }

    public func save(_ snapshot: PersonalBestArchiveSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw PersonalBestArchiveError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class PersonalBestArchiveController {
    private let store: PersonalBestArchiveStore
    public private(set) var snapshot: PersonalBestArchiveSnapshot
    public private(set) var lastError: PersonalBestArchiveError?

    public init(store: PersonalBestArchiveStore = InMemoryPersonalBestArchiveStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as PersonalBestArchiveError {
            self.snapshot = PersonalBestArchiveSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = PersonalBestArchiveSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func recordRun(
        boardSize: Int,
        score: Int,
        highestTile: Int,
        achievedAt: Date = Date()
    ) -> Bool {
        guard boardSize >= 2 else {
            lastError = .invalidBoardSize
            return false
        }
        guard lastError != .corruptedData else {
            return false
        }
        let existing = snapshot.entriesBySize[boardSize]
        let clampedScore = max(0, score)
        let clampedTile = max(0, highestTile)
        if let existing, clampedScore <= existing.bestScore, clampedTile <= existing.highestTile {
            lastError = nil
            return false
        }
        let merged = PersonalBestEntry(
            boardSize: boardSize,
            bestScore: max(existing?.bestScore ?? 0, clampedScore),
            highestTile: max(existing?.highestTile ?? 0, clampedTile),
            achievedAt: achievedAt
        )
        var map = snapshot.entriesBySize
        map[boardSize] = merged
        let updated = PersonalBestArchiveSnapshot(entriesBySize: map)
        do {
            try store.save(updated)
            snapshot = updated
            lastError = nil
            return true
        } catch let error as PersonalBestArchiveError {
            lastError = error
            return false
        } catch {
            lastError = .saveFailed
            return false
        }
    }

    public func bestEntry(for boardSize: Int) -> PersonalBestEntry? {
        snapshot.entriesBySize[boardSize]
    }

    public func reset() {
        store.clear()
        snapshot = PersonalBestArchiveSnapshot()
        lastError = nil
    }
}

#if canImport(SwiftUI)
import SwiftUI

public enum PersonalBestArchiveVisualState: String, Equatable, Sendable {
    case empty
    case recorded
}

@available(macOS 11.0, iOS 14.0, *)
public struct PersonalBestArchiveCardView: View {
    public let snapshot: PersonalBestArchiveSnapshot

    public init(snapshot: PersonalBestArchiveSnapshot) {
        self.snapshot = snapshot
    }

    public var visualState: PersonalBestArchiveVisualState {
        snapshot.entriesBySize.isEmpty ? .empty : .recorded
    }

    public var accessibilitySummary: String {
        switch visualState {
        case .empty:
            return "No personal best records yet"
        case .recorded:
            let count = snapshot.entriesBySize.count
            let noun = count == 1 ? "board size" : "board sizes"
            return "Personal bests saved for \(count) \(noun), top score \(snapshot.overallBestScore)"
        }
    }

    public var accessibilityHintText: String {
        visualState == .empty
            ? "Finish a run to save your personal best for each board size."
            : "Compare your highest score and tile across board sizes."
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label("Personal Bests", systemImage: visualState == .recorded ? "trophy.fill" : "trophy")
                .font(.caption.weight(.semibold))
                .foregroundColor(visualState == .recorded ? .yellow : .secondary)
            if snapshot.entriesBySize.isEmpty {
                Text("Play a run to set your first record.")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            } else {
                ForEach(snapshot.sortedEntries, id: \.boardSize) { entry in
                    HStack {
                        Text("\(entry.boardSize)x\(entry.boardSize)")
                            .font(.caption.weight(.medium))
                        Spacer()
                        Text("\(entry.bestScore) pts · tile \(entry.highestTile)")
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
        .accessibilityHint(Text(accessibilityHintText))
    }
}

@available(macOS 11.0, iOS 14.0, *)
public struct PersonalBestArchiveErrorBannerView: View {
    public let error: PersonalBestArchiveError
    public let onReset: (() -> Void)?

    public init(error: PersonalBestArchiveError, onReset: (() -> Void)? = nil) {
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
        .accessibilityHint(Text("Activate Reset to clear corrupted personal best records."))
    }
}
#endif
