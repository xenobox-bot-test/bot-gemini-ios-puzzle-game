import Foundation

public enum TouchHoldUndoBounds {
    public static let minHoldDelayMs: Int = 200
    public static let maxHoldDelayMs: Int = 1000
    public static let defaultHoldDelayMs: Int = 450
    public static let minRepeatIntervalMs: Int = 150
    public static let maxRepeatIntervalMs: Int = 800
    public static let defaultRepeatIntervalMs: Int = 300
    public static let minMaxStepsPerHold: Int = 1
    public static let maxMaxStepsPerHold: Int = 10
    public static let defaultMaxStepsPerHold: Int = 5

    public static func isValidHoldDelayMs(_ value: Int) -> Bool {
        value >= minHoldDelayMs && value <= maxHoldDelayMs
    }

    public static func clampHoldDelayMs(_ value: Int) -> Int {
        Swift.min(maxHoldDelayMs, Swift.max(minHoldDelayMs, value))
    }

    public static func isValidRepeatIntervalMs(_ value: Int) -> Bool {
        value >= minRepeatIntervalMs && value <= maxRepeatIntervalMs
    }

    public static func clampRepeatIntervalMs(_ value: Int) -> Int {
        Swift.min(maxRepeatIntervalMs, Swift.max(minRepeatIntervalMs, value))
    }

    public static func isValidMaxStepsPerHold(_ value: Int) -> Bool {
        value >= minMaxStepsPerHold && value <= maxMaxStepsPerHold
    }

    public static func clampMaxStepsPerHold(_ value: Int) -> Int {
        Swift.min(maxMaxStepsPerHold, Swift.max(minMaxStepsPerHold, value))
    }
}

public enum TouchHoldUndoMode: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case tapOnly
    case holdSingleStep
    case holdToRepeat

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .tapOnly:
            return "Tap Only"
        case .holdSingleStep:
            return "Hold for Single Undo"
        case .holdToRepeat:
            return "Hold to Repeat"
        }
    }
}

public struct TouchHoldUndoPreferencesSnapshot: Codable, Equatable, Sendable {
    public let mode: TouchHoldUndoMode
    public let holdDelayMs: Int
    public let repeatIntervalMs: Int
    public let maxStepsPerHold: Int
    public let playTickHaptic: Bool

    public init(
        mode: TouchHoldUndoMode = .holdToRepeat,
        holdDelayMs: Int = TouchHoldUndoBounds.defaultHoldDelayMs,
        repeatIntervalMs: Int = TouchHoldUndoBounds.defaultRepeatIntervalMs,
        maxStepsPerHold: Int = TouchHoldUndoBounds.defaultMaxStepsPerHold,
        playTickHaptic: Bool = true
    ) {
        self.mode = mode
        self.holdDelayMs = TouchHoldUndoBounds.clampHoldDelayMs(holdDelayMs)
        self.repeatIntervalMs = TouchHoldUndoBounds.clampRepeatIntervalMs(repeatIntervalMs)
        self.maxStepsPerHold = TouchHoldUndoBounds.clampMaxStepsPerHold(maxStepsPerHold)
        self.playTickHaptic = playTickHaptic
    }

    public static let `default` = TouchHoldUndoPreferencesSnapshot()

    public func stepsTriggered(forHoldDurationMs durationMs: Int) -> Int {
        guard durationMs >= holdDelayMs else {
            return 0
        }
        switch mode {
        case .tapOnly:
            return 0
        case .holdSingleStep:
            return 1
        case .holdToRepeat:
            let extra = (durationMs - holdDelayMs) / repeatIntervalMs
            return Swift.min(maxStepsPerHold, 1 + extra)
        }
    }

    public func validated() -> TouchHoldUndoPreferencesSnapshot {
        TouchHoldUndoPreferencesSnapshot(
            mode: mode,
            holdDelayMs: holdDelayMs,
            repeatIntervalMs: repeatIntervalMs,
            maxStepsPerHold: maxStepsPerHold,
            playTickHaptic: playTickHaptic
        )
    }

    private enum CodingKeys: String, CodingKey {
        case mode
        case holdDelayMs
        case repeatIntervalMs
        case maxStepsPerHold
        case playTickHaptic
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let mode = try container.decodeIfPresent(TouchHoldUndoMode.self, forKey: .mode) ?? .holdToRepeat
        let holdDelayMs = try container.decodeIfPresent(Int.self, forKey: .holdDelayMs)
            ?? TouchHoldUndoBounds.defaultHoldDelayMs
        let repeatIntervalMs = try container.decodeIfPresent(Int.self, forKey: .repeatIntervalMs)
            ?? TouchHoldUndoBounds.defaultRepeatIntervalMs
        let maxStepsPerHold = try container.decodeIfPresent(Int.self, forKey: .maxStepsPerHold)
            ?? TouchHoldUndoBounds.defaultMaxStepsPerHold
        let playTickHaptic = try container.decodeIfPresent(Bool.self, forKey: .playTickHaptic) ?? true

