import Foundation

public enum DailyChallengeReminderWeekday: Int, Codable, CaseIterable, Equatable, Hashable, Sendable, Identifiable {
    case sunday = 1
    case monday = 2
    case tuesday = 3
    case wednesday = 4
    case thursday = 5
    case friday = 6
    case saturday = 7

    public var id: Int { rawValue }

    public var displayName: String {
        switch self {
        case .sunday:
            return "Sunday"
        case .monday:
            return "Monday"
        case .tuesday:
            return "Tuesday"
        case .wednesday:
            return "Wednesday"
        case .thursday:
            return "Thursday"
        case .friday:
            return "Friday"
        case .saturday:
            return "Saturday"
        }
    }

    public var shortName: String {
        switch self {
        case .sunday:
            return "Sun"
        case .monday:
            return "Mon"
        case .tuesday:
            return "Tue"
        case .wednesday:
            return "Wed"
        case .thursday:
            return "Thu"
        case .friday:
            return "Fri"
        case .saturday:
            return "Sat"
        }
    }

    public var isWeekend: Bool {
        self == .sunday || self == .saturday
    }
}

public struct DailyChallengeReminderTime: Codable, Equatable, Hashable, Sendable {
    public let hour: Int
    public let minute: Int

    public init(hour: Int, minute: Int) {
        self.hour = hour
        self.minute = minute
    }

    public var isValid: Bool {
        (0...23).contains(hour) && (0...59).contains(minute)
    }

    public var minutesFromMidnight: Int {
        hour * 60 + minute
    }

    public var formattedTime: String {
        String(format: "%02d:%02d", hour, minute)
    }
}

public struct DailyChallengeReminderScheduleSnapshot: Codable, Equatable, Sendable {
    public let isEnabled: Bool
    public let reminderTime: DailyChallengeReminderTime
    public let activeWeekdays: Set<DailyChallengeReminderWeekday>
    public let quietHoursEnabled: Bool
    public let quietStartTime: DailyChallengeReminderTime
    public let quietEndTime: DailyChallengeReminderTime

    public init(
        isEnabled: Bool = false,
        reminderTime: DailyChallengeReminderTime = DailyChallengeReminderTime(hour: 9, minute: 0),
        activeWeekdays: Set<DailyChallengeReminderWeekday> = Set(DailyChallengeReminderWeekday.allCases),
        quietHoursEnabled: Bool = false,
        quietStartTime: DailyChallengeReminderTime = DailyChallengeReminderTime(hour: 22, minute: 0),
        quietEndTime: DailyChallengeReminderTime = DailyChallengeReminderTime(hour: 7, minute: 0)
    ) {
        self.isEnabled = isEnabled
        self.reminderTime = reminderTime
        self.activeWeekdays = activeWeekdays
        self.quietHoursEnabled = quietHoursEnabled
        self.quietStartTime = quietStartTime
        self.quietEndTime = quietEndTime
    }

    public var hasValidTimes: Bool {
        reminderTime.isValid && quietStartTime.isValid && quietEndTime.isValid
    }

    public var sortedActiveWeekdays: [DailyChallengeReminderWeekday] {
        DailyChallengeReminderWeekday.allCases.filter { activeWeekdays.contains($0) }
    }

    public func isTimeInQuietHours(_ time: DailyChallengeReminderTime) -> Bool {
        guard quietHoursEnabled else {
            return false
        }
        let target = time.minutesFromMidnight
        let start = quietStartTime.minutesFromMidnight
        let end = quietEndTime.minutesFromMidnight
        if start == end {
            return false
        }
        if start < end {
            return target >= start && target < end
        }
        return target >= start || target < end
    }

    public func isScheduledOn(_ weekday: DailyChallengeReminderWeekday) -> Bool {
        activeWeekdays.contains(weekday)
    }

    public func willNotify(on weekday: DailyChallengeReminderWeekday) -> Bool {
        isEnabled && isScheduledOn(weekday) && !isTimeInQuietHours(reminderTime)
    }

    public var activeDaysSummary: String {
        if activeWeekdays.count == DailyChallengeReminderWeekday.allCases.count {
            return "Every day"
        }
        let weekdaysOnly: Set<DailyChallengeReminderWeekday> = [.monday, .tuesday, .wednesday, .thursday, .friday]
        if activeWeekdays == weekdaysOnly {
            return "Weekdays"
        }
        let weekendsOnly: Set<DailyChallengeReminderWeekday> = [.saturday, .sunday]
        if activeWeekdays == weekendsOnly {
            return "Weekends"
        }
        return sortedActiveWeekdays.map(\.shortName).joined(separator: ", ")
    }

    public var statusSummary: String {
        guard isEnabled else {
            return "Reminders off"
        }
        return "\(reminderTime.formattedTime) · \(activeDaysSummary)"
    }
}

