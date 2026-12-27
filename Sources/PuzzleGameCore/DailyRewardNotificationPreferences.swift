import Foundation

public enum DailyRewardNotificationCategory: String, Codable, CaseIterable, Equatable, Hashable, Sendable, Identifiable {
    case loginBonus
    case streakMilestone
    case questChest
    case expiringReward

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .loginBonus:
            return "Login Bonus"
        case .streakMilestone:
            return "Streak Milestone"
        case .questChest:
            return "Quest Chest"
        case .expiringReward:
            return "Expiring Reward"
        }
    }
}

public enum DailyRewardNotificationBounds {
    public static let minHour: Int = 0
    public static let maxHour: Int = 23
    public static let minMinute: Int = 0
    public static let maxMinute: Int = 59

    public static func isValidHour(_ hour: Int) -> Bool {
        hour >= minHour && hour <= maxHour
    }

    public static func isValidMinute(_ minute: Int) -> Bool {
        minute >= minMinute && minute <= maxMinute
    }

    public static func isValidTime(hour: Int, minute: Int) -> Bool {
        isValidHour(hour) && isValidMinute(minute)
    }

    public static func minutesSinceMidnight(hour: Int, minute: Int) -> Int {
        hour * 60 + minute
    }
}

public struct DailyRewardNotificationPreferencesSnapshot: Codable, Equatable, Sendable {
    public let isEnabled: Bool
    public let enabledCategories: Set<DailyRewardNotificationCategory>
    public let quietHoursEnabled: Bool
    public let quietStartHour: Int
    public let quietStartMinute: Int
    public let quietEndHour: Int
    public let quietEndMinute: Int
    public let playSound: Bool
    public let showBadge: Bool

    public init(
        isEnabled: Bool = true,
        enabledCategories: Set<DailyRewardNotificationCategory> = Set(DailyRewardNotificationCategory.allCases),
        quietHoursEnabled: Bool = true,
        quietStartHour: Int = 22,
        quietStartMinute: Int = 0,
        quietEndHour: Int = 7,
        quietEndMinute: Int = 0,
        playSound: Bool = true,
        showBadge: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.enabledCategories = enabledCategories
        self.quietHoursEnabled = quietHoursEnabled
        self.quietStartHour = quietStartHour
        self.quietStartMinute = quietStartMinute
        self.quietEndHour = quietEndHour
        self.quietEndMinute = quietEndMinute
        self.playSound = playSound
        self.showBadge = showBadge
    }

    public var isValid: Bool {
        guard DailyRewardNotificationBounds.isValidTime(hour: quietStartHour, minute: quietStartMinute),
              DailyRewardNotificationBounds.isValidTime(hour: quietEndHour, minute: quietEndMinute) else {
            return false
        }
        if quietHoursEnabled {
            let start = DailyRewardNotificationBounds.minutesSinceMidnight(hour: quietStartHour, minute: quietStartMinute)
            let end = DailyRewardNotificationBounds.minutesSinceMidnight(hour: quietEndHour, minute: quietEndMinute)
            if start == end {
                return false
            }
        }
        return true
    }

    public func isInQuietHours(hour: Int, minute: Int) -> Bool {
        guard quietHoursEnabled,
              DailyRewardNotificationBounds.isValidTime(hour: hour, minute: minute) else {
            return false
        }
        let start = DailyRewardNotificationBounds.minutesSinceMidnight(hour: quietStartHour, minute: quietStartMinute)
        let end = DailyRewardNotificationBounds.minutesSinceMidnight(hour: quietEndHour, minute: quietEndMinute)
        let current = DailyRewardNotificationBounds.minutesSinceMidnight(hour: hour, minute: minute)
        if start < end {
            return current >= start && current < end
        }
        if start > end {
            return current >= start || current < end
        }
        return false
    }

    public func shouldDeliver(
        category: DailyRewardNotificationCategory,
        atHour hour: Int,
        minute: Int
    ) -> Bool {
        guard isEnabled,
              enabledCategories.contains(category),
              DailyRewardNotificationBounds.isValidTime(hour: hour, minute: minute) else {
            return false
        }
        return !isInQuietHours(hour: hour, minute: minute)
    }
}

public enum DailyRewardNotificationPreferencesError: Error, Equatable, Sendable {
    case invalidQuietHours
    case emptyQuietWindow
    case corruptedData
    case persistenceFailure

    public var message: String {
        switch self {
        case .invalidQuietHours:
            return "Quiet hours must use valid 24-hour time values (00:00-23:59)."
        case .emptyQuietWindow:
            return "Quiet hours start and end times cannot be identical."
        case .corruptedData:
            return "Saved notification preferences are corrupted. Reset to restore editing."
        case .persistenceFailure:
            return "Unable to save reward notification preferences."
        }
    }
}

public protocol DailyRewardNotificationPreferencesStore {
    func load() throws -> DailyRewardNotificationPreferencesSnapshot?
    func save(_ snapshot: DailyRewardNotificationPreferencesSnapshot) throws
    func clear() throws
}

