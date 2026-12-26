import Foundation

public struct WeeklyLeaderboardEntry: Equatable, Codable, Identifiable, Sendable {
    public let id: UUID
    public let score: Int
    public let highestTile: Int
    public let boardSize: BoardSizeOption
    public let achievedAt: Date
    public let weekIdentifier: String

    public init(
        id: UUID = UUID(),
        score: Int,
        highestTile: Int,
        boardSize: BoardSizeOption,
        achievedAt: Date = Date(),
        weekIdentifier: String? = nil
    ) {
        self.id = id
        self.score = max(0, score)
        self.highestTile = max(0, highestTile)
        self.boardSize = boardSize
        self.achievedAt = achievedAt
        self.weekIdentifier = weekIdentifier ?? WeeklyLeaderboardSnapshot.utcWeekIdentifier(for: achievedAt)
    }
}

public struct WeeklyLeaderboardSnapshot: Equatable, Codable, Sendable {
    public static let currentSchemaVersion = 1
    public static let defaultMaxEntries = 10

    public let schemaVersion: Int
    public let weekIdentifier: String
    public let maxEntries: Int
    public private(set) var entries: [WeeklyLeaderboardEntry]

    public init(
        schemaVersion: Int = WeeklyLeaderboardSnapshot.currentSchemaVersion,
        weekIdentifier: String? = nil,
        maxEntries: Int = WeeklyLeaderboardSnapshot.defaultMaxEntries,
        entries: [WeeklyLeaderboardEntry] = [],
        referenceDate: Date = Date()
    ) {
        self.schemaVersion = schemaVersion
        self.weekIdentifier = weekIdentifier ?? Self.utcWeekIdentifier(for: referenceDate)
        self.maxEntries = max(1, maxEntries)
        self.entries = Self.sortedAndTrimmed(entries, maxEntries: self.maxEntries)
    }

    public static func utcWeekIdentifier(for date: Date) -> String {
        var calendar = Calendar(identifier: .iso8601)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let components = calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: date)
        let year = components.yearForWeekOfYear ?? 1970
        let week = components.weekOfYear ?? 1
        return String(format: "%04d-W%02d", year, week)
    }

    private static func sortedAndTrimmed(_ list: [WeeklyLeaderboardEntry], maxEntries: Int) -> [WeeklyLeaderboardEntry] {
        let sorted = list.sorted { lhs, rhs in
            if lhs.score != rhs.score {
                return lhs.score > rhs.score
            }
            if lhs.highestTile != rhs.highestTile {
                return lhs.highestTile > rhs.highestTile
            }
            return lhs.achievedAt < rhs.achievedAt
        }
        return Array(sorted.prefix(max(1, maxEntries)))
    }

    public var personalBestScore: Int {
        entries.first?.score ?? 0
    }

    public var isEmpty: Bool {
        entries.isEmpty
    }

    public func rank(of entryID: UUID) -> Int? {
        guard let index = entries.firstIndex(where: { $0.id == entryID }) else {
            return nil
        }
        return index + 1
    }

    @discardableResult
    public mutating func rolloverIfNeeded(to date: Date) -> Bool {
        let currentWeek = Self.utcWeekIdentifier(for: date)
        guard currentWeek > weekIdentifier else {
            return false
        }
        self = WeeklyLeaderboardSnapshot(
            schemaVersion: schemaVersion,
            weekIdentifier: currentWeek,
            maxEntries: maxEntries,
            entries: [],
            referenceDate: date
        )
        return true
    }

    @discardableResult
    public mutating func recordEntry(
        score: Int,
        highestTile: Int,
        boardSize: BoardSizeOption,
        at date: Date = Date()
    ) -> Int? {
        rolloverIfNeeded(to: date)
        let entry = WeeklyLeaderboardEntry(
            score: score,
            highestTile: highestTile,
            boardSize: boardSize,
            achievedAt: date,
            weekIdentifier: weekIdentifier
        )
        entries = Self.sortedAndTrimmed(entries + [entry], maxEntries: maxEntries)
        return rank(of: entry.id)
    }

    public mutating func clearEntries() {
        entries = []
    }
}

public enum WeeklyLeaderboardStoreError: Error, Equatable, Sendable {
    case unsupportedSchemaVersion(Int)
    case corruptedData

    public var userFacingMessage: String {
        switch self {
        case .unsupportedSchemaVersion(let version):
            return "Saved weekly leaderboard uses an unsupported format (v\(version))."
        case .corruptedData:
            return "Saved weekly leaderboard could not be read."
        }
    }
}

public protocol WeeklyLeaderboardStore {
    func load() throws -> WeeklyLeaderboardSnapshot?
    func save(_ snapshot: WeeklyLeaderboardSnapshot) throws
    func clear()
}