public enum DailyChallengeReminderScheduleError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed
    case invalidTime
    case emptyWeekdays
    case quietHoursConflict

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Reminder schedule could not be loaded."
        case .saveFailed:
            return "Reminder schedule could not be saved."
        case .invalidTime:
            return "Reminder and quiet hour times must use valid 24-hour values."
        case .emptyWeekdays:
            return "Select at least one day for daily challenge reminders."
        case .quietHoursConflict:
            return "Reminder time falls inside quiet hours."
        }
    }
}

public protocol DailyChallengeReminderScheduleStore {
    func load() throws -> DailyChallengeReminderScheduleSnapshot?
    func save(_ snapshot: DailyChallengeReminderScheduleSnapshot) throws
}

public final class InMemoryDailyChallengeReminderScheduleStore: DailyChallengeReminderScheduleStore {
    public private(set) var storedSnapshot: DailyChallengeReminderScheduleSnapshot?

    public init(initialSnapshot: DailyChallengeReminderScheduleSnapshot? = nil) {
        self.storedSnapshot = initialSnapshot
    }

    public func load() throws -> DailyChallengeReminderScheduleSnapshot? {
        storedSnapshot
    }

    public func save(_ snapshot: DailyChallengeReminderScheduleSnapshot) throws {
        storedSnapshot = snapshot
    }
}

public final class UserDefaultsDailyChallengeReminderScheduleStore: DailyChallengeReminderScheduleStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle.daily_challenge_reminder_schedule.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
        self.encoder = JSONEncoder()
        self.decoder = JSONDecoder()
    }

    public func load() throws -> DailyChallengeReminderScheduleSnapshot? {
        guard let data = userDefaults.data(forKey: key) else {
            return nil
        }
        let snapshot: DailyChallengeReminderScheduleSnapshot
        do {
            snapshot = try decoder.decode(DailyChallengeReminderScheduleSnapshot.self, from: data)
        } catch {
            throw DailyChallengeReminderScheduleError.corruptedData
        }
        guard snapshot.hasValidTimes else {
            throw DailyChallengeReminderScheduleError.corruptedData
        }
        guard !snapshot.activeWeekdays.isEmpty else {
            throw DailyChallengeReminderScheduleError.corruptedData
        }
        if snapshot.isEnabled && snapshot.isTimeInQuietHours(snapshot.reminderTime) {
            throw DailyChallengeReminderScheduleError.corruptedData
        }
        return snapshot
    }

    public func save(_ snapshot: DailyChallengeReminderScheduleSnapshot) throws {
        let data = try encoder.encode(snapshot)
        userDefaults.set(data, forKey: key)
    }
}

public final class DailyChallengeReminderScheduleController: ObservableObject {
    @Published public private(set) var snapshot: DailyChallengeReminderScheduleSnapshot
    @Published public private(set) var lastError: DailyChallengeReminderScheduleError?

    private let store: DailyChallengeReminderScheduleStore

    public init(store: DailyChallengeReminderScheduleStore = InMemoryDailyChallengeReminderScheduleStore()) {
        self.store = store
        do {
            if let loaded = try store.load() {
                self.snapshot = loaded
            } else {
                self.snapshot = DailyChallengeReminderScheduleSnapshot()
            }
            self.lastError = nil
        } catch {
            self.snapshot = DailyChallengeReminderScheduleSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func setEnabled(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        if enabled && snapshot.isTimeInQuietHours(snapshot.reminderTime) {
            lastError = .quietHoursConflict
            return false
        }
        if snapshot.isEnabled == enabled {
            return lastError == nil
        }
        let updated = DailyChallengeReminderScheduleSnapshot(
            isEnabled: enabled,
            reminderTime: snapshot.reminderTime,
            activeWeekdays: snapshot.activeWeekdays,
            quietHoursEnabled: snapshot.quietHoursEnabled,
            quietStartTime: snapshot.quietStartTime,
            quietEndTime: snapshot.quietEndTime
        )
        return persist(updated)
    }

    @discardableResult
    public func setReminderTime(hour: Int, minute: Int) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        let newTime = DailyChallengeReminderTime(hour: hour, minute: minute)
        guard newTime.isValid else {
            lastError = .invalidTime
            return false
        }
        if snapshot.isEnabled && snapshot.isTimeInQuietHours(newTime) {
            lastError = .quietHoursConflict
            return false
        }
        if snapshot.reminderTime == newTime {
            return lastError == nil
        }
        let updated = DailyChallengeReminderScheduleSnapshot(
            isEnabled: snapshot.isEnabled,
            reminderTime: newTime,
            activeWeekdays: snapshot.activeWeekdays,
            quietHoursEnabled: snapshot.quietHoursEnabled,
            quietStartTime: snapshot.quietStartTime,
            quietEndTime: snapshot.quietEndTime
        )
        return persist(updated)
    }

    @discardableResult
    public func toggleWeekday(_ weekday: DailyChallengeReminderWeekday) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        var next = snapshot.activeWeekdays
        if next.contains(weekday) {
            if next.count == 1 {
                lastError = .emptyWeekdays
                return false
            }
            next.remove(weekday)
        } else {
            next.insert(weekday)
        }
        return setActiveWeekdays(next)
    }

