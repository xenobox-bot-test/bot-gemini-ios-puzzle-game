import Foundation

public struct IdleReminderBannerSnapshot: Codable, Equatable, Sendable {
    public static let defaultDelaySeconds: Int = 30
    public static let supportedDelaySeconds: [Int] = [15, 30, 60, 120]

    public let isEnabled: Bool
    public let delaySeconds: Int
    public let shownCount: Int

    public init(
        isEnabled: Bool = true,
        delaySeconds: Int = Self.defaultDelaySeconds,
        shownCount: Int = 0
    ) {
        self.isEnabled = isEnabled
        self.delaySeconds = Self.supportedDelaySeconds.contains(delaySeconds)
            ? delaySeconds
            : Self.defaultDelaySeconds
        self.shownCount = max(0, shownCount)
    }

    public func shouldShowReminder(idleDurationSeconds: Int) -> Bool {
        isEnabled && idleDurationSeconds >= delaySeconds
    }

    public var statusLabel: String {
        isEnabled ? "Idle reminder: \(delaySeconds)s" : "Idle reminder off"
    }
}

public enum IdleReminderBannerError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Idle reminder settings could not be loaded."
        case .saveFailed:
            return "Idle reminder settings could not be saved."
        }
    }
}

public protocol IdleReminderBannerStore {
    func load() throws -> IdleReminderBannerSnapshot
    func save(_ snapshot: IdleReminderBannerSnapshot) throws
    func clear()
}

public final class InMemoryIdleReminderBannerStore: IdleReminderBannerStore {
    private var snapshot: IdleReminderBannerSnapshot

    public init(initialSnapshot: IdleReminderBannerSnapshot = IdleReminderBannerSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> IdleReminderBannerSnapshot {
        snapshot
    }

    public func save(_ snapshot: IdleReminderBannerSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = IdleReminderBannerSnapshot()
    }
}

public final class UserDefaultsIdleReminderBannerStore: IdleReminderBannerStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    private struct RawSnapshot: Decodable {
        let isEnabled: Bool
        let delaySeconds: Int
        let shownCount: Int
    }

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.idle_reminder_banner.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> IdleReminderBannerSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return IdleReminderBannerSnapshot()
        }
        do {
            let raw = try decoder.decode(RawSnapshot.self, from: data)
            guard IdleReminderBannerSnapshot.supportedDelaySeconds.contains(raw.delaySeconds),
                  raw.shownCount >= 0 else {
                throw IdleReminderBannerError.corruptedData
            }
            return IdleReminderBannerSnapshot(
                isEnabled: raw.isEnabled,
                delaySeconds: raw.delaySeconds,
                shownCount: raw.shownCount
            )
        } catch let error as IdleReminderBannerError {
            throw error
        } catch {
            throw IdleReminderBannerError.corruptedData
        }
    }

    public func save(_ snapshot: IdleReminderBannerSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw IdleReminderBannerError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class IdleReminderBannerController {
    private let store: IdleReminderBannerStore
    public private(set) var snapshot: IdleReminderBannerSnapshot
    public private(set) var lastError: IdleReminderBannerError?

    public init(store: IdleReminderBannerStore = InMemoryIdleReminderBannerStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as IdleReminderBannerError {
            self.snapshot = IdleReminderBannerSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = IdleReminderBannerSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func setEnabled(_ isEnabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled != isEnabled else {
            return false
        }
        return persist(IdleReminderBannerSnapshot(
            isEnabled: isEnabled,
            delaySeconds: snapshot.delaySeconds,
            shownCount: snapshot.shownCount
        ))
    }

    @discardableResult
    public func setDelaySeconds(_ seconds: Int) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard IdleReminderBannerSnapshot.supportedDelaySeconds.contains(seconds),
              snapshot.delaySeconds != seconds else {
            return false
        }
        return persist(IdleReminderBannerSnapshot(
            isEnabled: snapshot.isEnabled,
            delaySeconds: seconds,
            shownCount: snapshot.shownCount
        ))
    }

    @discardableResult
    public func recordReminderShown() -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        return persist(IdleReminderBannerSnapshot(
            isEnabled: true,
            delaySeconds: snapshot.delaySeconds,
            shownCount: snapshot.shownCount + 1
        ))
    }

    public func reset() {
        store.clear()
        snapshot = IdleReminderBannerSnapshot()
        lastError = nil
    }

    private func persist(_ updated: IdleReminderBannerSnapshot) -> Bool {
        do {
            try store.save(updated)
            snapshot = updated
            lastError = nil
            return true
        } catch let error as IdleReminderBannerError {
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

public enum IdleReminderBannerVisualState: String, Equatable, Sendable {
    case active
    case disabled
}

@available(macOS 11.0, iOS 14.0, *)
public struct IdleReminderBannerCardView: View {
    public let snapshot: IdleReminderBannerSnapshot
    public let onToggleEnabled: (() -> Void)?
    public let onSelectDelay: ((Int) -> Void)?

    public init(
        snapshot: IdleReminderBannerSnapshot,
        onToggleEnabled: (() -> Void)? = nil,
        onSelectDelay: ((Int) -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onToggleEnabled = onToggleEnabled
        self.onSelectDelay = onSelectDelay
    }

    public var visualState: IdleReminderBannerVisualState {
        snapshot.isEnabled ? .active : .disabled
    }

    public var accessibilitySummary: String {
        if snapshot.isEnabled {
            return "Idle reminder active after \(snapshot.delaySeconds) seconds. Shown \(snapshot.shownCount) times."
        }
        return "Idle reminder is turned off."
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Image(systemName: snapshot.isEnabled ? "bell.badge" : "bell.slash")
                    .foregroundColor(snapshot.isEnabled ? .accentColor : .secondary)
                Text(snapshot.statusLabel)
                    .font(.caption.weight(.semibold))
                Spacer()
                if let onToggleEnabled {
                    Button(snapshot.isEnabled ? "Off" : "On", action: onToggleEnabled)
                        .font(.caption2.weight(.semibold))
                }
            }
            if snapshot.isEnabled, let onSelectDelay {
                HStack(spacing: 6) {
                    ForEach(IdleReminderBannerSnapshot.supportedDelaySeconds, id: \.self) { seconds in
                        Button("\(seconds)s") {
                            onSelectDelay(seconds)
                        }
                        .font(.caption2.monospacedDigit().weight(snapshot.delaySeconds == seconds ? .bold : .regular))
                    }
                }
            }
        }
        .padding(10)
        .background(Color.secondary.opacity(0.08))
        .cornerRadius(10)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text(accessibilitySummary))
    }
}

@available(macOS 11.0, iOS 14.0, *)
public struct IdleReminderBannerErrorView: View {
    public let error: IdleReminderBannerError
    public let onReset: (() -> Void)?

    public init(error: IdleReminderBannerError, onReset: (() -> Void)? = nil) {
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
    }
}
#endif
