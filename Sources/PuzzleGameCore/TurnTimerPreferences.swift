import Foundation

public enum TurnTimerBounds {
    public static let minSecondsPerMove: Int = 5
    public static let maxSecondsPerMove: Int = 60
    public static let defaultSecondsPerMove: Int = 15
    public static let minWarningThresholdSeconds: Int = 2
    public static let maxWarningThresholdSeconds: Int = 15
    public static let defaultWarningThresholdSeconds: Int = 5

    public static func isValidSecondsPerMove(_ value: Int) -> Bool {
        value >= minSecondsPerMove && value <= maxSecondsPerMove
    }

    public static func clampSecondsPerMove(_ value: Int) -> Int {
        Swift.min(maxSecondsPerMove, Swift.max(minSecondsPerMove, value))
    }

    public static func isValidWarningThresholdSeconds(_ value: Int) -> Bool {
        value >= minWarningThresholdSeconds && value <= maxWarningThresholdSeconds
    }

    public static func maxWarningThreshold(forSecondsPerMove secondsPerMove: Int) -> Int {
        Swift.min(maxWarningThresholdSeconds, Swift.max(minWarningThresholdSeconds, secondsPerMove - 1))
    }

    public static func clampWarningThresholdSeconds(_ value: Int, secondsPerMove: Int) -> Int {
        let upperBound = maxWarningThreshold(forSecondsPerMove: secondsPerMove)
        return Swift.min(upperBound, Swift.max(minWarningThresholdSeconds, value))
    }
}

public enum TurnTimeoutBehavior: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case pauseAndWarn
    case autoMoveRandom
    case endRun

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .pauseAndWarn:
            return "Pause & Warn"
        case .autoMoveRandom:
            return "Auto-Move"
        case .endRun:
            return "End Run"
        }
    }
}

public enum TurnTimerStatus: String, Equatable, Sendable {
    case disabled
    case normal
    case warning
    case expired
}

public struct TurnTimerPreferencesSnapshot: Codable, Equatable, Sendable {
    public let isEnabled: Bool
    public let secondsPerMove: Int
    public let warningThresholdSeconds: Int
    public let timeoutBehavior: TurnTimeoutBehavior
    public let playWarningHaptic: Bool
    public let pauseWhileBackgrounded: Bool

    public init(
        isEnabled: Bool = false,
        secondsPerMove: Int = TurnTimerBounds.defaultSecondsPerMove,
        warningThresholdSeconds: Int = TurnTimerBounds.defaultWarningThresholdSeconds,
        timeoutBehavior: TurnTimeoutBehavior = .pauseAndWarn,
        playWarningHaptic: Bool = true,
        pauseWhileBackgrounded: Bool = true
    ) {
        let clampedMove = TurnTimerBounds.clampSecondsPerMove(secondsPerMove)
        self.isEnabled = isEnabled
        self.secondsPerMove = clampedMove
        self.warningThresholdSeconds = TurnTimerBounds.clampWarningThresholdSeconds(
            warningThresholdSeconds,
            secondsPerMove: clampedMove
        )
        self.timeoutBehavior = timeoutBehavior
        self.playWarningHaptic = playWarningHaptic
        self.pauseWhileBackgrounded = pauseWhileBackgrounded
    }

    public static let `default` = TurnTimerPreferencesSnapshot()

    public func evaluate(remainingSeconds: Int) -> TurnTimerStatus {
        guard isEnabled else {
            return .disabled
        }
        if remainingSeconds <= 0 {
            return .expired
        }
        if remainingSeconds <= warningThresholdSeconds {
            return .warning
        }
        return .normal
    }

    public func validated() -> TurnTimerPreferencesSnapshot {
        TurnTimerPreferencesSnapshot(
            isEnabled: isEnabled,
            secondsPerMove: secondsPerMove,
            warningThresholdSeconds: warningThresholdSeconds,
            timeoutBehavior: timeoutBehavior,
            playWarningHaptic: playWarningHaptic,
            pauseWhileBackgrounded: pauseWhileBackgrounded
        )
    }

