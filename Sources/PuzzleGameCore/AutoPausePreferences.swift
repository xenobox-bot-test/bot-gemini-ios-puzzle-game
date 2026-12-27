import Foundation

public enum AutoPauseTrigger: String, Codable, CaseIterable, Equatable, Hashable, Sendable, Identifiable {
    case appBackground
    case systemInterruption
    case idleTimeout
    case lowBattery

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .appBackground:
            return "App Backgrounded"
        case .systemInterruption:
            return "System Interruption"
        case .idleTimeout:
            return "Idle Timeout"
        case .lowBattery:
            return "Low Battery Alert"
        }
    }
}

public enum AutoPauseIdleTimeoutBounds {
    public static let minSeconds: Int = 15
    public static let maxSeconds: Int = 300
    public static let defaultSeconds: Int = 60
    public static let stepSeconds: Int = 15

    public static func isValid(_ value: Int) -> Bool {
        value >= minSeconds && value <= maxSeconds && value % stepSeconds == 0
    }
}

public struct AutoPausePreferencesSnapshot: Codable, Equatable, Sendable {
    public let pauseOnAppBackground: Bool
    public let pauseOnSystemInterruption: Bool
    public let pauseOnIdleTimeout: Bool
    public let idleTimeoutSeconds: Int
    public let pauseOnLowBattery: Bool

    public init(
        pauseOnAppBackground: Bool = true,
        pauseOnSystemInterruption: Bool = true,
        pauseOnIdleTimeout: Bool = false,
        idleTimeoutSeconds: Int = AutoPauseIdleTimeoutBounds.defaultSeconds,
        pauseOnLowBattery: Bool = false
    ) {
        self.pauseOnAppBackground = pauseOnAppBackground
        self.pauseOnSystemInterruption = pauseOnSystemInterruption
        self.pauseOnIdleTimeout = pauseOnIdleTimeout
        let clamped = min(
            AutoPauseIdleTimeoutBounds.maxSeconds,
            max(AutoPauseIdleTimeoutBounds.minSeconds, idleTimeoutSeconds)
        )
        let rounded = (clamped / AutoPauseIdleTimeoutBounds.stepSeconds) * AutoPauseIdleTimeoutBounds.stepSeconds
        self.idleTimeoutSeconds = max(AutoPauseIdleTimeoutBounds.minSeconds, rounded)
        self.pauseOnLowBattery = pauseOnLowBattery
    }

    private enum CodingKeys: String, CodingKey {
        case pauseOnAppBackground
        case pauseOnSystemInterruption
        case pauseOnIdleTimeout
        case idleTimeoutSeconds
        case pauseOnLowBattery
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let timeout = try container.decode(Int.self, forKey: .idleTimeoutSeconds)
        guard AutoPauseIdleTimeoutBounds.isValid(timeout) else {
            throw DecodingError.dataCorruptedError(
                forKey: .idleTimeoutSeconds,
                in: container,
                debugDescription: "idleTimeoutSeconds out of bounds or not aligned to step"
            )
        }
        self.pauseOnAppBackground = try container.decode(Bool.self, forKey: .pauseOnAppBackground)
        self.pauseOnSystemInterruption = try container.decode(Bool.self, forKey: .pauseOnSystemInterruption)
        self.pauseOnIdleTimeout = try container.decode(Bool.self, forKey: .pauseOnIdleTimeout)
        self.idleTimeoutSeconds = timeout
        self.pauseOnLowBattery = try container.decode(Bool.self, forKey: .pauseOnLowBattery)
    }

    public static let `default` = AutoPausePreferencesSnapshot()

    public var enabledTriggers: [AutoPauseTrigger] {
        var result: [AutoPauseTrigger] = []
        if pauseOnAppBackground { result.append(.appBackground) }
        if pauseOnSystemInterruption { result.append(.systemInterruption) }
        if pauseOnIdleTimeout { result.append(.idleTimeout) }
        if pauseOnLowBattery { result.append(.lowBattery) }
        return result
    }

