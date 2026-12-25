import Foundation

public struct DailyPlayGoalTarget: Equatable, Codable, Sendable {
    public let gamesTarget: Int
    public let scoreTarget: Int
    public let mergesTarget: Int

    public static let standard = DailyPlayGoalTarget(
        gamesTarget: 3,
        scoreTarget: 2_000,
        mergesTarget: 40
    )

    public init(gamesTarget: Int, scoreTarget: Int, mergesTarget: Int) {
        self.gamesTarget = max(1, gamesTarget)
        self.scoreTarget = max(1, scoreTarget)
        self.mergesTarget = max(1, mergesTarget)
    }
}

public struct DailyPlayGoalProgress: Equatable, Codable, Sendable {
    public let dayIdentifier: String
    public var gamesPlayed: Int
    public var scoreEarned: Int
    public var mergesMade: Int
    public var isCompleted: Bool

    public init(
        dayIdentifier: String,
        gamesPlayed: Int = 0,
        scoreEarned: Int = 0,
        mergesMade: Int = 0,
        isCompleted: Bool = false
    ) {
        self.dayIdentifier = dayIdentifier
        self.gamesPlayed = max(0, gamesPlayed)
        self.scoreEarned = max(0, scoreEarned)
        self.mergesMade = max(0, mergesMade)
        self.isCompleted = isCompleted
    }

    public func ratio(for value: Int, target: Int) -> Double {
        guard target > 0 else {
            return 1.0
        }
        return min(1.0, max(0.0, Double(max(0, value)) / Double(target)))
    }

    public func completionRatio(against target: DailyPlayGoalTarget) -> Double {
        let games = ratio(for: gamesPlayed, target: target.gamesTarget)
        let score = ratio(for: scoreEarned, target: target.scoreTarget)
        let merges = ratio(for: mergesMade, target: target.mergesTarget)
        return (games + score + merges) / 3.0
    }

    public func meetsTarget(_ target: DailyPlayGoalTarget) -> Bool {
        gamesPlayed >= target.gamesTarget
            && scoreEarned >= target.scoreTarget
            && mergesMade >= target.mergesTarget
    }
}

public struct DailyPlayGoalSnapshot: Equatable, Codable, Sendable {
    public static let currentSchemaVersion = 1

    public let schemaVersion: Int
    public private(set) var target: DailyPlayGoalTarget
    public private(set) var currentDay: DailyPlayGoalProgress
    public private(set) var currentStreak: Int
    public private(set) var bestStreak: Int
    public private(set) var totalCompletedDays: Int
    public private(set) var lastCompletedDayIdentifier: String?

    public init(
        schemaVersion: Int = DailyPlayGoalSnapshot.currentSchemaVersion,
        target: DailyPlayGoalTarget = .standard,
        currentDay: DailyPlayGoalProgress? = nil,
        currentStreak: Int = 0,
        bestStreak: Int = 0,
        totalCompletedDays: Int = 0,
        lastCompletedDayIdentifier: String? = nil,
        referenceDate: Date = Date()
    ) {
        self.schemaVersion = schemaVersion
        self.target = target
        self.currentDay = currentDay ?? DailyPlayGoalProgress(
            dayIdentifier: Self.utcDayIdentifier(for: referenceDate)
        )
        self.currentStreak = max(0, currentStreak)
        self.bestStreak = max(0, bestStreak)
        self.totalCompletedDays = max(0, totalCompletedDays)
        self.lastCompletedDayIdentifier = lastCompletedDayIdentifier
    }

