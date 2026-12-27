import Foundation

public enum QuietHoursHourBounds {
    public static let minHour: Int = 0
    public static let maxHour: Int = 23

    public static func isValid(_ hour: Int) -> Bool {
        hour >= minHour && hour <= maxHour
    }
}

public struct NotificationQuietHoursPreferencesSnapshot: Codable, Equatable, Sendable {
    public let enabled: Bool
    public let startHour: Int
    public let endHour: Int
    public let allowStreakUrgentBypass: Bool
    public let muteSoundAndBadgeOnly: Bool

    public init(
        enabled: Bool = false,
        startHour: Int = 22,
        endHour: Int = 7,
        allowStreakUrgentBypass: Bool = true,
        muteSoundAndBadgeOnly: Bool = false
    ) {
        self.enabled = enabled
        self.startHour = min(QuietHoursHourBounds.maxHour, max(QuietHoursHourBounds.minHour, startHour))
        self.endHour = min(QuietHoursHourBounds.maxHour, max(QuietHoursHourBounds.minHour, endHour))
        self.allowStreakUrgentBypass = allowStreakUrgentBypass
        self.muteSoundAndBadgeOnly = muteSoundAndBadgeOnly
    }

    private enum CodingKeys: String, CodingKey {
        case enabled
        case startHour
        case endHour
        case allowStreakUrgentBypass
        case muteSoundAndBadgeOnly
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let decodedStart = try container.decode(Int.self, forKey: .startHour)
        guard QuietHoursHourBounds.isValid(decodedStart) else {
            throw DecodingError.dataCorruptedError(
                forKey: .startHour,
                in: container,
                debugDescription: "startHour must be between 0 and 23"
            )
        }
        let decodedEnd = try container.decode(Int.self, forKey: .endHour)
        guard QuietHoursHourBounds.isValid(decodedEnd) else {
            throw DecodingError.dataCorruptedError(
                forKey: .endHour,
                in: container,
                debugDescription: "endHour must be between 0 and 23"
            )
        }
        self.enabled = try container.decode(Bool.self, forKey: .enabled)
        self.startHour = decodedStart
        self.endHour = decodedEnd
        self.allowStreakUrgentBypass = try container.decode(Bool.self, forKey: .allowStreakUrgentBypass)
        self.muteSoundAndBadgeOnly = try container.decode(Bool.self, forKey: .muteSoundAndBadgeOnly)
    }

    public static let `default` = NotificationQuietHoursPreferencesSnapshot()

    public func isWithinQuietWindow(hour: Int) -> Bool {
        guard enabled, QuietHoursHourBounds.isValid(hour), startHour != endHour else {
            return false
        }
        if startHour < endHour {
            return hour >= startHour && hour < endHour
        }
        return hour >= startHour || hour < endHour
    }

    public func shouldSuppressNotification(hour: Int, isStreakUrgent: Bool = false) -> Bool {
        guard isWithinQuietWindow(hour: hour) else {
            return false
        }
        if isStreakUrgent && allowStreakUrgentBypass {
            return false
        }
        return !muteSoundAndBadgeOnly
    }
}

public enum NotificationQuietHoursPreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case invalidHour(Int)
    case persistenceFailure(String)

    public var userMessage: String {
        switch self {
        case .corruptedData:
            return "Saved quiet hours preferences could not be read. Reset to defaults to continue."
        case .invalidHour(let hour):
            return "Hour \(hour) is invalid. Enter a value from 0 to 23."
        case .persistenceFailure(let detail):
            return "Could not save quiet hours preferences: \(detail)"
        }
    }
}

public protocol NotificationQuietHoursPreferencesStore: AnyObject {
    func load() throws -> NotificationQuietHoursPreferencesSnapshot?
    func save(_ snapshot: NotificationQuietHoursPreferencesSnapshot) throws
    func clear() throws
}

public final class InMemoryNotificationQuietHoursPreferencesStore: NotificationQuietHoursPreferencesStore {
    public var storedSnapshot: NotificationQuietHoursPreferencesSnapshot?
    public var loadError: NotificationQuietHoursPreferencesError?
    public var saveError: NotificationQuietHoursPreferencesError?
    public var clearError: NotificationQuietHoursPreferencesError?
    public private(set) var saveCallCount: Int = 0