    public func shouldAutoPause(trigger: AutoPauseTrigger, idleElapsedSeconds: Int = 0) -> Bool {
        switch trigger {
        case .appBackground:
            return pauseOnAppBackground
        case .systemInterruption:
            return pauseOnSystemInterruption
        case .idleTimeout:
            guard pauseOnIdleTimeout, idleElapsedSeconds >= 0 else {
                return false
            }
            return idleElapsedSeconds >= idleTimeoutSeconds
        case .lowBattery:
            return pauseOnLowBattery
        }
    }
}

public enum AutoPausePreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case invalidIdleTimeout(Int)
    case persistenceFailure(String)

    public var userMessage: String {
        switch self {
        case .corruptedData:
            return "Saved auto-pause preferences could not be read. Reset to defaults to continue."
        case .invalidIdleTimeout(let seconds):
            return "Idle timeout \(seconds)s must be between \(AutoPauseIdleTimeoutBounds.minSeconds)s and \(AutoPauseIdleTimeoutBounds.maxSeconds)s in \(AutoPauseIdleTimeoutBounds.stepSeconds)s steps."
        case .persistenceFailure(let detail):
            return "Could not save auto-pause preferences: \(detail)"
        }
    }
}

public protocol AutoPausePreferencesStore: AnyObject {
    func load() throws -> AutoPausePreferencesSnapshot?
    func save(_ snapshot: AutoPausePreferencesSnapshot) throws
    func clear() throws
}

public final class InMemoryAutoPausePreferencesStore: AutoPausePreferencesStore {
    public var storedSnapshot: AutoPausePreferencesSnapshot?
    public var loadError: AutoPausePreferencesError?
    public var saveError: AutoPausePreferencesError?
    public var clearError: AutoPausePreferencesError?
    public private(set) var saveCallCount: Int = 0

    public init(initial: AutoPausePreferencesSnapshot? = nil) {
        self.storedSnapshot = initial
    }

    public func load() throws -> AutoPausePreferencesSnapshot? {
        if let loadError {
            throw loadError
        }
        return storedSnapshot
    }

    public func save(_ snapshot: AutoPausePreferencesSnapshot) throws {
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

public final class UserDefaultsAutoPausePreferencesStore: AutoPausePreferencesStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.auto_pause_preferences.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> AutoPausePreferencesSnapshot? {
        guard let data = userDefaults.data(forKey: key) else {
            return nil
        }
        do {
            return try decoder.decode(AutoPausePreferencesSnapshot.self, from: data)
        } catch {
            throw AutoPausePreferencesError.corruptedData
        }
    }

    public func save(_ snapshot: AutoPausePreferencesSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw AutoPausePreferencesError.persistenceFailure(error.localizedDescription)
        }
    }

    public func clear() throws {
        userDefaults.removeObject(forKey: key)
    }
}

@MainActor
public final class AutoPausePreferencesController: ObservableObject {
    @Published public private(set) var snapshot: AutoPausePreferencesSnapshot
    @Published public private(set) var error: AutoPausePreferencesError?
    @Published public private(set) var isCorrupted: Bool = false

    private let store: AutoPausePreferencesStore

