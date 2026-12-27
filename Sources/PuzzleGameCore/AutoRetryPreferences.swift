import Foundation

public enum AutoRetryBounds {
    public static let minCountdownSeconds: Int = 2
    public static let maxCountdownSeconds: Int = 10
    public static let defaultCountdownSeconds: Int = 4
    public static let minLowScoreThreshold: Int = 0
    public static let maxLowScoreThreshold: Int = 10_000
    public static let defaultLowScoreThreshold: Int = 500

    public static func isValidCountdownSeconds(_ value: Int) -> Bool {
        value >= minCountdownSeconds && value <= maxCountdownSeconds
    }

    public static func clampCountdownSeconds(_ value: Int) -> Int {
        Swift.min(maxCountdownSeconds, Swift.max(minCountdownSeconds, value))
    }

    public static func isValidLowScoreThreshold(_ value: Int) -> Bool {
        value >= minLowScoreThreshold && value <= maxLowScoreThreshold
    }

    public static func clampLowScoreThreshold(_ value: Int) -> Int {
        Swift.min(maxLowScoreThreshold, Swift.max(minLowScoreThreshold, value))
    }
}

public enum AutoRetryScope: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case disabled
    case lowScoreOnly
    case always

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .disabled:
            return "Off"
        case .lowScoreOnly:
            return "Low Score Runs Only"
        case .always:
            return "Always After Game Over"
        }
    }
}

public struct AutoRetryPreferencesSnapshot: Codable, Equatable, Sendable {
    public let scope: AutoRetryScope
    public let countdownSeconds: Int
    public let maxLowScoreThreshold: Int
    public let skipOnNewBest: Bool
    public let cancelOnTap: Bool

    public init(
        scope: AutoRetryScope = .disabled,
        countdownSeconds: Int = AutoRetryBounds.defaultCountdownSeconds,
        maxLowScoreThreshold: Int = AutoRetryBounds.defaultLowScoreThreshold,
        skipOnNewBest: Bool = true,
        cancelOnTap: Bool = true
    ) {
        self.scope = scope
        self.countdownSeconds = AutoRetryBounds.clampCountdownSeconds(countdownSeconds)
        self.maxLowScoreThreshold = AutoRetryBounds.clampLowScoreThreshold(maxLowScoreThreshold)
        self.skipOnNewBest = skipOnNewBest
        self.cancelOnTap = cancelOnTap
    }

    private enum CodingKeys: String, CodingKey {
        case scope
        case countdownSeconds
        case maxLowScoreThreshold
        case skipOnNewBest
        case cancelOnTap
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let decodedCountdown = try container.decode(Int.self, forKey: .countdownSeconds)
        guard AutoRetryBounds.isValidCountdownSeconds(decodedCountdown) else {
            throw DecodingError.dataCorruptedError(
                forKey: .countdownSeconds,
                in: container,
                debugDescription: "countdownSeconds must be between 2 and 10"
            )
        }
        let decodedThreshold = try container.decode(Int.self, forKey: .maxLowScoreThreshold)
        guard AutoRetryBounds.isValidLowScoreThreshold(decodedThreshold) else {
            throw DecodingError.dataCorruptedError(
                forKey: .maxLowScoreThreshold,
                in: container,
                debugDescription: "maxLowScoreThreshold must be between 0 and 10000"
            )
        }
        self.scope = try container.decode(AutoRetryScope.self, forKey: .scope)
        self.countdownSeconds = decodedCountdown
        self.maxLowScoreThreshold = decodedThreshold
        self.skipOnNewBest = try container.decode(Bool.self, forKey: .skipOnNewBest)
        self.cancelOnTap = try container.decode(Bool.self, forKey: .cancelOnTap)
    }

    public static let `default` = AutoRetryPreferencesSnapshot()

    public func shouldAutoRetry(score: Int, isNewBest: Bool) -> Bool {
        guard !(skipOnNewBest && isNewBest) else {
            return false
        }
        switch scope {
        case .disabled:
            return false
        case .lowScoreOnly:
            return score >= 0 && score <= maxLowScoreThreshold
        case .always:
            return true
        }
    }
}

public enum AutoRetryPreferencesError: Error, Equatable, Sendable {
    case loadFailed(String)
    case saveFailed(String)
    case corruptedData(String)