    public init(initial: NotificationQuietHoursPreferencesSnapshot? = nil) {
        self.storedSnapshot = initial
    }

    public func load() throws -> NotificationQuietHoursPreferencesSnapshot? {
        if let loadError {
            throw loadError
        }
        return storedSnapshot
    }

    public func save(_ snapshot: NotificationQuietHoursPreferencesSnapshot) throws {
        if let saveError {
            throw saveError
        }
        saveCallCount += 1
        storedSnapshot = snapshot
    }

    public func clear() throws {
        if let clearError {
            throw clearError
        }
        storedSnapshot = nil
    }
}

public final class UserDefaultsNotificationQuietHoursPreferencesStore: NotificationQuietHoursPreferencesStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.notification_quiet_hours_preferences.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> NotificationQuietHoursPreferencesSnapshot? {
        guard let data = userDefaults.data(forKey: key) else {
            return nil
        }
        do {
            return try decoder.decode(NotificationQuietHoursPreferencesSnapshot.self, from: data)
        } catch {
            throw NotificationQuietHoursPreferencesError.corruptedData
        }
    }

    public func save(_ snapshot: NotificationQuietHoursPreferencesSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw NotificationQuietHoursPreferencesError.persistenceFailure(error.localizedDescription)
        }
    }

    public func clear() throws {
        userDefaults.removeObject(forKey: key)
    }
}

@MainActor
public final class NotificationQuietHoursPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: NotificationQuietHoursPreferencesSnapshot
    @Published public private(set) var error: NotificationQuietHoursPreferencesError?
    @Published public private(set) var isCorrupted: Bool = false

    private let store: NotificationQuietHoursPreferencesStore

    public init(store: NotificationQuietHoursPreferencesStore) {
        self.store = store
        do {
            self.snapshot = try store.load() ?? .default
        } catch let prefError as NotificationQuietHoursPreferencesError {
            self.snapshot = .default
            self.error = prefError
            if prefError == .corruptedData {
                self.isCorrupted = true
            }
        } catch {
            self.snapshot = .default
            self.error = .persistenceFailure(error.localizedDescription)
        }
    }

    @discardableResult
    public func setEnabled(_ enabled: Bool) -> Bool {
        update(
            NotificationQuietHoursPreferencesSnapshot(
                enabled: enabled,
                startHour: snapshot.startHour,
                endHour: snapshot.endHour,
                allowStreakUrgentBypass: snapshot.allowStreakUrgentBypass,
                muteSoundAndBadgeOnly: snapshot.muteSoundAndBadgeOnly
            )
        )
    }

    @discardableResult
    public func setStartHour(_ hour: Int) -> Bool {
        if isCorrupted {
            error = .corruptedData
            return false
        }
        guard QuietHoursHourBounds.isValid(hour) else {
            error = .invalidHour(hour)
            return false
        }
        return update(
            NotificationQuietHoursPreferencesSnapshot(
                enabled: snapshot.enabled,
                startHour: hour,
                endHour: snapshot.endHour,
                allowStreakUrgentBypass: snapshot.allowStreakUrgentBypass,
                muteSoundAndBadgeOnly: snapshot.muteSoundAndBadgeOnly
            )
        )
    }

    @discardableResult
    public func setEndHour(_ hour: Int) -> Bool {
        if isCorrupted {
            error = .corruptedData
            return false
        }
        guard QuietHoursHourBounds.isValid(hour) else {
            error = .invalidHour(hour)
            return false
        }
        return update(
            NotificationQuietHoursPreferencesSnapshot(
                enabled: snapshot.enabled,
                startHour: snapshot.startHour,
                endHour: hour,
                allowStreakUrgentBypass: snapshot.allowStreakUrgentBypass,
                muteSoundAndBadgeOnly: snapshot.muteSoundAndBadgeOnly
            )
        )
    }

    @discardableResult
    public func setAllowStreakUrgentBypass(_ enabled: Bool) -> Bool {
        update(
            NotificationQuietHoursPreferencesSnapshot(
                enabled: snapshot.enabled,
                startHour: snapshot.startHour,
                endHour: snapshot.endHour,
                allowStreakUrgentBypass: enabled,
                muteSoundAndBadgeOnly: snapshot.muteSoundAndBadgeOnly
            )
        )
    }

    @discardableResult
    public func setMuteSoundAndBadgeOnly(_ enabled: Bool) -> Bool {
        update(
            NotificationQuietHoursPreferencesSnapshot(
                enabled: snapshot.enabled,
                startHour: snapshot.startHour,
                endHour: snapshot.endHour,
                allowStreakUrgentBypass: snapshot.allowStreakUrgentBypass,
                muteSoundAndBadgeOnly: enabled
            )
        )
    }

    @discardableResult
    public func reset() -> Bool {
        do {
            try store.clear()
            snapshot = .default
            error = nil
            isCorrupted = false
            return true
        } catch let prefError as NotificationQuietHoursPreferencesError {
            error = prefError
            return false
        } catch {
            self.error = .persistenceFailure(error.localizedDescription)
            return false
        }
    }

    private func update(_ next: NotificationQuietHoursPreferencesSnapshot) -> Bool {
        if isCorrupted {
            error = .corruptedData
            return false
        }
        guard next != snapshot else {
            return true
        }
        do {
            try store.save(next)
            snapshot = next
            error = nil
            return true
        } catch let prefError as NotificationQuietHoursPreferencesError {
            error = prefError
            return false
        } catch {
            self.error = .persistenceFailure(error.localizedDescription)
            return false
        }
    }
}

