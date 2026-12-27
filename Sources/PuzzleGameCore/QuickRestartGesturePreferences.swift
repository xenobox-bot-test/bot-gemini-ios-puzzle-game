import Foundation

public enum QuickRestartGestureBounds {
    public static let minHoldDelayMs: Int = 300
    public static let maxHoldDelayMs: Int = 1500
    public static let defaultHoldDelayMs: Int = 600

    public static let minMinMovesBeforePrompt: Int = 1
    public static let maxMinMovesBeforePrompt: Int = 50
    public static let defaultMinMovesBeforePrompt: Int = 5

    public static func isValidHoldDelayMs(_ value: Int) -> Bool {
        value >= minHoldDelayMs && value <= maxHoldDelayMs
    }

    public static func clampHoldDelayMs(_ value: Int) -> Int {
        Swift.min(maxHoldDelayMs, Swift.max(minHoldDelayMs, value))
    }

    public static func isValidMinMovesBeforePrompt(_ value: Int) -> Bool {
        value >= minMinMovesBeforePrompt && value <= maxMinMovesBeforePrompt
    }

    public static func clampMinMovesBeforePrompt(_ value: Int) -> Int {
        Swift.min(maxMinMovesBeforePrompt, Swift.max(minMinMovesBeforePrompt, value))
    }
}

public enum QuickRestartGestureType: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case tripleTap
    case twoFingerLongPress
    case edgeSwipeDown

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .tripleTap:
            return "Triple Tap"
        case .twoFingerLongPress:
            return "Two-Finger Hold"
        case .edgeSwipeDown:
            return "Edge Swipe Down"
        }
    }
}

public struct QuickRestartGesturePreferencesSnapshot: Codable, Equatable, Sendable {
    public let isEnabled: Bool
    public let gesture: QuickRestartGestureType
    public let holdDelayMs: Int
    public let minMovesBeforePrompt: Int
    public let playHapticOnTrigger: Bool

    public init(
        isEnabled: Bool = false,
        gesture: QuickRestartGestureType = .twoFingerLongPress,
        holdDelayMs: Int = QuickRestartGestureBounds.defaultHoldDelayMs,
        minMovesBeforePrompt: Int = QuickRestartGestureBounds.defaultMinMovesBeforePrompt,
        playHapticOnTrigger: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.gesture = gesture
        self.holdDelayMs = QuickRestartGestureBounds.clampHoldDelayMs(holdDelayMs)
        self.minMovesBeforePrompt = QuickRestartGestureBounds.clampMinMovesBeforePrompt(minMovesBeforePrompt)
        self.playHapticOnTrigger = playHapticOnTrigger
    }

    public static let `default` = QuickRestartGesturePreferencesSnapshot()

    public func requiresPrompt(currentMoveCount: Int) -> Bool {
        guard isEnabled else {
            return false
        }
        return currentMoveCount >= minMovesBeforePrompt
    }

    public func holdProgress(elapsedMs: Double) -> Double {
        guard isEnabled, elapsedMs.isFinite, elapsedMs > 0 else {
            return 0
        }
        let target = Double(holdDelayMs)
        guard target.isFinite, target > 0 else {
            return 1.0
        }
        let ratio = elapsedMs / target
        return ratio.isFinite ? Swift.min(1.0, ratio) : 1.0
    }

    public func validated() -> QuickRestartGesturePreferencesSnapshot {
        QuickRestartGesturePreferencesSnapshot(
            isEnabled: isEnabled,
            gesture: gesture,
            holdDelayMs: holdDelayMs,
            minMovesBeforePrompt: minMovesBeforePrompt,
            playHapticOnTrigger: playHapticOnTrigger
        )
    }

    private enum CodingKeys: String, CodingKey {
        case isEnabled
        case gesture
        case holdDelayMs
        case minMovesBeforePrompt
        case playHapticOnTrigger
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let isEnabled = try container.decode(Bool.self, forKey: .isEnabled)
        let gesture = try container.decode(QuickRestartGestureType.self, forKey: .gesture)
        let holdDelayMs = try container.decode(Int.self, forKey: .holdDelayMs)
        let minMovesBeforePrompt = try container.decode(Int.self, forKey: .minMovesBeforePrompt)
        let playHapticOnTrigger = try container.decode(Bool.self, forKey: .playHapticOnTrigger)

        guard QuickRestartGestureBounds.isValidHoldDelayMs(holdDelayMs) else {
            throw DecodingError.dataCorruptedError(
                forKey: .holdDelayMs,
                in: container,
                debugDescription: "holdDelayMs out of range"
            )
        }
        guard QuickRestartGestureBounds.isValidMinMovesBeforePrompt(minMovesBeforePrompt) else {
            throw DecodingError.dataCorruptedError(
                forKey: .minMovesBeforePrompt,
                in: container,
                debugDescription: "minMovesBeforePrompt out of range"
            )
        }