    public var message: String {
        switch self {
        case .loadFailed(let detail):
            return "Failed to load auto-retry preferences: \(detail)"
        case .saveFailed(let detail):
            return "Failed to save auto-retry preferences: \(detail)"
        case .corruptedData(let detail):
            return "Auto-retry preferences were corrupted: \(detail)"
        }
    }
}

public protocol AutoRetryPreferencesStore: AnyObject {
    func load() throws -> AutoRetryPreferencesSnapshot?
    func save(_ snapshot: AutoRetryPreferencesSnapshot) throws
    func clear() throws
}

public final class InMemoryAutoRetryPreferencesStore: AutoRetryPreferencesStore {
    public private(set) var storedSnapshot: AutoRetryPreferencesSnapshot?
    public private(set) var saveCallCount: Int = 0
    public private(set) var clearCallCount: Int = 0
    public var forcedLoadError: AutoRetryPreferencesError?
    public var forcedSaveError: AutoRetryPreferencesError?

    public init(initialSnapshot: AutoRetryPreferencesSnapshot? = nil) {
        self.storedSnapshot = initialSnapshot
    }

    public func load() throws -> AutoRetryPreferencesSnapshot? {
        if let forcedLoadError {
            throw forcedLoadError
        }
        return storedSnapshot
    }

    public func save(_ snapshot: AutoRetryPreferencesSnapshot) throws {
        if let forcedSaveError {
            throw forcedSaveError
        }
        saveCallCount += 1
        storedSnapshot = snapshot
    }

    public func clear() throws {
        clearCallCount += 1
        storedSnapshot = nil
    }
}

public final class UserDefaultsAutoRetryPreferencesStore: AutoRetryPreferencesStore {
    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = "com.puzzlegame.autoRetryPreferences.v1"
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() throws -> AutoRetryPreferencesSnapshot? {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return nil
        }
        do {
            return try decoder.decode(AutoRetryPreferencesSnapshot.self, from: data)
        } catch {
            throw AutoRetryPreferencesError.corruptedData(error.localizedDescription)
        }
    }

    public func save(_ snapshot: AutoRetryPreferencesSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: storageKey)
        } catch {
            throw AutoRetryPreferencesError.saveFailed(error.localizedDescription)
        }
    }

    public func clear() throws {
        userDefaults.removeObject(forKey: storageKey)
    }
}

@MainActor
public final class AutoRetryPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: AutoRetryPreferencesSnapshot
    @Published public private(set) var error: AutoRetryPreferencesError?

    private let store: AutoRetryPreferencesStore

    public init(store: AutoRetryPreferencesStore) {
        self.store = store
        do {
            if let loaded = try store.load() {
                self.snapshot = loaded
                self.error = nil
            } else {
                self.snapshot = .default
                self.error = nil
            }
        } catch let prefError as AutoRetryPreferencesError {
            self.snapshot = .default
            self.error = prefError
        } catch {
            self.snapshot = .default
            self.error = .loadFailed(error.localizedDescription)
        }
    }

    @discardableResult
    public func setScope(_ scope: AutoRetryScope) -> Bool {
        apply(
            AutoRetryPreferencesSnapshot(
                scope: scope,
                countdownSeconds: snapshot.countdownSeconds,
                maxLowScoreThreshold: snapshot.maxLowScoreThreshold,
                skipOnNewBest: snapshot.skipOnNewBest,
                cancelOnTap: snapshot.cancelOnTap
            )
        )
    }

    @discardableResult
    public func setCountdownSeconds(_ seconds: Int) -> Bool {
        apply(
            AutoRetryPreferencesSnapshot(
                scope: snapshot.scope,
                countdownSeconds: seconds,
                maxLowScoreThreshold: snapshot.maxLowScoreThreshold,
                skipOnNewBest: snapshot.skipOnNewBest,
                cancelOnTap: snapshot.cancelOnTap
            )
        )
    }

    @discardableResult
    public func setMaxLowScoreThreshold(_ threshold: Int) -> Bool {
        apply(
            AutoRetryPreferencesSnapshot(
                scope: snapshot.scope,
                countdownSeconds: snapshot.countdownSeconds,
                maxLowScoreThreshold: threshold,
                skipOnNewBest: snapshot.skipOnNewBest,
                cancelOnTap: snapshot.cancelOnTap
            )
        )
    }

    @discardableResult
    public func setSkipOnNewBest(_ skip: Bool) -> Bool {
        apply(
            AutoRetryPreferencesSnapshot(
                scope: snapshot.scope,
                countdownSeconds: snapshot.countdownSeconds,
                maxLowScoreThreshold: snapshot.maxLowScoreThreshold,
                skipOnNewBest: skip,
                cancelOnTap: snapshot.cancelOnTap
            )
        )
    }

    @discardableResult
    public func setCancelOnTap(_ cancel: Bool) -> Bool {
        apply(
            AutoRetryPreferencesSnapshot(
                scope: snapshot.scope,
                countdownSeconds: snapshot.countdownSeconds,
                maxLowScoreThreshold: snapshot.maxLowScoreThreshold,
                skipOnNewBest: snapshot.skipOnNewBest,
                cancelOnTap: cancel
            )
        )
    }

    @discardableResult
    public func reset() -> Bool {
        do {
            try store.clear()
            snapshot = .default
            error = nil
            return true
        } catch let prefError as AutoRetryPreferencesError {
            error = prefError
            return false
        } catch {
            self.error = .saveFailed(error.localizedDescription)
            return false
        }
    }

    public func clearError() {
        error = nil
    }

    private func apply(_ candidate: AutoRetryPreferencesSnapshot) -> Bool {
        if candidate == snapshot {
            return true
        }
        do {
            try store.save(candidate)
            snapshot = candidate
            error = nil
            return true
        } catch let prefError as AutoRetryPreferencesError {
            error = prefError
            return false
        } catch {
            self.error = .saveFailed(error.localizedDescription)
            return false
        }
    }
}