public final class InMemoryDailyRewardNotificationPreferencesStore: DailyRewardNotificationPreferencesStore {
    private var stored: DailyRewardNotificationPreferencesSnapshot?
    public var shouldFailLoad: Bool = false
    public var shouldFailSave: Bool = false
    public var shouldFailClear: Bool = false
    public private(set) var saveCallCount: Int = 0

    public init(initial: DailyRewardNotificationPreferencesSnapshot? = nil) {
        self.stored = initial
    }

    public func load() throws -> DailyRewardNotificationPreferencesSnapshot? {
        if shouldFailLoad {
            throw DailyRewardNotificationPreferencesError.corruptedData
        }
        return stored
    }

    public func save(_ snapshot: DailyRewardNotificationPreferencesSnapshot) throws {
        if shouldFailSave {
            throw DailyRewardNotificationPreferencesError.persistenceFailure
        }
        guard snapshot.isValid else {
            throw DailyRewardNotificationPreferencesError.corruptedData
        }
        stored = snapshot
        saveCallCount += 1
    }

    public func clear() throws {
        if shouldFailClear {
            throw DailyRewardNotificationPreferencesError.persistenceFailure
        }
        stored = nil
    }
}

public final class UserDefaultsDailyRewardNotificationPreferencesStore: DailyRewardNotificationPreferencesStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle.dailyRewardNotificationPreferences.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> DailyRewardNotificationPreferencesSnapshot? {
        guard let data = userDefaults.data(forKey: key) else {
            return nil
        }
        guard let decoded = try? decoder.decode(DailyRewardNotificationPreferencesSnapshot.self, from: data),
              decoded.isValid else {
            throw DailyRewardNotificationPreferencesError.corruptedData
        }
        return decoded
    }

    public func save(_ snapshot: DailyRewardNotificationPreferencesSnapshot) throws {
        guard snapshot.isValid else {
            throw DailyRewardNotificationPreferencesError.corruptedData
        }
        guard let data = try? encoder.encode(snapshot) else {
            throw DailyRewardNotificationPreferencesError.persistenceFailure
        }
        userDefaults.set(data, forKey: key)
    }

    public func clear() throws {
        userDefaults.removeObject(forKey: key)
    }
}