#if canImport(SwiftUI)
import SwiftUI

public struct NotificationQuietHoursPreferencesErrorBannerView: View {
    public let error: NotificationQuietHoursPreferencesError
    public let onReset: () -> Void

    public init(error: NotificationQuietHoursPreferencesError, onReset: @escaping () -> Void) {
        self.error = error
        self.onReset = onReset
    }

    public var body: some View {
        HStack(spacing: 12) {
            Text(error.userMessage)
                .font(.footnote)
            Spacer()
            Button("Reset", action: onReset)
                .font(.footnote.weight(.semibold))
        }
        .padding(10)
    }
}

public struct NotificationQuietHoursPreferencesCardView: View {
    @ObservedObject private var controller: NotificationQuietHoursPreferencesController

    public init(controller: NotificationQuietHoursPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let error = controller.error {
                NotificationQuietHoursPreferencesErrorBannerView(error: error) {
                    _ = controller.reset()
                }
            }
            Toggle(
                "Enable Quiet Hours",
                isOn: Binding(
                    get: { controller.snapshot.enabled },
                    set: { _ = controller.setEnabled($0) }
                )
            )
            Stepper(
                "Start Hour: \(controller.snapshot.startHour):00",
                value: Binding(
                    get: { controller.snapshot.startHour },
                    set: { _ = controller.setStartHour($0) }
                ),
                in: QuietHoursHourBounds.minHour...QuietHoursHourBounds.maxHour
            )
            .disabled(!controller.snapshot.enabled)
            Stepper(
                "End Hour: \(controller.snapshot.endHour):00",
                value: Binding(
                    get: { controller.snapshot.endHour },
                    set: { _ = controller.setEndHour($0) }
                ),
                in: QuietHoursHourBounds.minHour...QuietHoursHourBounds.maxHour
            )
            .disabled(!controller.snapshot.enabled)
            Toggle(
                "Allow Urgent Streak Alerts",
                isOn: Binding(
                    get: { controller.snapshot.allowStreakUrgentBypass },
                    set: { _ = controller.setAllowStreakUrgentBypass($0) }
                )
            )
            .disabled(!controller.snapshot.enabled)
            Toggle(
                "Mute Sound & Badge Only",
                isOn: Binding(
                    get: { controller.snapshot.muteSoundAndBadgeOnly },
                    set: { _ = controller.setMuteSoundAndBadgeOnly($0) }
                )
            )
            .disabled(!controller.snapshot.enabled)
        }
    }
}
#endif