    public init(store: AutoPausePreferencesStore) {
        self.store = store
        do {
            self.snapshot = try store.load() ?? .default
        } catch let prefError as AutoPausePreferencesError {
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
    public func setPauseOnAppBackground(_ enabled: Bool) -> Bool {
        update(
            AutoPausePreferencesSnapshot(
                pauseOnAppBackground: enabled,
                pauseOnSystemInterruption: snapshot.pauseOnSystemInterruption,
                pauseOnIdleTimeout: snapshot.pauseOnIdleTimeout,
                idleTimeoutSeconds: snapshot.idleTimeoutSeconds,
                pauseOnLowBattery: snapshot.pauseOnLowBattery
            )
        )
    }

    @discardableResult
    public func setPauseOnSystemInterruption(_ enabled: Bool) -> Bool {
        update(
            AutoPausePreferencesSnapshot(
                pauseOnAppBackground: snapshot.pauseOnAppBackground,
                pauseOnSystemInterruption: enabled,
                pauseOnIdleTimeout: snapshot.pauseOnIdleTimeout,
                idleTimeoutSeconds: snapshot.idleTimeoutSeconds,
                pauseOnLowBattery: snapshot.pauseOnLowBattery
            )
        )
    }

    @discardableResult
    public func setPauseOnIdleTimeout(_ enabled: Bool) -> Bool {
        update(
            AutoPausePreferencesSnapshot(
                pauseOnAppBackground: snapshot.pauseOnAppBackground,
                pauseOnSystemInterruption: snapshot.pauseOnSystemInterruption,
                pauseOnIdleTimeout: enabled,
                idleTimeoutSeconds: snapshot.idleTimeoutSeconds,
                pauseOnLowBattery: snapshot.pauseOnLowBattery
            )
        )
    }

    @discardableResult
    public func setIdleTimeoutSeconds(_ seconds: Int) -> Bool {
        if isCorrupted {
            error = .corruptedData
            return false
        }
        guard AutoPauseIdleTimeoutBounds.isValid(seconds) else {
            error = .invalidIdleTimeout(seconds)
            return false
        }
        return update(
            AutoPausePreferencesSnapshot(
                pauseOnAppBackground: snapshot.pauseOnAppBackground,
                pauseOnSystemInterruption: snapshot.pauseOnSystemInterruption,
                pauseOnIdleTimeout: snapshot.pauseOnIdleTimeout,
                idleTimeoutSeconds: seconds,
                pauseOnLowBattery: snapshot.pauseOnLowBattery
            )
        )
    }

    @discardableResult
    public func setPauseOnLowBattery(_ enabled: Bool) -> Bool {
        update(
            AutoPausePreferencesSnapshot(
                pauseOnAppBackground: snapshot.pauseOnAppBackground,
                pauseOnSystemInterruption: snapshot.pauseOnSystemInterruption,
                pauseOnIdleTimeout: snapshot.pauseOnIdleTimeout,
                idleTimeoutSeconds: snapshot.idleTimeoutSeconds,
                pauseOnLowBattery: enabled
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
        } catch let prefError as AutoPausePreferencesError {
            error = prefError
            return false
        } catch {
            self.error = .persistenceFailure(error.localizedDescription)
            return false
        }
    }

    private func update(_ next: AutoPausePreferencesSnapshot) -> Bool {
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
        } catch let prefError as AutoPausePreferencesError {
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

public struct AutoPausePreferencesErrorBannerView: View {
    public let error: AutoPausePreferencesError
    public let onReset: () -> Void

    public init(error: AutoPausePreferencesError, onReset: @escaping () -> Void) {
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

public struct AutoPausePreferencesCardView: View {
    @ObservedObject private var controller: AutoPausePreferencesController

    public init(controller: AutoPausePreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let error = controller.error {
                AutoPausePreferencesErrorBannerView(error: error) {
                    _ = controller.reset()
                }
            }
            Toggle(
                "Pause When Backgrounded",
                isOn: Binding(
                    get: { controller.snapshot.pauseOnAppBackground },
                    set: { _ = controller.setPauseOnAppBackground($0) }
                )
            )
            Toggle(
                "Pause on System Interruption",
                isOn: Binding(
                    get: { controller.snapshot.pauseOnSystemInterruption },
                    set: { _ = controller.setPauseOnSystemInterruption($0) }
                )
            )
            Toggle(
                "Pause on Idle Timeout",
                isOn: Binding(
                    get: { controller.snapshot.pauseOnIdleTimeout },
                    set: { _ = controller.setPauseOnIdleTimeout($0) }
                )
            )
            Stepper(
                "Idle Timeout: \(controller.snapshot.idleTimeoutSeconds)s",
                value: Binding(
                    get: { controller.snapshot.idleTimeoutSeconds },
                    set: { _ = controller.setIdleTimeoutSeconds($0) }
                ),
                in: AutoPauseIdleTimeoutBounds.minSeconds...AutoPauseIdleTimeoutBounds.maxSeconds,
                step: AutoPauseIdleTimeoutBounds.stepSeconds
            )
            .disabled(!controller.snapshot.pauseOnIdleTimeout)
            Toggle(
                "Pause on Low Battery",
                isOn: Binding(
                    get: { controller.snapshot.pauseOnLowBattery },
                    set: { _ = controller.setPauseOnLowBattery($0) }
                )
            )
        }
    }
}
#endif