    public static func utcDayIdentifier(for date: Date) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let components = calendar.dateComponents([.year, .month, .day], from: date)
        let year = components.year ?? 1970
        let month = components.month ?? 1
        let day = components.day ?? 1
        return String(format: "%04d-%02d-%02d", year, month, day)
    }

    private static func utcDate(from dayIdentifier: String) -> Date? {
        let parts = dayIdentifier.split(separator: "-")
        guard parts.count == 3,
              let year = Int(parts[0]),
              let month = Int(parts[1]),
              let day = Int(parts[2]) else {
            return nil
        }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let components = DateComponents(year: year, month: month, day: day)
        return calendar.date(from: components)
    }

    private static func daysBetween(_ earlierID: String, and laterID: String) -> Int? {
        guard let earlier = utcDate(from: earlierID),
              let later = utcDate(from: laterID) else {
            return nil
        }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        return calendar.dateComponents([.day], from: earlier, to: later).day
    }

    public var completionRatio: Double {
        currentDay.completionRatio(against: target)
    }

    public mutating func advanceDayIfNeeded(to date: Date) {
        let today = Self.utcDayIdentifier(for: date)
        guard today != currentDay.dayIdentifier else {
            return
        }
        if let gap = Self.daysBetween(currentDay.dayIdentifier, and: today), gap > 0 {
            if let lastCompleted = lastCompletedDayIdentifier,
               let completedGap = Self.daysBetween(lastCompleted, and: today),
               completedGap > 1 {
                currentStreak = 0
            }
            currentDay = DailyPlayGoalProgress(dayIdentifier: today)
        }
    }

    @discardableResult
    public mutating func recordProgress(
        gamesDelta: Int = 0,
        scoreDelta: Int = 0,
        mergesDelta: Int = 0,
        at date: Date = Date()
    ) -> Bool {
        advanceDayIfNeeded(to: date)
        let wasCompleted = currentDay.isCompleted
        currentDay.gamesPlayed += max(0, gamesDelta)
        currentDay.scoreEarned += max(0, scoreDelta)
        currentDay.mergesMade += max(0, mergesDelta)

        guard !wasCompleted && currentDay.meetsTarget(target) else {
            return false
        }

        currentDay.isCompleted = true
        totalCompletedDays += 1
        if let lastCompleted = lastCompletedDayIdentifier,
           let gap = Self.daysBetween(lastCompleted, and: currentDay.dayIdentifier),
           gap == 1 {
            currentStreak += 1
        } else if lastCompletedDayIdentifier != currentDay.dayIdentifier {
            currentStreak = 1
        }
        lastCompletedDayIdentifier = currentDay.dayIdentifier
        bestStreak = max(bestStreak, currentStreak)
        return true
    }

    public mutating func updateTarget(_ newTarget: DailyPlayGoalTarget, at date: Date = Date()) {
        advanceDayIfNeeded(to: date)
        target = newTarget
        if !currentDay.isCompleted && currentDay.meetsTarget(newTarget) {
            _ = recordProgress(at: date)
        }
    }
}

public enum DailyPlayGoalStoreError: Error, Equatable, Sendable {
    case unsupportedSchemaVersion(Int)
    case corruptedData

    public var userFacingMessage: String {
        switch self {
        case .unsupportedSchemaVersion(let version):
            return "Saved daily goals use an unsupported format (v\(version))."
        case .corruptedData:
            return "Saved daily goals could not be read."
        }
    }
}

public protocol DailyPlayGoalStore {
    func load() throws -> DailyPlayGoalSnapshot?
    func save(_ snapshot: DailyPlayGoalSnapshot) throws
    func clear()
}

public final class InMemoryDailyPlayGoalStore: DailyPlayGoalStore {
    private var storedSnapshot: DailyPlayGoalSnapshot?

    public init(initialSnapshot: DailyPlayGoalSnapshot? = nil) {
        self.storedSnapshot = initialSnapshot
    }

    public func load() throws -> DailyPlayGoalSnapshot? {
        storedSnapshot
    }

    public func save(_ snapshot: DailyPlayGoalSnapshot) throws {
        storedSnapshot = snapshot
    }

    public func clear() {
        storedSnapshot = nil
    }
}