        self.isEnabled = isEnabled
        self.gesture = gesture
        self.holdDelayMs = holdDelayMs
        self.minMovesBeforePrompt = minMovesBeforePrompt
        self.playHapticOnTrigger = playHapticOnTrigger
    }
}

public enum QuickRestartGesturePreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed(String)

    public var displayMessage: String {
        switch self {
        case .corruptedData:
            return "Saved quick restart gesture preferences are corrupted. Defaults were restored."
        case .saveFailed(let reason):
            return "Could not save quick restart gesture preferences: \(reason)"
        }
    }
}

public protocol QuickRestartGesturePreferencesStore: AnyObject {
    func load() -> Result<QuickRestartGesturePreferencesSnapshot?, QuickRestartGesturePreferencesError>
    func save(_ snapshot: QuickRestartGesturePreferencesSnapshot) -> Result<Void, QuickRestartGesturePreferencesError>
    func clear() -> Result<Void, QuickRestartGesturePreferencesError>
}

public final class InMemoryQuickRestartGesturePreferencesStore: QuickRestartGesturePreferencesStore {
    private var stored: QuickRestartGesturePreferencesSnapshot?
    public var nextLoadError: QuickRestartGesturePreferencesError?
    public var nextSaveError: QuickRestartGesturePreferencesError?
    public var nextClearError: QuickRestartGesturePreferencesError?
    public private(set) var saveCount: Int = 0
    public private(set) var clearCount: Int = 0

    public init(initial: QuickRestartGesturePreferencesSnapshot? = nil) {
        self.stored = initial
    }

    public func load() -> Result<QuickRestartGesturePreferencesSnapshot?, QuickRestartGesturePreferencesError> {
        if let error = nextLoadError {
            nextLoadError = nil
            return .failure(error)
        }
        return .success(stored)
    }

    public func save(_ snapshot: QuickRestartGesturePreferencesSnapshot) -> Result<Void, QuickRestartGesturePreferencesError> {
        if let error = nextSaveError {
            nextSaveError = nil
            return .failure(error)
        }
        stored = snapshot.validated()
        saveCount += 1
        return .success(())
    }

    public func clear() -> Result<Void, QuickRestartGesturePreferencesError> {
        if let error = nextClearError {
            nextClearError = nil
            return .failure(error)
        }
        stored = nil
        clearCount += 1
        return .success(())
    }
}

public final class UserDefaultsQuickRestartGesturePreferencesStore: QuickRestartGesturePreferencesStore {
    public static let defaultStorageKey = "com.puzzlegame.quickRestartGesturePreferences.v1"

    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = UserDefaultsQuickRestartGesturePreferencesStore.defaultStorageKey
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() -> Result<QuickRestartGesturePreferencesSnapshot?, QuickRestartGesturePreferencesError> {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return .success(nil)
        }
        do {
            let decoded = try decoder.decode(QuickRestartGesturePreferencesSnapshot.self, from: data)
            return .success(decoded)
        } catch {
            return .failure(.corruptedData)
        }
    }

    public func save(_ snapshot: QuickRestartGesturePreferencesSnapshot) -> Result<Void, QuickRestartGesturePreferencesError> {
        do {
            let data = try encoder.encode(snapshot.validated())
            userDefaults.set(data, forKey: storageKey)
            return .success(())
        } catch {
            return .failure(.saveFailed(error.localizedDescription))
        }
    }

    public func clear() -> Result<Void, QuickRestartGesturePreferencesError> {
        userDefaults.removeObject(forKey: storageKey)
        return .success(())
    }
}

@MainActor
public final class QuickRestartGesturePreferencesController: ObservableObject {
    @Published public private(set) var snapshot: QuickRestartGesturePreferencesSnapshot
    @Published public private(set) var error: QuickRestartGesturePreferencesError?

    private let store: QuickRestartGesturePreferencesStore

    public init(store: QuickRestartGesturePreferencesStore = UserDefaultsQuickRestartGesturePreferencesStore()) {
        self.store = store
        switch store.load() {
        case .success(let loaded):
            self.snapshot = loaded ?? .default
            self.error = nil
        case .failure(let loadError):
            self.snapshot = .default
            self.error = loadError
        }
    }

    @discardableResult
    public func setEnabled(_ value: Bool) -> Bool {
        apply(QuickRestartGesturePreferencesSnapshot(
            isEnabled: value,
            gesture: snapshot.gesture,
            holdDelayMs: snapshot.holdDelayMs,
            minMovesBeforePrompt: snapshot.minMovesBeforePrompt,
            playHapticOnTrigger: snapshot.playHapticOnTrigger
        ))
    }