@MainActor
public final class DailyRewardNotificationPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: DailyRewardNotificationPreferencesSnapshot
    @Published public private(set) var lastError: DailyRewardNotificationPreferencesError?

    private let store: DailyRewardNotificationPreferencesStore

    public init(store: DailyRewardNotificationPreferencesStore = InMemoryDailyRewardNotificationPreferencesStore()) {
        self.store = store
        do {
            if let loaded = try store.load() {
                self.snapshot = loaded
                self.lastError = nil
            } else {
                self.snapshot = DailyRewardNotificationPreferencesSnapshot()
                self.lastError = nil
            }
        } catch let error as DailyRewardNotificationPreferencesError {
            self.snapshot = DailyRewardNotificationPreferencesSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = DailyRewardNotificationPreferencesSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func setEnabled(_ isEnabled: Bool) -> Bool {
        guard ensureEditable() else { return false }
        let candidate = DailyRewardNotificationPreferencesSnapshot(
            isEnabled: isEnabled,
            enabledCategories: snapshot.enabledCategories,
            quietHoursEnabled: snapshot.quietHoursEnabled,
            quietStartHour: snapshot.quietStartHour,
            quietStartMinute: snapshot.quietStartMinute,
            quietEndHour: snapshot.quietEndHour,
            quietEndMinute: snapshot.quietEndMinute,
            playSound: snapshot.playSound,
            showBadge: snapshot.showBadge
        )
        return persist(candidate)
    }

    @discardableResult
    public func setCategory(_ category: DailyRewardNotificationCategory, enabled: Bool) -> Bool {
        guard ensureEditable() else { return false }
        var categories = snapshot.enabledCategories
        if enabled {
            categories.insert(category)
        } else {
            categories.remove(category)
        }
        let candidate = DailyRewardNotificationPreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            enabledCategories: categories,
            quietHoursEnabled: snapshot.quietHoursEnabled,
            quietStartHour: snapshot.quietStartHour,
            quietStartMinute: snapshot.quietStartMinute,
            quietEndHour: snapshot.quietEndHour,
            quietEndMinute: snapshot.quietEndMinute,
            playSound: snapshot.playSound,
            showBadge: snapshot.showBadge
        )
        return persist(candidate)
    }

    @discardableResult
    public func setQuietHours(
        enabled: Bool,
        startHour: Int,
        startMinute: Int,
        endHour: Int,
        endMinute: Int
    ) -> Bool {
        guard ensureEditable() else { return false }
        guard DailyRewardNotificationBounds.isValidTime(hour: startHour, minute: startMinute),
              DailyRewardNotificationBounds.isValidTime(hour: endHour, minute: endMinute) else {
            lastError = .invalidQuietHours
            return false
        }
        if enabled {
            let start = DailyRewardNotificationBounds.minutesSinceMidnight(hour: startHour, minute: startMinute)
            let end = DailyRewardNotificationBounds.minutesSinceMidnight(hour: endHour, minute: endMinute)
            if start == end {
                lastError = .emptyQuietWindow
                return false
            }
        }
        let candidate = DailyRewardNotificationPreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            enabledCategories: snapshot.enabledCategories,
            quietHoursEnabled: enabled,
            quietStartHour: startHour,
            quietStartMinute: startMinute,
            quietEndHour: endHour,
            quietEndMinute: endMinute,
            playSound: snapshot.playSound,
            showBadge: snapshot.showBadge
        )
        return persist(candidate)
    }

    @discardableResult
    public func setDeliveryStyle(playSound: Bool? = nil, showBadge: Bool? = nil) -> Bool {
        guard ensureEditable() else { return false }
        let candidate = DailyRewardNotificationPreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            enabledCategories: snapshot.enabledCategories,
            quietHoursEnabled: snapshot.quietHoursEnabled,
            quietStartHour: snapshot.quietStartHour,
            quietStartMinute: snapshot.quietStartMinute,
            quietEndHour: snapshot.quietEndHour,
            quietEndMinute: snapshot.quietEndMinute,
            playSound: playSound ?? snapshot.playSound,
            showBadge: showBadge ?? snapshot.showBadge
        )
        return persist(candidate)
    }

    public func shouldDeliver(
        category: DailyRewardNotificationCategory,
        atHour hour: Int,
        minute: Int
    ) -> Bool {
        snapshot.shouldDeliver(category: category, atHour: hour, minute: minute)
    }

    @discardableResult
    public func reset() -> Bool {
        do {
            try store.clear()
            snapshot = DailyRewardNotificationPreferencesSnapshot()
            lastError = nil
            return true
        } catch let error as DailyRewardNotificationPreferencesError {
            lastError = error
            return false
        } catch {
            lastError = .persistenceFailure
            return false
        }
    }

    private func ensureEditable() -> Bool {
        if lastError == .corruptedData {
            return false
        }
        return true
    }

    private func persist(_ candidate: DailyRewardNotificationPreferencesSnapshot) -> Bool {
        guard candidate != snapshot else {
            lastError = nil
            return true
        }
        do {
            try store.save(candidate)
            snapshot = candidate
            lastError = nil
            return true
        } catch let error as DailyRewardNotificationPreferencesError {
            lastError = error
            return false
        } catch {
            lastError = .persistenceFailure
            return false
        }
    }
}

#if canImport(SwiftUI)
import SwiftUI

public struct DailyRewardNotificationPreferencesErrorBannerView: View {
    public let error: DailyRewardNotificationPreferencesError
    public let onReset: () -> Void

    public init(error: DailyRewardNotificationPreferencesError, onReset: @escaping () -> Void) {
        self.error = error
        self.onReset = onReset
    }

    public var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundColor(.orange)
            Text(error.message)
                .font(.footnote)
                .foregroundColor(.primary)
            Spacer()
            if error == .corruptedData {
                Button("Reset", action: onReset)
                    .font(.footnote.weight(.semibold))
            }
        }
        .padding(10)
        .background(Color.orange.opacity(0.12))
        .cornerRadius(8)
    }
}

public struct DailyRewardNotificationPreferencesCardView: View {
    @ObservedObject public var controller: DailyRewardNotificationPreferencesController

    public init(controller: DailyRewardNotificationPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Daily Reward Notifications")
                .font(.headline)

            if let error = controller.lastError {
                DailyRewardNotificationPreferencesErrorBannerView(error: error) {
                    controller.reset()
                }
            }

            Toggle(
                "Enable Notifications",
                isOn: Binding(
                    get: { controller.snapshot.isEnabled },
                    set: { controller.setEnabled($0) }
                )
            )

            ForEach(DailyRewardNotificationCategory.allCases) { category in
                Toggle(
                    category.displayName,
                    isOn: Binding(
                        get: { controller.snapshot.enabledCategories.contains(category) },
                        set: { controller.setCategory(category, enabled: $0) }
                    )
                )
                .disabled(!controller.snapshot.isEnabled)
            }

            Toggle(
                "Play Sound",
                isOn: Binding(
                    get: { controller.snapshot.playSound },
                    set: { controller.setDeliveryStyle(playSound: $0) }
                )
            )
            .disabled(!controller.snapshot.isEnabled)

            Toggle(
                "Show Badge",
                isOn: Binding(
                    get: { controller.snapshot.showBadge },
                    set: { controller.setDeliveryStyle(showBadge: $0) }
                )
            )
            .disabled(!controller.snapshot.isEnabled)
        }
        .padding()
        .background(Color.secondary.opacity(0.08))
        .cornerRadius(12)
    }
}
#endif