    private enum CodingKeys: String, CodingKey {
        case isEnabled
        case secondsPerMove
        case warningThresholdSeconds
        case timeoutBehavior
        case playWarningHaptic
        case pauseWhileBackgrounded
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let isEnabled = try container.decodeIfPresent(Bool.self, forKey: .isEnabled) ?? false
        let secondsPerMove = try container.decodeIfPresent(Int.self, forKey: .secondsPerMove)
            ?? TurnTimerBounds.defaultSecondsPerMove
        let warningThresholdSeconds = try container.decodeIfPresent(Int.self, forKey: .warningThresholdSeconds)
            ?? TurnTimerBounds.defaultWarningThresholdSeconds
        let timeoutBehavior = try container.decodeIfPresent(TurnTimeoutBehavior.self, forKey: .timeoutBehavior)
            ?? .pauseAndWarn
        let playWarningHaptic = try container.decodeIfPresent(Bool.self, forKey: .playWarningHaptic) ?? true
        let pauseWhileBackgrounded = try container.decodeIfPresent(Bool.self, forKey: .pauseWhileBackgrounded) ?? true

        guard TurnTimerBounds.isValidSecondsPerMove(secondsPerMove) else {
            throw DecodingError.dataCorruptedError(
                forKey: .secondsPerMove,
                in: container,
                debugDescription: "secondsPerMove out of bounds"
            )
        }
        guard TurnTimerBounds.isValidWarningThresholdSeconds(warningThresholdSeconds),
              warningThresholdSeconds < secondsPerMove else {
            throw DecodingError.dataCorruptedError(
                forKey: .warningThresholdSeconds,
                in: container,
                debugDescription: "warningThresholdSeconds out of bounds"
            )
        }

        self.init(
            isEnabled: isEnabled,
            secondsPerMove: secondsPerMove,
            warningThresholdSeconds: warningThresholdSeconds,
            timeoutBehavior: timeoutBehavior,
            playWarningHaptic: playWarningHaptic,
            pauseWhileBackgrounded: pauseWhileBackgrounded
        )
    }
}

public enum TurnTimerPreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed(String)

    public var userMessage: String {
        switch self {
        case .corruptedData:
            return "Saved turn timer settings could not be read."
        case .saveFailed(let detail):
            return "Could not save turn timer settings: \(detail)"
        }
    }
}

public protocol TurnTimerPreferencesStore: AnyObject {
    func load() -> Result<TurnTimerPreferencesSnapshot?, TurnTimerPreferencesError>
    func save(_ snapshot: TurnTimerPreferencesSnapshot) -> Result<Void, TurnTimerPreferencesError>
    func clear() -> Result<Void, TurnTimerPreferencesError>
}

public final class InMemoryTurnTimerPreferencesStore: TurnTimerPreferencesStore {
    public private(set) var stored: TurnTimerPreferencesSnapshot?
    public private(set) var saveCallCount: Int = 0
    public private(set) var clearCallCount: Int = 0
    public var nextLoadError: TurnTimerPreferencesError?
    public var nextSaveError: TurnTimerPreferencesError?
    public var nextClearError: TurnTimerPreferencesError?

    public init(initial: TurnTimerPreferencesSnapshot? = nil) {
        self.stored = initial
    }

    public func load() -> Result<TurnTimerPreferencesSnapshot?, TurnTimerPreferencesError> {
        if let error = nextLoadError {
            nextLoadError = nil
            return .failure(error)
        }
        return .success(stored?.validated())
    }

    public func save(_ snapshot: TurnTimerPreferencesSnapshot) -> Result<Void, TurnTimerPreferencesError> {
        saveCallCount += 1
        if let error = nextSaveError {
            nextSaveError = nil
            return .failure(error)
        }
        stored = snapshot.validated()
        return .success(())
    }

    public func clear() -> Result<Void, TurnTimerPreferencesError> {
        clearCallCount += 1
        if let error = nextClearError {
            nextClearError = nil
            return .failure(error)
        }
        stored = nil
        return .success(())
    }
}

public final class UserDefaultsTurnTimerPreferencesStore: TurnTimerPreferencesStore {
    public static let defaultStorageKey = "com.puzzlegame.turnTimerPreferences.v1"