public final class UserDefaultsDailyPlayGoalStore: DailyPlayGoalStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.daily_play_goal.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> DailyPlayGoalSnapshot? {
        guard let data = userDefaults.data(forKey: key) else {
            return nil
        }
        let decoded: DailyPlayGoalSnapshot
        do {
            decoded = try decoder.decode(DailyPlayGoalSnapshot.self, from: data)
        } catch {
            throw DailyPlayGoalStoreError.corruptedData
        }
        guard decoded.schemaVersion == DailyPlayGoalSnapshot.currentSchemaVersion else {
            throw DailyPlayGoalStoreError.unsupportedSchemaVersion(decoded.schemaVersion)
        }
        return decoded
    }

    public func save(_ snapshot: DailyPlayGoalSnapshot) throws {
        let data = try encoder.encode(snapshot)
        userDefaults.set(data, forKey: key)
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class DailyPlayGoalController {
    private let store: DailyPlayGoalStore
    public private(set) var snapshot: DailyPlayGoalSnapshot
    public private(set) var lastStoreError: DailyPlayGoalStoreError?

    public init(
        store: DailyPlayGoalStore = UserDefaultsDailyPlayGoalStore(),
        referenceDate: Date = Date()
    ) {
        self.store = store
        do {
            if var loaded = try store.load() {
                loaded.advanceDayIfNeeded(to: referenceDate)
                self.snapshot = loaded
            } else {
                self.snapshot = DailyPlayGoalSnapshot(referenceDate: referenceDate)
            }
            self.lastStoreError = nil
        } catch let storeError as DailyPlayGoalStoreError {
            self.snapshot = DailyPlayGoalSnapshot(referenceDate: referenceDate)
            self.lastStoreError = storeError
        } catch {
            self.snapshot = DailyPlayGoalSnapshot(referenceDate: referenceDate)
            self.lastStoreError = .corruptedData
        }
    }

    @discardableResult
    public func recordProgress(
        gamesDelta: Int = 0,
        scoreDelta: Int = 0,
        mergesDelta: Int = 0,
        at date: Date = Date()
    ) -> Bool {
        let before = snapshot
        let justCompleted = snapshot.recordProgress(
            gamesDelta: gamesDelta,
            scoreDelta: scoreDelta,
            mergesDelta: mergesDelta,
            at: date
        )
        if snapshot != before {
            persistSnapshot()
        }
        return justCompleted
    }

    public func updateTarget(_ target: DailyPlayGoalTarget, at date: Date = Date()) {
        snapshot.updateTarget(target, at: date)
        persistSnapshot()
    }

    public func reset(referenceDate: Date = Date()) {
        store.clear()
        snapshot = DailyPlayGoalSnapshot(referenceDate: referenceDate)
        lastStoreError = nil
    }

    private func persistSnapshot() {
        do {
            try store.save(snapshot)
            lastStoreError = nil
        } catch let storeError as DailyPlayGoalStoreError {
            lastStoreError = storeError
        } catch {
            lastStoreError = .corruptedData
        }
    }
}

#if canImport(SwiftUI)
import SwiftUI

@available(macOS 11.0, iOS 14.0, *)
public struct DailyPlayGoalCardView: View {
    public enum VisualState: Equatable {
        case idle
        case inProgress
        case completed
    }

    public let snapshot: DailyPlayGoalSnapshot

    public init(snapshot: DailyPlayGoalSnapshot) {
        self.snapshot = snapshot
    }

    public var clampedCompletionRatio: Double {
        min(1.0, max(0.0, snapshot.completionRatio))
    }

    public var completionPercentage: Int {
        Int((clampedCompletionRatio * 100.0).rounded())
    }

    public var completionBadgeText: String {
        snapshot.currentDay.isCompleted ? "Done" : "\(completionPercentage)%"
    }

    public var streakBadgeText: String {
        snapshot.currentStreak == 1 ? "1d streak" : "\(snapshot.currentStreak)d streak"
    }

    public var hasAnyProgress: Bool {
        snapshot.currentDay.gamesPlayed > 0
            || snapshot.currentDay.scoreEarned > 0
            || snapshot.currentDay.mergesMade > 0
    }

    public var accentColor: Color {
        if snapshot.currentDay.isCompleted {
            return .green
        }
        return hasAnyProgress ? .blue : .secondary
    }

    public var cardBorderWidth: CGFloat {
        snapshot.currentDay.isCompleted ? 1.5 : 1
    }

    public var cardBorderColor: Color {
        snapshot.currentDay.isCompleted ? Color.green.opacity(0.55) : Color.secondary.opacity(0.2)
    }

    public var visualState: VisualState {
        if snapshot.currentDay.isCompleted {
            return .completed
        }
        if hasAnyProgress {
            return .inProgress
        }
        return .idle
    }

    public var accessibilitySummary: String {
        let state = snapshot.currentDay.isCompleted ? "completed" : "\(completionPercentage) percent complete"
        return "Daily goal, \(state), current streak \(snapshot.currentStreak) days, best streak \(snapshot.bestStreak) days"
    }

    public var accessibilityHint: String {
        switch visualState {
        case .completed:
            return "Daily goal completed. Return tomorrow to continue your streak"
        case .inProgress:
            return "Keep playing to finish today's remaining daily goal targets"
        case .idle:
            return "Play a game to start making progress on today's daily goal"
        }
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: snapshot.currentDay.isCompleted ? "checkmark.seal.fill" : "target")
                    .font(.caption.weight(.semibold))
                    .foregroundColor(accentColor)
                    .padding(5)
                    .background(accentColor.opacity(0.14))
                    .clipShape(Circle())
                    .accessibilityHidden(true)
                Text("Daily Goal")
                    .font(.headline)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                Spacer(minLength: 4)
                Text(streakBadgeText)
                    .font(.caption2.weight(.semibold))
                    .foregroundColor(.orange)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Color.orange.opacity(0.15))
                    .clipShape(Capsule())
                Text(completionBadgeText)
                    .font(.caption2.weight(.semibold))
                    .foregroundColor(accentColor)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(accentColor.opacity(0.18))
                    .clipShape(Capsule())
            }
            ProgressView(value: clampedCompletionRatio)
                .accentColor(accentColor)
                .accessibilityHidden(true)
            goalRow(
                title: "Games",
                value: snapshot.currentDay.gamesPlayed,
                target: snapshot.target.gamesTarget,
                icon: "gamecontroller"
            )
            goalRow(
                title: "Score",
                value: snapshot.currentDay.scoreEarned,
                target: snapshot.target.scoreTarget,
                icon: "star"
            )
            goalRow(
                title: "Merges",
                value: snapshot.currentDay.mergesMade,
                target: snapshot.target.mergesTarget,
                icon: "square.grid.2x2"
            )
        }
        .padding()
        .background(Color.secondary.opacity(0.08))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .strokeBorder(cardBorderColor, lineWidth: cardBorderWidth)
        )
        .cornerRadius(12)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text(accessibilitySummary))
        .accessibilityHint(Text(accessibilityHint))
    }

    private func goalRow(title: String, value: Int, target: Int, icon: String) -> some View {
        let met = value >= target
        return HStack(spacing: 8) {
            Image(systemName: met ? "checkmark.circle.fill" : icon)
                .font(.caption)
                .foregroundColor(met ? .green : .secondary)
                .accessibilityHidden(true)
            Text(title)
                .font(.subheadline)
                .foregroundColor(met ? .primary : .secondary)
                .lineLimit(1)
            Spacer(minLength: 4)
            Text("\(value)/\(target)")
                .font(.caption.weight(.semibold))
                .foregroundColor(met ? .green : .secondary)
                .lineLimit(1)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text("\(title), \(value) of \(target)\(met ? ", completed" : "")"))
    }
}

