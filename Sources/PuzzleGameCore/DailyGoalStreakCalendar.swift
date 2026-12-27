import Foundation

public enum DailyGoalStreakDayStatus: String, Codable, Equatable, Sendable {
    case missed
    case completed
    case protected
}

public enum DailyGoalStreakCalendarDateHelper {
    public static func isValidDayKey(_ dayKey: String) -> Bool {
        let components = dayKey.split(separator: "-", omittingEmptySubsequences: false)
        guard components.count == 3,
              components[0].count == 4,
              components[1].count == 2,
              components[2].count == 2,
              let year = Int(components[0]),
              let month = Int(components[1]),
              let day = Int(components[2]),
              (1970...9999).contains(year),
              (1...12).contains(month),
              (1...31).contains(day) else {
            return false
        }
        var dateComponents = DateComponents()
        dateComponents.calendar = utcCalendar
        dateComponents.year = year
        dateComponents.month = month
        dateComponents.day = day
        guard let date = utcCalendar.date(from: dateComponents) else {
            return false
        }
        let roundTrip = utcCalendar.dateComponents([.year, .month, .day], from: date)
        return roundTrip.year == year && roundTrip.month == month && roundTrip.day == day
    }

    public static func dayKey(byAddingDays delta: Int, to dayKey: String) -> String? {
        guard let date = date(from: dayKey),
              let shifted = utcCalendar.date(byAdding: .day, value: delta, to: date) else {
            return nil
        }
        return self.dayKey(from: shifted)
    }

    public static func dayKey(from date: Date) -> String {
        let parts = utcCalendar.dateComponents([.year, .month, .day], from: date)
        let year = parts.year ?? 1970
        let month = parts.month ?? 1
        let day = parts.day ?? 1
        return String(format: "%04d-%02d-%02d", year, month, day)
    }

    private static func date(from dayKey: String) -> Date? {
        guard isValidDayKey(dayKey) else {
            return nil
        }
        let parts = dayKey.split(separator: "-").compactMap { Int($0) }
        var components = DateComponents()
        components.calendar = utcCalendar
        components.year = parts[0]
        components.month = parts[1]
        components.day = parts[2]
        return utcCalendar.date(from: components)
    }

    private static var utcCalendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? .current
        return calendar
    }
}

public struct DailyGoalStreakCalendarEntry: Codable, Equatable, Sendable, Identifiable {
    public var id: String { dayKey }
    public let dayKey: String
    public let status: DailyGoalStreakDayStatus
    public let completedGames: Int
    public let goalGames: Int

    public init(
        dayKey: String,
        status: DailyGoalStreakDayStatus,
        completedGames: Int,
        goalGames: Int
    ) {
        self.dayKey = dayKey
        self.status = status
        self.completedGames = max(0, completedGames)
        self.goalGames = max(1, goalGames)
    }

    public var countsTowardStreak: Bool {
        status == .completed || status == .protected
    }
}

public struct DailyGoalStreakCalendarSnapshot: Codable, Equatable, Sendable {
    public let entriesByDay: [String: DailyGoalStreakCalendarEntry]
    public let dailyGoalGames: Int

    public init(
        entriesByDay: [String: DailyGoalStreakCalendarEntry] = [:],
        dailyGoalGames: Int = 3
    ) {
        self.entriesByDay = entriesByDay
        self.dailyGoalGames = max(1, dailyGoalGames)
    }

    public var isEmpty: Bool {
        entriesByDay.isEmpty
    }

    public var totalCompletedDays: Int {
        entriesByDay.values.filter { $0.status == .completed }.count
    }

    public var totalProtectedDays: Int {
        entriesByDay.values.filter { $0.status == .protected }.count
    }

    public func currentStreak(asOfDayKey: String) -> Int {
        guard DailyGoalStreakCalendarDateHelper.isValidDayKey(asOfDayKey) else {
            return 0
        }
        var streak = 0
        var cursor = asOfDayKey
        while let entry = entriesByDay[cursor], entry.countsTowardStreak {
            streak += 1
            guard let previous = DailyGoalStreakCalendarDateHelper.dayKey(byAddingDays: -1, to: cursor) else {
                break
            }
            cursor = previous
        }
        return streak
    }

    public var longestStreak: Int {
        let activeKeys = entriesByDay.values
            .filter(\.countsTowardStreak)
            .map(\.dayKey)
            .sorted()
        guard !activeKeys.isEmpty else {
            return 0
        }
        var best = 1
        var current = 1
        for index in 1..<activeKeys.count {
            let previous = activeKeys[index - 1]
            let expectedNext = DailyGoalStreakCalendarDateHelper.dayKey(byAddingDays: 1, to: previous)
            if activeKeys[index] == expectedNext {
                current += 1
                best = max(best, current)
            } else {
                current = 1
            }
        }
        return best
    }