        guard TouchHoldUndoBounds.isValidHoldDelayMs(holdDelayMs) else {
            throw DecodingError.dataCorruptedError(
                forKey: .holdDelayMs,
                in: container,
                debugDescription: "holdDelayMs out of bounds"
            )
        }
        guard TouchHoldUndoBounds.isValidRepeatIntervalMs(repeatIntervalMs) else {
            throw DecodingError.dataCorruptedError(
                forKey: .repeatIntervalMs,
                in: container,
                debugDescription: "repeatIntervalMs out of bounds"
            )
        }
        guard TouchHoldUndoBounds.isValidMaxStepsPerHold(maxStepsPerHold) else {
            throw DecodingError.dataCorruptedError(
                forKey: .maxStepsPerHold,
                in: container,
                debugDescription: "maxStepsPerHold out of bounds"
            )
        }

        self.init(
            mode: mode,
            holdDelayMs: holdDelayMs,
            repeatIntervalMs: repeatIntervalMs,
            maxStepsPerHold: maxStepsPerHold,
            playTickHaptic: playTickHaptic
        )
    }
}

public enum TouchHoldUndoPreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed(String)

    public var userMessage: String {
        switch self {
        case .corruptedData:
            return "Saved touch-hold undo settings could not be read."
        case .saveFailed(let detail):
            return "Could not save touch-hold undo settings: \(detail)"
        }
    }
}

public protocol TouchHoldUndoPreferencesStore: AnyObject {
    func load() -> Result<TouchHoldUndoPreferencesSnapshot?, TouchHoldUndoPreferencesError>
    func save(_ snapshot: TouchHoldUndoPreferencesSnapshot) -> Result<Void, TouchHoldUndoPreferencesError>
    func clear() -> Result<Void, TouchHoldUndoPreferencesError>
}

public final class InMemoryTouchHoldUndoPreferencesStore: TouchHoldUndoPreferencesStore {
    public private(set) var stored: TouchHoldUndoPreferencesSnapshot?
    public private(set) var saveCallCount: Int = 0
    public private(set) var clearCallCount: Int = 0
    public var nextLoadError: TouchHoldUndoPreferencesError?
    public var nextSaveError: TouchHoldUndoPreferencesError?
    public var nextClearError: TouchHoldUndoPreferencesError?

    public init(initial: TouchHoldUndoPreferencesSnapshot? = nil) {
        self.stored = initial
    }

    public func load() -> Result<TouchHoldUndoPreferencesSnapshot?, TouchHoldUndoPreferencesError> {
        if let error = nextLoadError {
            nextLoadError = nil
            return .failure(error)
        }
        return .success(stored?.validated())
    }

    public func save(_ snapshot: TouchHoldUndoPreferencesSnapshot) -> Result<Void, TouchHoldUndoPreferencesError> {
        saveCallCount += 1
        if let error = nextSaveError {
            nextSaveError = nil
            return .failure(error)
        }
        stored = snapshot.validated()
        return .success(())
    }

    public func clear() -> Result<Void, TouchHoldUndoPreferencesError> {
        clearCallCount += 1
        if let error = nextClearError {
            nextClearError = nil
            return .failure(error)
        }
        stored = nil
        return .success(())
    }
}

public final class UserDefaultsTouchHoldUndoPreferencesStore: TouchHoldUndoPreferencesStore {
    public static let defaultStorageKey = "com.puzzlegame.touchHoldUndoPreferences.v1"

    private let defaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        defaults: UserDefaults = .standard,
        storageKey: String = UserDefaultsTouchHoldUndoPreferencesStore.defaultStorageKey
    ) {
        self.defaults = defaults
        self.storageKey = storageKey
    }

    public func load() -> Result<TouchHoldUndoPreferencesSnapshot?, TouchHoldUndoPreferencesError> {
        guard let data = defaults.data(forKey: storageKey) else {
            return .success(nil)
        }
        do {
            let decoded = try decoder.decode(TouchHoldUndoPreferencesSnapshot.self, from: data)
            return .success(decoded.validated())
        } catch {
            return .failure(.corruptedData)
        }
    }

    public func save(_ snapshot: TouchHoldUndoPreferencesSnapshot) -> Result<Void, TouchHoldUndoPreferencesError> {
        do {
            let data = try encoder.encode(snapshot.validated())
            defaults.set(data, forKey: storageKey)
            return .success(())
        } catch {
            return .failure(.saveFailed(error.localizedDescription))
        }
    }

    public func clear() -> Result<Void, TouchHoldUndoPreferencesError> {
        defaults.removeObject(forKey: storageKey)
        return .success(())
    }
}