@available(macOS 11.0, iOS 14.0, *)
public struct DailyPlayGoalStoreErrorBannerView: View {
    public let error: DailyPlayGoalStoreError
    public let onReset: (() -> Void)?

    public init(
        error: DailyPlayGoalStoreError,
        onReset: (() -> Void)? = nil
    ) {
        self.error = error
        self.onReset = onReset
    }

    public var accessibilityLabel: String {
        "Daily goal storage error. \(error.userFacingMessage)"
    }

    public var accessibilityHint: String {
        "Reset to restore daily goal tracking"
    }

    public var resetButtonTitle: String {
        "Reset"
    }

    public var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.subheadline.weight(.bold))
                .foregroundColor(.orange)
                .padding(7)
                .background(Color.orange.opacity(0.16))
                .clipShape(Circle())
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text("Daily Goal Data Issue")
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(.primary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                Text(error.userFacingMessage)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .lineLimit(2)
                    .minimumScaleFactor(0.85)
            }
            Spacer(minLength: 4)
            if let onReset {
                Button(action: onReset) {
                    Text(resetButtonTitle)
                        .font(.caption.weight(.semibold))
                        .lineLimit(1)
                }
                .buttonStyle(PlainButtonStyle())
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Color.orange.opacity(0.18))
                .foregroundColor(.orange)
                .clipShape(Capsule())
                .accessibilityLabel("Reset saved daily goal")
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(Color.orange.opacity(0.10))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .strokeBorder(Color.orange.opacity(0.45), lineWidth: 1.5)
        )
        .cornerRadius(12)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text(accessibilityLabel))
        .accessibilityHint(Text(accessibilityHint))
    }
}
#endif