public final class InMemoryWeeklyLeaderboardStore: WeeklyLeaderboardStore {
    private var stored: WeeklyLeaderboardSnapshot?

    public init(initialSnapshot: WeeklyLeaderboardSnapshot? = nil) {
        self.stored = initialSnapshot
    }

    public func load() throws -> WeeklyLeaderboardSnapshot? {
        stored
    }

    public func save(_ snapshot: WeeklyLeaderboardSnapshot) throws {
        stored = snapshot
    }

    public func clear() {
        stored = nil
    }
}

public final class UserDefaultsWeeklyLeaderboardStore: WeeklyLeaderboardStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.weekly_leaderboard.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
        self.encoder.dateEncodingStrategy = .iso8601
        self.decoder.dateDecodingStrategy = .iso8601
    }

    public func load() throws -> WeeklyLeaderboardSnapshot? {
        guard let data = userDefaults.data(forKey: key) else {
            return nil
        }
        let decoded: WeeklyLeaderboardSnapshot
        do {
            decoded = try decoder.decode(WeeklyLeaderboardSnapshot.self, from: data)
        } catch {
            throw WeeklyLeaderboardStoreError.corruptedData
        }
        guard decoded.schemaVersion == WeeklyLeaderboardSnapshot.currentSchemaVersion else {
            throw WeeklyLeaderboardStoreError.unsupportedSchemaVersion(decoded.schemaVersion)
        }
        return decoded
    }

    public func save(_ snapshot: WeeklyLeaderboardSnapshot) throws {
        let data = try encoder.encode(snapshot)
        userDefaults.set(data, forKey: key)
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class WeeklyLeaderboardController {
    private let store: WeeklyLeaderboardStore
    public private(set) var snapshot: WeeklyLeaderboardSnapshot
    public private(set) var lastStoreError: WeeklyLeaderboardStoreError?

    public init(
        store: WeeklyLeaderboardStore = UserDefaultsWeeklyLeaderboardStore(),
        referenceDate: Date = Date()
    ) {
        self.store = store
        do {
            if var loaded = try store.load() {
                _ = loaded.rolloverIfNeeded(to: referenceDate)
                self.snapshot = loaded
            } else {
                self.snapshot = WeeklyLeaderboardSnapshot(referenceDate: referenceDate)
            }
            self.lastStoreError = nil
        } catch let error as WeeklyLeaderboardStoreError {
            self.snapshot = WeeklyLeaderboardSnapshot(referenceDate: referenceDate)
            self.lastStoreError = error
        } catch {
            self.snapshot = WeeklyLeaderboardSnapshot(referenceDate: referenceDate)
            self.lastStoreError = .corruptedData
        }
    }

    @discardableResult
    public func recordGame(
        score: Int,
        highestTile: Int,
        boardSize: BoardSizeOption,
        at date: Date = Date()
    ) -> Int? {
        guard lastStoreError != .corruptedData else {
            return nil
        }
        var next = snapshot
        let rank = next.recordEntry(
            score: score,
            highestTile: highestTile,
            boardSize: boardSize,
            at: date
        )
        return persist(next) ? rank : nil
    }

    public func clearWeek() {
        guard lastStoreError != .corruptedData else {
            return
        }
        var next = snapshot
        next.clearEntries()
        persist(next)
    }

    public func resetAll(referenceDate: Date = Date()) {
        store.clear()
        snapshot = WeeklyLeaderboardSnapshot(referenceDate: referenceDate)
        lastStoreError = nil
    }

    @discardableResult
    private func persist(_ candidate: WeeklyLeaderboardSnapshot) -> Bool {
        guard lastStoreError != .corruptedData else {
            return false
        }
        do {
            try store.save(candidate)
            snapshot = candidate
            lastStoreError = nil
            return true
        } catch let error as WeeklyLeaderboardStoreError {
            lastStoreError = error
            return false
        } catch {
            lastStoreError = .corruptedData
            return false
        }
    }
}

#if canImport(SwiftUI)
import SwiftUI

@available(macOS 11.0, iOS 14.0, *)
public struct WeeklyLeaderboardCardView: View {
    public enum VisualState: Equatable {
        case empty
        case populated
        case full
    }

    public let snapshot: WeeklyLeaderboardSnapshot

    public init(snapshot: WeeklyLeaderboardSnapshot) {
        self.snapshot = snapshot
    }

    public func medalSymbol(for rank: Int) -> String {
        switch rank {
        case 1:
            return "medal.fill"
        case 2:
            return "medal"
        case 3:
            return "rosette"
        default:
            return "number.circle"
        }
    }

    public func medalColor(for rank: Int) -> Color {
        switch rank {
        case 1:
            return .yellow
        case 2:
            return .gray
        case 3:
            return .orange
        default:
            return .secondary
        }
    }

    public var visualState: VisualState {
        if snapshot.isEmpty {
            return .empty
        }
        if snapshot.entries.count >= snapshot.maxEntries {
            return .full
        }
        return .populated
    }

    public var accessibilitySummary: String {
        if snapshot.isEmpty {
            return "Weekly leaderboard, \(snapshot.weekIdentifier), no scores recorded yet"
        }
        let capacitySuffix = visualState == .full ? ", leaderboard full" : ""
        let entryNoun = snapshot.entries.count == 1 ? "entry" : "entries"
        return "Weekly leaderboard, \(snapshot.weekIdentifier), \(snapshot.entries.count) \(entryNoun), best score \(snapshot.personalBestScore)\(capacitySuffix)"
    }

    public var accessibilityHint: String {
        switch visualState {
        case .empty:
            return "Finish a game to record your first score on this week's leaderboard"
        case .populated:
            return "Beat your weekly scores to climb the ranking"
        case .full:
            return "Only your top \(snapshot.maxEntries) weekly scores are kept"
        }
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "trophy.fill")
                    .font(.caption.weight(.semibold))
                    .foregroundColor(.orange)
                    .padding(5)
                    .background(Color.orange.opacity(0.14))
                    .clipShape(Circle())
                    .accessibilityHidden(true)
                Text("Weekly Top Scores")
                    .font(.headline)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                Spacer(minLength: 4)
                Text(snapshot.weekIdentifier)
                    .font(.caption2.weight(.semibold))
                    .foregroundColor(.secondary)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Color.secondary.opacity(0.14))
                    .clipShape(Capsule())
            }
            if snapshot.isEmpty {
                Text("Play a game to claim the top spot this week.")
                    .font(.caption)
                    .foregroundColor(.secondary)
            } else {
                ForEach(Array(snapshot.entries.enumerated()), id: \.element.id) { index, entry in
                    let rank = index + 1
                    HStack(spacing: 8) {
                        Image(systemName: medalSymbol(for: rank))
                            .foregroundColor(medalColor(for: rank))
                            .accessibilityHidden(true)
                        Text("#\(rank)")
                            .font(.caption.weight(.bold))
                            .foregroundColor(.secondary)
                            .frame(width: 24, alignment: .leading)
                        Text("\(entry.score)")
                            .font(.subheadline.weight(.semibold))
                            .lineLimit(1)
                        Spacer(minLength: 4)
                        Text("\(entry.highestTile) · \(entry.boardSize.label)")
                            .font(.caption2.weight(.semibold))
                            .foregroundColor(.secondary)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.secondary.opacity(0.12))
                            .clipShape(Capsule())
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel(Text("Rank \(rank), score \(entry.score), highest tile \(entry.highestTile), \(entry.boardSize.label)"))
                }
            }
        }
        .padding()
        .background(Color.secondary.opacity(0.08))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .strokeBorder(
                    visualState == .full ? Color.orange.opacity(0.45) : Color.secondary.opacity(0.2),
                    lineWidth: 1
                )
        )
        .cornerRadius(12)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text(accessibilitySummary))
        .accessibilityHint(Text(accessibilityHint))
    }
}