    @discardableResult
    public func setActiveWeekdays(_ weekdays: Set<DailyChallengeReminderWeekday>) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard !weekdays.isEmpty else {
            lastError = .emptyWeekdays
            return false
        }
        if snapshot.activeWeekdays == weekdays {
            return lastError == nil
        }
        let updated = DailyChallengeReminderScheduleSnapshot(
            isEnabled: snapshot.isEnabled,
            reminderTime: snapshot.reminderTime,
            activeWeekdays: weekdays,
            quietHoursEnabled: snapshot.quietHoursEnabled,
            quietStartTime: snapshot.quietStartTime,
            quietEndTime: snapshot.quietEndTime
        )
        return persist(updated)
    }

    @discardableResult
    public func setQuietHours(
        enabled: Bool,
        start: DailyChallengeReminderTime? = nil,
        end: DailyChallengeReminderTime? = nil
    ) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        let nextStart = start ?? snapshot.quietStartTime
        let nextEnd = end ?? snapshot.quietEndTime
        guard nextStart.isValid && nextEnd.isValid else {
            lastError = .invalidTime
            return false
        }
        let candidate = DailyChallengeReminderScheduleSnapshot(
            isEnabled: snapshot.isEnabled,
            reminderTime: snapshot.reminderTime,
            activeWeekdays: snapshot.activeWeekdays,
            quietHoursEnabled: enabled,
            quietStartTime: nextStart,
            quietEndTime: nextEnd
        )
        if candidate.isEnabled && candidate.isTimeInQuietHours(candidate.reminderTime) {
            lastError = .quietHoursConflict
            return false
        }
        if candidate == snapshot {
            return lastError == nil
        }
        return persist(candidate)
    }

    public func reset() {
        let defaultSnapshot = DailyChallengeReminderScheduleSnapshot()
        do {
            try store.save(defaultSnapshot)
            snapshot = defaultSnapshot
            lastError = nil
        } catch {
            lastError = .saveFailed
        }
    }

    public func clearError() {
        lastError = nil
    }

    private func persist(_ updated: DailyChallengeReminderScheduleSnapshot) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        do {
            try store.save(updated)
            snapshot = updated
            lastError = nil
            return true
        } catch {
            lastError = .saveFailed
            return false
        }
    }
}

#if canImport(SwiftUI)
import SwiftUI

@available(macOS 11.0, iOS 14.0, *)
public struct DailyChallengeReminderScheduleErrorBannerView: View {
    public let error: DailyChallengeReminderScheduleError
    public let onDismiss: () -> Void

    public init(error: DailyChallengeReminderScheduleError, onDismiss: @escaping () -> Void) {
        self.error = error
        self.onDismiss = onDismiss
    }

    public var body: some View {
        HStack(spacing: 8) {
            Text(error.userFacingMessage)
                .font(.footnote)
                .foregroundColor(.red)
            Spacer()
            Button("Dismiss", action: onDismiss)
                .font(.footnote)
        }
        .padding(10)
        .background(Color.red.opacity(0.1))
        .cornerRadius(8)
    }
}

@available(macOS 11.0, iOS 14.0, *)
public struct DailyChallengeReminderScheduleCardView: View {
    @ObservedObject public var controller: DailyChallengeReminderScheduleController

    public init(controller: DailyChallengeReminderScheduleController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Daily Challenge Reminders")
                    .font(.headline)
                Spacer()
                Text(controller.snapshot.isEnabled ? "On" : "Off")
                    .font(.subheadline)
                    .foregroundColor(controller.snapshot.isEnabled ? .green : .secondary)
            }

            Text(controller.snapshot.statusSummary)
                .font(.subheadline)
                .foregroundColor(.secondary)

            HStack(spacing: 6) {
                ForEach(DailyChallengeReminderWeekday.allCases) { day in
                    let isActive = controller.snapshot.isScheduledOn(day)
                    Button(day.shortName) {
                        controller.toggleWeekday(day)
                    }
                    .font(.caption)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(isActive ? Color.accentColor.opacity(0.2) : Color.secondary.opacity(0.12))
                    .cornerRadius(6)
                }
            }

            HStack {
                Text("Quiet Hours")
                    .font(.footnote)
                Spacer()
                Text(
                    controller.snapshot.quietHoursEnabled
                        ? "\(controller.snapshot.quietStartTime.formattedTime)–\(controller.snapshot.quietEndTime.formattedTime)"
                        : "Disabled"
                )
                .font(.footnote)
                .foregroundColor(.secondary)
            }

            if let error = controller.lastError {
                DailyChallengeReminderScheduleErrorBannerView(error: error) {
                    controller.clearError()
                }
            }
        }
        .padding(14)
        .background(Color.secondary.opacity(0.08))
        .cornerRadius(12)
    }
}
#endif