#if canImport(SwiftUI)
import SwiftUI

public struct AutoRetryPreferencesErrorBannerView: View {
    public let error: AutoRetryPreferencesError
    public let onReset: () -> Void

    public init(error: AutoRetryPreferencesError, onReset: @escaping () -> Void) {
        self.error = error
        self.onReset = onReset
    }

    public var body: some View {
        HStack(alignment: .center, spacing: 12) {
            Text(error.message)
                .font(.footnote)
                .foregroundColor(.red)
            Spacer()
            Button("Reset", action: onReset)
                .font(.footnote.weight(.semibold))
        }
        .padding(10)
        .background(Color.red.opacity(0.08))
        .cornerRadius(8)
    }
}

public struct AutoRetryPreferencesCardView: View {
    @ObservedObject private var controller: AutoRetryPreferencesController

    public init(controller: AutoRetryPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let error = controller.error {
                AutoRetryPreferencesErrorBannerView(error: error) {
                    _ = controller.reset()
                }
            }
            Picker(
                "Auto-Retry",
                selection: Binding(
                    get: { controller.snapshot.scope },
                    set: { _ = controller.setScope($0) }
                )
            ) {
                ForEach(AutoRetryScope.allCases) { scope in
                    Text(scope.displayName).tag(scope)
                }
            }
            Stepper(
                "Countdown: \(controller.snapshot.countdownSeconds)s",
                value: Binding(
                    get: { controller.snapshot.countdownSeconds },
                    set: { _ = controller.setCountdownSeconds($0) }
                ),
                in: AutoRetryBounds.minCountdownSeconds...AutoRetryBounds.maxCountdownSeconds
            )
            .disabled(controller.snapshot.scope == .disabled)
            Stepper(
                "Low Score Threshold: \(controller.snapshot.maxLowScoreThreshold)",
                value: Binding(
                    get: { controller.snapshot.maxLowScoreThreshold },
                    set: { _ = controller.setMaxLowScoreThreshold($0) }
                ),
                in: AutoRetryBounds.minLowScoreThreshold...AutoRetryBounds.maxLowScoreThreshold,
                step: 100
            )
            .disabled(controller.snapshot.scope != .lowScoreOnly)
            Toggle(
                "Skip Auto-Retry on New Best",
                isOn: Binding(
                    get: { controller.snapshot.skipOnNewBest },
                    set: { _ = controller.setSkipOnNewBest($0) }
                )
            )
            .disabled(controller.snapshot.scope == .disabled)
            Toggle(
                "Cancel Countdown on Tap",
                isOn: Binding(
                    get: { controller.snapshot.cancelOnTap },
                    set: { _ = controller.setCancelOnTap($0) }
                )
            )
            .disabled(controller.snapshot.scope == .disabled)
        }
    }
}
#endif