    @discardableResult
    public func setGesture(_ value: QuickRestartGestureType) -> Bool {
        apply(QuickRestartGesturePreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            gesture: value,
            holdDelayMs: snapshot.holdDelayMs,
            minMovesBeforePrompt: snapshot.minMovesBeforePrompt,
            playHapticOnTrigger: snapshot.playHapticOnTrigger
        ))
    }

    @discardableResult
    public func setHoldDelayMs(_ value: Int) -> Bool {
        apply(QuickRestartGesturePreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            gesture: snapshot.gesture,
            holdDelayMs: value,
            minMovesBeforePrompt: snapshot.minMovesBeforePrompt,
            playHapticOnTrigger: snapshot.playHapticOnTrigger
        ))
    }

    @discardableResult
    public func setMinMovesBeforePrompt(_ value: Int) -> Bool {
        apply(QuickRestartGesturePreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            gesture: snapshot.gesture,
            holdDelayMs: snapshot.holdDelayMs,
            minMovesBeforePrompt: value,
            playHapticOnTrigger: snapshot.playHapticOnTrigger
        ))
    }

    @discardableResult
    public func setPlayHapticOnTrigger(_ value: Bool) -> Bool {
        apply(QuickRestartGesturePreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            gesture: snapshot.gesture,
            holdDelayMs: snapshot.holdDelayMs,
            minMovesBeforePrompt: snapshot.minMovesBeforePrompt,
            playHapticOnTrigger: value
        ))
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

    private func apply(_ candidate: QuickRestartGesturePreferencesSnapshot) -> Bool {
        if candidate == snapshot {
            return true
        }
        switch store.save(candidate) {
        case .success:
            snapshot = candidate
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

public struct QuickRestartGesturePreferencesErrorBannerView: View {
    public let message: String
    public let onDismiss: () -> Void

    public init(message: String, onDismiss: @escaping () -> Void) {
        self.message = message
        self.onDismiss = onDismiss
    }

    public var body: some View {
        HStack(spacing: 12) {
            Text(message)
                .font(.footnote)
                .foregroundColor(.primary)
            Spacer()
            Button("Dismiss", action: onDismiss)
                .font(.footnote.weight(.semibold))
        }
        .padding(12)
        .background(Color.red.opacity(0.12))
        .cornerRadius(10)
    }
}

public struct QuickRestartGesturePreferencesCardView: View {
    @ObservedObject private var controller: QuickRestartGesturePreferencesController

    public init(controller: QuickRestartGesturePreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Quick Restart Gesture")
                .font(.headline)

            if let error = controller.error {
                QuickRestartGesturePreferencesErrorBannerView(
                    message: error.displayMessage,
                    onDismiss: { controller.dismissError() }
                )
            }

            Toggle(
                "Enable Quick Restart",
                isOn: Binding(
                    get: { controller.snapshot.isEnabled },
                    set: { controller.setEnabled($0) }
                )
            )

            Picker(
                "Gesture",
                selection: Binding(
                    get: { controller.snapshot.gesture },
                    set: { controller.setGesture($0) }
                )
            ) {
                ForEach(QuickRestartGestureType.allCases) { gesture in
                    Text(gesture.displayName).tag(gesture)
                }
            }
            .disabled(!controller.snapshot.isEnabled)

            Stepper(
                value: Binding(
                    get: { controller.snapshot.holdDelayMs },
                    set: { controller.setHoldDelayMs($0) }
                ),
                in: QuickRestartGestureBounds.minHoldDelayMs...QuickRestartGestureBounds.maxHoldDelayMs,
                step: 50
            ) {
                Text("Hold Delay: \(controller.snapshot.holdDelayMs) ms")
            }
            .disabled(!controller.snapshot.isEnabled || controller.snapshot.gesture != .twoFingerLongPress)

            Stepper(
                value: Binding(
                    get: { controller.snapshot.minMovesBeforePrompt },
                    set: { controller.setMinMovesBeforePrompt($0) }
                ),
                in: QuickRestartGestureBounds.minMinMovesBeforePrompt...QuickRestartGestureBounds.maxMinMovesBeforePrompt
            ) {
                Text("Prompt After: \(controller.snapshot.minMovesBeforePrompt) moves")
            }
            .disabled(!controller.snapshot.isEnabled)

            Toggle(
                "Play Haptic on Trigger",
                isOn: Binding(
                    get: { controller.snapshot.playHapticOnTrigger },
                    set: { controller.setPlayHapticOnTrigger($0) }
                )
            )
            .disabled(!controller.snapshot.isEnabled)

            HStack {
                Spacer()
                Button("Reset Defaults") {
                    controller.reset()
                }
                .font(.subheadline)
            }
        }
        .padding(16)
        .background(Color.secondary.opacity(0.08))
        .cornerRadius(14)
    }
}
#endif