@MainActor
public final class TouchHoldUndoPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: TouchHoldUndoPreferencesSnapshot
    @Published public private(set) var error: TouchHoldUndoPreferencesError?

    private let store: TouchHoldUndoPreferencesStore

    public init(store: TouchHoldUndoPreferencesStore = InMemoryTouchHoldUndoPreferencesStore()) {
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
    public func setMode(_ mode: TouchHoldUndoMode) -> Bool {
        apply(
            TouchHoldUndoPreferencesSnapshot(
                mode: mode,
                holdDelayMs: snapshot.holdDelayMs,
                repeatIntervalMs: snapshot.repeatIntervalMs,
                maxStepsPerHold: snapshot.maxStepsPerHold,
                playTickHaptic: snapshot.playTickHaptic
            )
        )
    }

    @discardableResult
    public func setHoldDelayMs(_ ms: Int) -> Bool {
        apply(
            TouchHoldUndoPreferencesSnapshot(
                mode: snapshot.mode,
                holdDelayMs: ms,
                repeatIntervalMs: snapshot.repeatIntervalMs,
                maxStepsPerHold: snapshot.maxStepsPerHold,
                playTickHaptic: snapshot.playTickHaptic
            )
        )
    }

    @discardableResult
    public func setRepeatIntervalMs(_ ms: Int) -> Bool {
        apply(
            TouchHoldUndoPreferencesSnapshot(
                mode: snapshot.mode,
                holdDelayMs: snapshot.holdDelayMs,
                repeatIntervalMs: ms,
                maxStepsPerHold: snapshot.maxStepsPerHold,
                playTickHaptic: snapshot.playTickHaptic
            )
        )
    }

    @discardableResult
    public func setMaxStepsPerHold(_ steps: Int) -> Bool {
        apply(
            TouchHoldUndoPreferencesSnapshot(
                mode: snapshot.mode,
                holdDelayMs: snapshot.holdDelayMs,
                repeatIntervalMs: snapshot.repeatIntervalMs,
                maxStepsPerHold: steps,
                playTickHaptic: snapshot.playTickHaptic
            )
        )
    }

    @discardableResult
    public func setPlayTickHaptic(_ enabled: Bool) -> Bool {
        apply(
            TouchHoldUndoPreferencesSnapshot(
                mode: snapshot.mode,
                holdDelayMs: snapshot.holdDelayMs,
                repeatIntervalMs: snapshot.repeatIntervalMs,
                maxStepsPerHold: snapshot.maxStepsPerHold,
                playTickHaptic: enabled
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

    private func apply(_ candidate: TouchHoldUndoPreferencesSnapshot) -> Bool {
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

public struct TouchHoldUndoPreferencesErrorBannerView: View {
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

public struct TouchHoldUndoPreferencesCardView: View {
    @ObservedObject public var controller: TouchHoldUndoPreferencesController

    public init(controller: TouchHoldUndoPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let error = controller.error {
                TouchHoldUndoPreferencesErrorBannerView(
                    message: error.userMessage,
                    onDismiss: { controller.dismissError() }
                )
            }
            Picker(
                "Undo Touch Behavior",
                selection: Binding(
                    get: { controller.snapshot.mode },
                    set: { _ = controller.setMode($0) }
                )
            ) {
                ForEach(TouchHoldUndoMode.allCases) { option in
                    Text(option.displayName).tag(option)
                }
            }
            Stepper(
                "Hold Delay: \(controller.snapshot.holdDelayMs)ms",
                value: Binding(
                    get: { controller.snapshot.holdDelayMs },
                    set: { _ = controller.setHoldDelayMs($0) }
                ),
                in: TouchHoldUndoBounds.minHoldDelayMs...TouchHoldUndoBounds.maxHoldDelayMs,
                step: 50
            )
            .disabled(controller.snapshot.mode == .tapOnly)
            Stepper(
                "Repeat Interval: \(controller.snapshot.repeatIntervalMs)ms",
                value: Binding(
                    get: { controller.snapshot.repeatIntervalMs },
                    set: { _ = controller.setRepeatIntervalMs($0) }
                ),
                in: TouchHoldUndoBounds.minRepeatIntervalMs...TouchHoldUndoBounds.maxRepeatIntervalMs,
                step: 50
            )
            .disabled(controller.snapshot.mode != .holdToRepeat)
            Stepper(
                "Max Steps Per Hold: \(controller.snapshot.maxStepsPerHold)",
                value: Binding(
                    get: { controller.snapshot.maxStepsPerHold },
                    set: { _ = controller.setMaxStepsPerHold($0) }
                ),
                in: TouchHoldUndoBounds.minMaxStepsPerHold...TouchHoldUndoBounds.maxMaxStepsPerHold
            )
            .disabled(controller.snapshot.mode != .holdToRepeat)
            Toggle(
                "Play Tick Haptic",
                isOn: Binding(
                    get: { controller.snapshot.playTickHaptic },
                    set: { _ = controller.setPlayTickHaptic($0) }
                )
            )
            .disabled(controller.snapshot.mode == .tapOnly)
        }
    }
}
#endif