    public func recentDays(endingAt endDayKey: String, count: Int = 7) -> [DailyGoalStreakCalendarEntry] {
        guard count > 0, DailyGoalStreakCalendarDateHelper.isValidDayKey(endDayKey) else {
            return []
        }
        var result: [DailyGoalStreakCalendarEntry] = []
        result.reserveCapacity(count)
        for offset in stride(from: -(count - 1), through: 0, by: 1) {
            guard let key = DailyGoalStreakCalendarDateHelper.dayKey(byAddingDays: offset, to: endDayKey) else {
                continue
            }
            if let existing = entriesByDay[key] {
                result.append(existing)
            } else {
                result.append(DailyGoalStreakCalendarEntry(
                    dayKey: key,
                    status: .missed,
                    completedGames: 0,
                    goalGames: dailyGoalGames
                ))
            }
        }
        return result
    }
}

public enum DailyGoalStreakCalendarError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed
    case invalidDayKey
    case invalidGoal

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Daily goal streak calendar could not be loaded."
        case .saveFailed:
            return "Daily goal streak calendar could not be saved."
        case .invalidDayKey:
            return "Calendar date must use YYYY-MM-DD format."
        case .invalidGoal:
            return "Daily goal must be at least 1 game."
        }
    }
}

public protocol DailyGoalStreakCalendarStore: AnyObject {
    func load() throws -> DailyGoalStreakCalendarSnapshot?
    func save(_ snapshot: DailyGoalStreakCalendarSnapshot) throws
    func clear()
}

public final class InMemoryDailyGoalStreakCalendarStore: DailyGoalStreakCalendarStore {
    private var snapshot: DailyGoalStreakCalendarSnapshot?

    public init(initialSnapshot: DailyGoalStreakCalendarSnapshot? = nil) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> DailyGoalStreakCalendarSnapshot? {
        snapshot
    }

    public func save(_ snapshot: DailyGoalStreakCalendarSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = nil
    }
}