    private let defaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        defaults: UserDefaults = .standard,
        storageKey: String = UserDefaultsTurnTimerPreferencesStore.defaultStorageKey
    ) {
        self.defaults = defaults
        self.storageKey = storageKey
    }

    public func load() -> Result<TurnTimerPreferencesSnapshot?, TurnTimerPreferencesError> {
        guard let data = defaults.data(forKey: storageKey) else {
            return .success(nil)
        }
        do {
            let decoded = try decoder.decode(TurnTimerPreferencesSnapshot.self, from: data)
            return .success(decoded.validated())
        } catch {
            return .failure(.corruptedData)
        }
    }

    public func save(_ snapshot: TurnTimerPreferencesSnapshot) -> Result<Void, TurnTimerPreferencesError> {
        do {
            let data = try encoder.encode(snapshot.validated())
            defaults.set(data, forKey: storageKey)
            return .success(())
        } catch {
            return .failure(.saveFailed(error.localizedDescription))
        }
    }

    public func clear() -> Result<Void, TurnTimerPreferencesError> {
        defaults.removeObject(forKey: storageKey)
        return .success(())
    }
}

@MainActor
public final class TurnTimerPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: TurnTimerPreferencesSnapshot
    @Published public private(set) var error: TurnTimerPreferencesError?

    private let store: TurnTimerPreferencesStore

    public init(store: TurnTimerPreferencesStore = InMemoryTurnTimerPreferencesStore()) {
        self.store = store
        switch store.load() {
        case .success(let loaded):
            self.snapshot = loaded?.validated() ?? .default
            self.error = nil
        case .failure(let loadError):
            self.snapshot = .default
            self.error = loadError
        }
    }

    @discardableResult
    public func setEnabled(_ enabled: Bool) -> Bool {
        apply(
            TurnTimerPreferencesSnapshot(
                isEnabled: enabled,
                secondsPerMove: snapshot.secondsPerMove,
                warningThresholdSeconds: snapshot.warningThresholdSeconds,
                timeoutBehavior: snapshot.timeoutBehavior,
                playWarningHaptic: snapshot.playWarningHaptic,
                pauseWhileBackgrounded: snapshot.pauseWhileBackgrounded
            )
        )
    }

    @discardableResult
    public func setSecondsPerMove(_ seconds: Int) -> Bool {
        apply(
            TurnTimerPreferencesSnapshot(
                isEnabled: snapshot.isEnabled,
                secondsPerMove: seconds,
                warningThresholdSeconds: snapshot.warningThresholdSeconds,
                timeoutBehavior: snapshot.timeoutBehavior,
                playWarningHaptic: snapshot.playWarningHaptic,
                pauseWhileBackgrounded: snapshot.pauseWhileBackgrounded
            )
        )
    }

    @discardableResult
    public func setWarningThresholdSeconds(_ seconds: Int) -> Bool {
        apply(
            TurnTimerPreferencesSnapshot(
                isEnabled: snapshot.isEnabled,
                secondsPerMove: snapshot.secondsPerMove,
                warningThresholdSeconds: seconds,
                timeoutBehavior: snapshot.timeoutBehavior,
                playWarningHaptic: snapshot.playWarningHaptic,
                pauseWhileBackgrounded: snapshot.pauseWhileBackgrounded
            )
        )
    }

    @discardableResult
    public func setTimeoutBehavior(_ behavior: TurnTimeoutBehavior) -> Bool {
        apply(
            TurnTimerPreferencesSnapshot(
                isEnabled: snapshot.isEnabled,
                secondsPerMove: snapshot.secondsPerMove,
                warningThresholdSeconds: snapshot.warningThresholdSeconds,
                timeoutBehavior: behavior,
                playWarningHaptic: snapshot.playWarningHaptic,
                pauseWhileBackgrounded: snapshot.pauseWhileBackgrounded
            )
        )
    }

    @discardableResult
    public func setPlayWarningHaptic(_ enabled: Bool) -> Bool {
        apply(
            TurnTimerPreferencesSnapshot(
                isEnabled: snapshot.isEnabled,
                secondsPerMove: snapshot.secondsPerMove,
                warningThresholdSeconds: snapshot.warningThresholdSeconds,
                timeoutBehavior: snapshot.timeoutBehavior,
                playWarningHaptic: enabled,
                pauseWhileBackgrounded: snapshot.pauseWhileBackgrounded
            )
        )
    }

    @discardableResult
    public func setPauseWhileBackgrounded(_ enabled: Bool) -> Bool {
        apply(
            TurnTimerPreferencesSnapshot(
                isEnabled: snapshot.isEnabled,
                secondsPerMove: snapshot.secondsPerMove,
                warningThresholdSeconds: snapshot.warningThresholdSeconds,
                timeoutBehavior: snapshot.timeoutBehavior,
                playWarningHaptic: snapshot.playWarningHaptic,
                pauseWhileBackgrounded: enabled
            )
        )
    }

    @discardableResult
    public func reset() -> Bool {
        switch store.clear() {
        case .success:
            snapshot = .default
            error = nil
            return true
        case .failure(let clearError):
            error = clearError
            return false
        }
    }

    public func dismissError() {
        error = nil
    }

    private func apply(_ candidate: TurnTimerPreferencesSnapshot) -> Bool {
        let validated = candidate.validated()
        if validated == snapshot {
            error = nil
            return true
        }
        switch store.save(validated) {
        case .success:
            snapshot = validated
            error = nil
            return true
        case .failure(let saveError):
            error = saveError
            return false
        }
    }
}