@available(macOS 11.0, iOS 14.0, *)
public struct WeeklyLeaderboardErrorBannerView: View {
    public let error: WeeklyLeaderboardStoreError
    public let onReset: (() -> Void)?

    public init(error: WeeklyLeaderboardStoreError, onReset: (() -> Void)? = nil) {
        self.error = error
        self.onReset = onReset
    }

    public var accessibilitySummary: String {
        "Weekly leaderboard error: \(error.userFacingMessage)"
    }

    public var accessibilityHint: String {
        "Reset to restore weekly leaderboard"
    }

    public var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.subheadline.weight(.bold))
                .foregroundColor(.orange)
                .padding(6)
                .background(Color.orange.opacity(0.16))
                .clipShape(Circle())
                .accessibilityHidden(true)
            Text(error.userFacingMessage)
                .font(.caption)
                .foregroundColor(.secondary)
                .lineLimit(2)
            Spacer(minLength: 4)
            if let onReset {
                Button("Reset", action: onReset)
                    .font(.caption.weight(.semibold))
                    .buttonStyle(PlainButtonStyle())
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Color.orange.opacity(0.18))
                    .foregroundColor(.orange)
                    .clipShape(Capsule())
                    .accessibilityLabel("Reset weekly leaderboard")
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Color.orange.opacity(0.10))
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .strokeBorder(Color.orange.opacity(0.45), lineWidth: 1)
        )
        .cornerRadius(10)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text(accessibilitySummary))
        .accessibilityHint(Text(accessibilityHint))
    }
}
#endif