public final class UserDefaultsDailyGoalStreakCalendarStore: DailyGoalStreakCalendarStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.daily_goal_streak_calendar.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> DailyGoalStreakCalendarSnapshot? {
        guard let data = userDefaults.data(forKey: key) else {
            return nil
        }
        do {
            let decoded = try decoder.decode(DailyGoalStreakCalendarSnapshot.self, from: data)
            guard decoded.dailyGoalGames >= 1,
                  decoded.entriesByDay.allSatisfy({ key, entry in
                      key == entry.dayKey &&
                          DailyGoalStreakCalendarDateHelper.isValidDayKey(key) &&
                          entry.completedGames >= 0 &&
                          entry.goalGames >= 1
                  }) else {
                throw DailyGoalStreakCalendarError.corruptedData
            }
            return decoded
        } catch let error as DailyGoalStreakCalendarError {
            throw error
        } catch {
            throw DailyGoalStreakCalendarError.corruptedData
        }
    }

    public func save(_ snapshot: DailyGoalStreakCalendarSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw DailyGoalStreakCalendarError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class DailyGoalStreakCalendarController {
    private let store: DailyGoalStreakCalendarStore
    public private(set) var snapshot: DailyGoalStreakCalendarSnapshot
    public private(set) var lastError: DailyGoalStreakCalendarError?

    public init(
        store: DailyGoalStreakCalendarStore = InMemoryDailyGoalStreakCalendarStore(),
        defaultDailyGoalGames: Int = 3
    ) {
        self.store = store
        do {
            if let loaded = try store.load() {
                self.snapshot = loaded
            } else {
                self.snapshot = DailyGoalStreakCalendarSnapshot(dailyGoalGames: defaultDailyGoalGames)
            }
            self.lastError = nil
        } catch let error as DailyGoalStreakCalendarError {
            self.snapshot = DailyGoalStreakCalendarSnapshot(dailyGoalGames: defaultDailyGoalGames)
            self.lastError = error
        } catch {
            self.snapshot = DailyGoalStreakCalendarSnapshot(dailyGoalGames: defaultDailyGoalGames)
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func recordProgress(dayKey: String, completedGames: Int, goalGames: Int? = nil) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard DailyGoalStreakCalendarDateHelper.isValidDayKey(dayKey) else {
            lastError = .invalidDayKey
            return false
        }
        let effectiveGoal = goalGames ?? snapshot.dailyGoalGames
        guard effectiveGoal >= 1 else {
            lastError = .invalidGoal
            return false
        }
        let clampedCompleted = max(0, completedGames)
        let status: DailyGoalStreakDayStatus
        if clampedCompleted >= effectiveGoal {
            status = .completed
        } else if snapshot.entriesByDay[dayKey]?.status == .protected {
            status = .protected
        } else {
            status = .missed
        }
        let entry = DailyGoalStreakCalendarEntry(
            dayKey: dayKey,
            status: status,
            completedGames: clampedCompleted,
            goalGames: effectiveGoal
        )
        if snapshot.entriesByDay[dayKey] == entry {
            return false
        }
        var updated = snapshot.entriesByDay
        updated[dayKey] = entry
        return persist(DailyGoalStreakCalendarSnapshot(entriesByDay: updated, dailyGoalGames: snapshot.dailyGoalGames))
    }

    @discardableResult
    public func markProtected(dayKey: String) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard DailyGoalStreakCalendarDateHelper.isValidDayKey(dayKey) else {
            lastError = .invalidDayKey
            return false
        }
        let existing = snapshot.entriesByDay[dayKey]
        if existing?.status == .completed || existing?.status == .protected {
            return false
        }
        let entry = DailyGoalStreakCalendarEntry(
            dayKey: dayKey,
            status: .protected,
            completedGames: existing?.completedGames ?? 0,
            goalGames: existing?.goalGames ?? snapshot.dailyGoalGames
        )
        var updated = snapshot.entriesByDay
        updated[dayKey] = entry
        return persist(DailyGoalStreakCalendarSnapshot(entriesByDay: updated, dailyGoalGames: snapshot.dailyGoalGames))
    }

    @discardableResult
    public func updateDailyGoal(_ newGoal: Int) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard newGoal >= 1 else {
            lastError = .invalidGoal
            return false
        }
        guard newGoal != snapshot.dailyGoalGames else {
            return false
        }
        return persist(DailyGoalStreakCalendarSnapshot(entriesByDay: snapshot.entriesByDay, dailyGoalGames: newGoal))
    }

    public func reset() {
        store.clear()
        snapshot = DailyGoalStreakCalendarSnapshot(dailyGoalGames: snapshot.dailyGoalGames)
        lastError = nil
    }

    private func persist(_ updated: DailyGoalStreakCalendarSnapshot) -> Bool {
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
        } catch let error as DailyGoalStreakCalendarError {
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

public enum DailyGoalStreakCalendarVisualState: String, Equatable, Sendable {
    case empty
    case active
    case streaking
}

@available(macOS 11.0, iOS 14.0, *)
public struct DailyGoalStreakCalendarCardView: View {
    public let snapshot: DailyGoalStreakCalendarSnapshot
    public let asOfDayKey: String

    public init(snapshot: DailyGoalStreakCalendarSnapshot, asOfDayKey: String) {
        self.snapshot = snapshot
        self.asOfDayKey = asOfDayKey
    }

    public var currentStreak: Int {
        snapshot.currentStreak(asOfDayKey: asOfDayKey)
    }

    public var visualState: DailyGoalStreakCalendarVisualState {
        if snapshot.isEmpty {
            return .empty
        }
        return currentStreak >= 3 ? .streaking : .active
    }

    public var accessibilitySummary: String {
        "Daily goal streak: \(currentStreak) days current, \(snapshot.longestStreak) days longest"
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Daily Goal Streak Calendar")
                .font(.headline)
            Text("Current: \(currentStreak)d · Best: \(snapshot.longestStreak)d")
                .font(.caption)
                .foregroundColor(.secondary)
            HStack(spacing: 6) {
                ForEach(snapshot.recentDays(endingAt: asOfDayKey, count: 7)) { entry in
                    VStack(spacing: 2) {
                        Text(String(entry.dayKey.suffix(2)))
                            .font(.caption2)
                        Text(statusSymbol(for: entry.status))
                            .font(.caption)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 4)
                    .accessibilityLabel("\(entry.dayKey) \(entry.status.rawValue)")
                }
            }
        }
        .padding(12)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(accessibilitySummary)
    }

    private func statusSymbol(for status: DailyGoalStreakDayStatus) -> String {
        switch status {
        case .completed:
            return "✓"
        case .protected:
            return "🛡"
        case .missed:
            return "·"
        }
    }
}

@available(macOS 11.0, iOS 14.0, *)
public struct DailyGoalStreakCalendarErrorBannerView: View {
    public let error: DailyGoalStreakCalendarError
    public let onReset: () -> Void

    public init(error: DailyGoalStreakCalendarError, onReset: @escaping () -> Void) {
        self.error = error
        self.onReset = onReset
    }

    public var body: some View {
        HStack {
            Text(error.userFacingMessage)
                .font(.footnote)
            Spacer()
            Button("Reset", action: onReset)
                .accessibilityLabel("Reset daily goal streak calendar")
        }
        .padding(10)
    }
}
#endif
