import Foundation

public enum RestReminderInterval: Int, Codable, CaseIterable, Equatable, Sendable {
    case fifteenMinutes = 15
    case thirtyMinutes = 30
    case fortyFiveMinutes = 45
    case sixtyMinutes = 60

    public var label: String {
        "\(rawValue)m"
    }

    public var seconds: Double {
        Double(rawValue * 60)
    }
}

public struct RestReminderSnapshot: Codable, Equatable, Sendable {
    public let isEnabled: Bool
    public let interval: RestReminderInterval
    public let continuousPlaySeconds: Double
    public let breaksTaken: Int

    public init(
        isEnabled: Bool = false,
        interval: RestReminderInterval = .thirtyMinutes,
        continuousPlaySeconds: Double = 0,
        breaksTaken: Int = 0
    ) {
        self.isEnabled = isEnabled
        self.interval = interval
        self.continuousPlaySeconds = max(0, continuousPlaySeconds)
        self.breaksTaken = max(0, breaksTaken)
    }

    public var isReminderDue: Bool {
        isEnabled && continuousPlaySeconds >= interval.seconds
    }

    public var progressFraction: Double {
        guard interval.seconds > 0 else { return 0 }
        return min(1.0, max(0.0, continuousPlaySeconds / interval.seconds))
    }
}

public enum RestReminderError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed
    case invalidDuration

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Rest reminder settings could not be loaded."
        case .saveFailed:
            return "Rest reminder settings could not be saved."
        case .invalidDuration:
            return "Elapsed play duration must be greater than zero."
        }
    }
}

public protocol RestReminderStore {
    func load() throws -> RestReminderSnapshot
    func save(_ snapshot: RestReminderSnapshot) throws
    func clear()
}

public final class InMemoryRestReminderStore: RestReminderStore {
    private var snapshot: RestReminderSnapshot

    public init(initialSnapshot: RestReminderSnapshot = RestReminderSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> RestReminderSnapshot {
        snapshot
    }

    public func save(_ snapshot: RestReminderSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = RestReminderSnapshot()
    }
}

public final class UserDefaultsRestReminderStore: RestReminderStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.rest_reminder.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> RestReminderSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return RestReminderSnapshot()
        }
        do {
            return try decoder.decode(RestReminderSnapshot.self, from: data)
        } catch {
            throw RestReminderError.corruptedData
        }
    }

    public func save(_ snapshot: RestReminderSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw RestReminderError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class RestReminderController {
    private let store: RestReminderStore
    public private(set) var snapshot: RestReminderSnapshot
    public private(set) var lastError: RestReminderError?

    public init(store: RestReminderStore = InMemoryRestReminderStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as RestReminderError {
            self.snapshot = RestReminderSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = RestReminderSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func setEnabled(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled != enabled else {
            return false
        }
        let updated = RestReminderSnapshot(
            isEnabled: enabled,
            interval: snapshot.interval,
            continuousPlaySeconds: snapshot.continuousPlaySeconds,
            breaksTaken: snapshot.breaksTaken
        )
        return persist(updated)
    }

    @discardableResult
    public func selectInterval(_ interval: RestReminderInterval) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.interval != interval else {
            return false
        }
        let updated = RestReminderSnapshot(
            isEnabled: snapshot.isEnabled,
            interval: interval,
            continuousPlaySeconds: snapshot.continuousPlaySeconds,
            breaksTaken: snapshot.breaksTaken
        )
        return persist(updated)
    }

    @discardableResult
    public func recordPlayDuration(_ seconds: Double) -> Bool {
        guard seconds > 0 else {
            lastError = .invalidDuration
            return false
        }
        guard lastError != .corruptedData else {
            return false
        }
        let updated = RestReminderSnapshot(
            isEnabled: snapshot.isEnabled,
            interval: snapshot.interval,
            continuousPlaySeconds: snapshot.continuousPlaySeconds + seconds,
            breaksTaken: snapshot.breaksTaken
        )
        return persist(updated)
    }

    @discardableResult
    public func acknowledgeBreak() -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        let updated = RestReminderSnapshot(
            isEnabled: snapshot.isEnabled,
            interval: snapshot.interval,
            continuousPlaySeconds: 0,
            breaksTaken: snapshot.breaksTaken + 1
        )
        return persist(updated)
    }

    public func reset() {
        store.clear()
        snapshot = RestReminderSnapshot()
        lastError = nil
    }

    private func persist(_ updated: RestReminderSnapshot) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        do {
            try store.save(updated)
            snapshot = updated
            lastError = nil
            return true
        } catch let error as RestReminderError {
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

public enum RestReminderVisualState: String, Equatable, Sendable {
    case off
    case tracking
    case due
}

@available(macOS 11.0, iOS 14.0, *)
public struct RestReminderCardView: View {
    public let snapshot: RestReminderSnapshot
    public let onAcknowledgeBreak: (() -> Void)?

    public init(snapshot: RestReminderSnapshot, onAcknowledgeBreak: (() -> Void)? = nil) {
        self.snapshot = snapshot
        self.onAcknowledgeBreak = onAcknowledgeBreak
    }

    public var visualState: RestReminderVisualState {
        guard snapshot.isEnabled else { return .off }
        return snapshot.isReminderDue ? .due : .tracking
    }

    public var accessibilitySummary: String {
        switch visualState {
        case .off:
            return "Rest reminder off"
        case .tracking:
            return "Rest reminder active every \(snapshot.interval.label), \(snapshot.breaksTaken) breaks taken"
        case .due:
            return "Time for a short break after \(snapshot.interval.label) of play"
        }
    }

    public var accessibilityHintText: String {
        visualState == .due
            ? "Take a break and tap Done to reset the reminder timer."
            : "Enable reminders to pace longer puzzle sessions."
    }

    public var body: some View {
        HStack(spacing: 10) {
            Image(systemName: visualState == .due ? "cup.and.saucer.fill" : "timer")
                .foregroundColor(visualState == .due ? .orange : (visualState == .tracking ? .blue : .secondary))
            VStack(alignment: .leading, spacing: 2) {
                Text("Rest Reminder")
                    .font(.caption.weight(.semibold))
                Text(visualState == .off ? "Disabled" : (visualState == .due ? "Break recommended" : "Every \(snapshot.interval.label)"))
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
            Spacer()
            if visualState == .due, let onAcknowledgeBreak {
                Button("Break Done", action: onAcknowledgeBreak)
                    .font(.caption2.weight(.semibold))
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
public struct RestReminderErrorBannerView: View {
    public let error: RestReminderError
    public let onReset: (() -> Void)?

    public init(error: RestReminderError, onReset: (() -> Void)? = nil) {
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
        .accessibilityHint(Text("Activate Reset to restore default rest reminder settings."))
    }
}
#endif