#if canImport(SwiftUI)
import SwiftUI

public struct TurnTimerPreferencesErrorBannerView: View {
    public let message: String
    public let onDismiss: () -> Void

    public init(message: String, onDismiss: @escaping () -> Void) {
        self.message = message
        self.onDismiss = onDismiss
    }

    public var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundColor(.orange)
            Text(message)
                .font(.footnote)
                .foregroundColor(.primary)
            Spacer()
            Button("Dismiss", action: onDismiss)
                .font(.footnote)
        }
        .padding(12)
        .background(Color.orange.opacity(0.12))
        .cornerRadius(10)
    }
}

public struct TurnTimerPreferencesCardView: View {
    @ObservedObject public var controller: TurnTimerPreferencesController

    public init(controller: TurnTimerPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let error = controller.error {
                TurnTimerPreferencesErrorBannerView(
                    message: error.userMessage,
                    onDismiss: { controller.dismissError() }
                )
            }
            Toggle(
                "Enable Turn Timer",
                isOn: Binding(
                    get: { controller.snapshot.isEnabled },
                    set: { _ = controller.setEnabled($0) }
                )
            )
            Stepper(
                "Seconds Per Move: \(controller.snapshot.secondsPerMove)s",
                value: Binding(
                    get: { controller.snapshot.secondsPerMove },
                    set: { _ = controller.setSecondsPerMove($0) }
                ),
                in: TurnTimerBounds.minSecondsPerMove...TurnTimerBounds.maxSecondsPerMove
            )
            .disabled(!controller.snapshot.isEnabled)
            Stepper(
                "Warning Threshold: \(controller.snapshot.warningThresholdSeconds)s",
                value: Binding(
                    get: { controller.snapshot.warningThresholdSeconds },
                    set: { _ = controller.setWarningThresholdSeconds($0) }
                ),
                in: TurnTimerBounds.minWarningThresholdSeconds...TurnTimerBounds.maxWarningThreshold(forSecondsPerMove: controller.snapshot.secondsPerMove)
            )
            .disabled(!controller.snapshot.isEnabled)
            Picker(
                "On Timeout",
                selection: Binding(
                    get: { controller.snapshot.timeoutBehavior },
                    set: { _ = controller.setTimeoutBehavior($0) }
                )
            ) {
                ForEach(TurnTimeoutBehavior.allCases) { option in
                    Text(option.displayName).tag(option)
                }
            }
            .disabled(!controller.snapshot.isEnabled)
            Toggle(
                "Warning Haptic Pulse",
                isOn: Binding(
                    get: { controller.snapshot.playWarningHaptic },
                    set: { _ = controller.setPlayWarningHaptic($0) }
                )
            )
            .disabled(!controller.snapshot.isEnabled)
            Toggle(
                "Pause While Backgrounded",
                isOn: Binding(
                    get: { controller.snapshot.pauseWhileBackgrounded },
                    set: { _ = controller.setPauseWhileBackgrounded($0) }
                )
            )
            .disabled(!controller.snapshot.isEnabled)
        }
    }
}
#endif
