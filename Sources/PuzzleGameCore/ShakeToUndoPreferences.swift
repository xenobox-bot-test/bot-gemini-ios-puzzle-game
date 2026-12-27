import Foundation

public enum ShakeToUndoBounds {
    public static let minCooldownSeconds: Double = 0.5
    public static let maxCooldownSeconds: Double = 5.0

    public static func isValidCooldown(_ value: Double) -> Bool {
        value.isFinite && value >= minCooldownSeconds && value <= maxCooldownSeconds
    }
}

public enum ShakeSensitivity: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case light
    case medium
    case firm

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .light:
            return "Light"
        case .medium:
            return "Medium"
        case .firm:
            return "Firm"
        }
    }

    public var accelerationThresholdG: Double {
        switch self {
        case .light:
            return 1.6
        case .medium:
            return 2.2
        case .firm:
            return 2.8
        }
    }
}

public struct ShakeToUndoPreferencesSnapshot: Codable, Equatable, Sendable {
    public let enabled: Bool
    public let sensitivity: ShakeSensitivity
    public let cooldownSeconds: Double
    public let requireConfirmationPrompt: Bool
    public let playHapticFeedback: Bool

    public init(
        enabled: Bool = false,
        sensitivity: ShakeSensitivity = .medium,
        cooldownSeconds: Double = 1.5,
        requireConfirmationPrompt: Bool = true,
        playHapticFeedback: Bool = true
    ) {
        self.enabled = enabled
        self.sensitivity = sensitivity
        if cooldownSeconds.isFinite {
            self.cooldownSeconds = min(
                ShakeToUndoBounds.maxCooldownSeconds,
                max(ShakeToUndoBounds.minCooldownSeconds, cooldownSeconds)
            )
        } else {
            self.cooldownSeconds = 1.5
        }
        self.requireConfirmationPrompt = requireConfirmationPrompt
        self.playHapticFeedback = playHapticFeedback
    }

    private enum CodingKeys: String, CodingKey {
        case enabled
        case sensitivity
        case cooldownSeconds
        case requireConfirmationPrompt
        case playHapticFeedback
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let decodedCooldown = try container.decode(Double.self, forKey: .cooldownSeconds)
        guard ShakeToUndoBounds.isValidCooldown(decodedCooldown) else {
            throw DecodingError.dataCorruptedError(
                forKey: .cooldownSeconds,
                in: container,
                debugDescription: "cooldownSeconds must be between 0.5 and 5.0"
            )
        }
        self.enabled = try container.decode(Bool.self, forKey: .enabled)
        self.sensitivity = try container.decode(ShakeSensitivity.self, forKey: .sensitivity)
        self.cooldownSeconds = decodedCooldown
        self.requireConfirmationPrompt = try container.decode(Bool.self, forKey: .requireConfirmationPrompt)
        self.playHapticFeedback = try container.decode(Bool.self, forKey: .playHapticFeedback)
    }

    public static let `default` = ShakeToUndoPreferencesSnapshot()

    public func shouldTriggerUndo(
        accelerationMagnitudeG: Double,
        elapsedSinceLastTrigger: Double,
        remainingUndos: Int
    ) -> Bool {
        guard enabled,
              remainingUndos > 0,
              accelerationMagnitudeG.isFinite,
              elapsedSinceLastTrigger.isFinite,
              elapsedSinceLastTrigger >= cooldownSeconds else {
            return false
        }
        return accelerationMagnitudeG >= sensitivity.accelerationThresholdG
    }
}

public enum ShakeToUndoPreferencesError: Error, Equatable, Sendable {
    case loadFailed(String)
    case saveFailed(String)
    case corruptedData(String)

    public var message: String {
        switch self {
        case .loadFailed(let detail):
            return "Failed to load shake-to-undo preferences: \(detail)"
        case .saveFailed(let detail):
            return "Failed to save shake-to-undo preferences: \(detail)"
        case .corruptedData(let detail):
            return "Shake-to-undo preferences were corrupted: \(detail)"
        }
    }
}

public protocol ShakeToUndoPreferencesStore: AnyObject {
    func load() throws -> ShakeToUndoPreferencesSnapshot?
    func save(_ snapshot: ShakeToUndoPreferencesSnapshot) throws
    func clear() throws
}

public final class InMemoryShakeToUndoPreferencesStore: ShakeToUndoPreferencesStore {
    public private(set) var storedSnapshot: ShakeToUndoPreferencesSnapshot?
    public private(set) var saveCallCount: Int = 0
    public private(set) var clearCallCount: Int = 0
    public var forcedLoadError: ShakeToUndoPreferencesError?
    public var forcedSaveError: ShakeToUndoPreferencesError?

    public init(initialSnapshot: ShakeToUndoPreferencesSnapshot? = nil) {
        self.storedSnapshot = initialSnapshot
    }

    public func load() throws -> ShakeToUndoPreferencesSnapshot? {
        if let forcedLoadError {
            throw forcedLoadError
        }
        return storedSnapshot
    }

    public func save(_ snapshot: ShakeToUndoPreferencesSnapshot) throws {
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

public final class UserDefaultsShakeToUndoPreferencesStore: ShakeToUndoPreferencesStore {
    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = "com.puzzlegame.shakeToUndoPreferences.v1"
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() throws -> ShakeToUndoPreferencesSnapshot? {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return nil
        }
        do {
            return try decoder.decode(ShakeToUndoPreferencesSnapshot.self, from: data)
        } catch {
            throw ShakeToUndoPreferencesError.corruptedData(error.localizedDescription)
        }
    }

    public func save(_ snapshot: ShakeToUndoPreferencesSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: storageKey)
        } catch {
            throw ShakeToUndoPreferencesError.saveFailed(error.localizedDescription)
        }
    }

    public func clear() throws {
        userDefaults.removeObject(forKey: storageKey)
    }
}

@MainActor
public final class ShakeToUndoPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: ShakeToUndoPreferencesSnapshot
    @Published public private(set) var error: ShakeToUndoPreferencesError?

    private let store: ShakeToUndoPreferencesStore

    public init(store: ShakeToUndoPreferencesStore) {
        self.store = store
        do {
            if let loaded = try store.load() {
                self.snapshot = loaded
                self.error = nil
            } else {
                self.snapshot = .default
                self.error = nil
            }
        } catch let prefError as ShakeToUndoPreferencesError {
            self.snapshot = .default
            self.error = prefError
        } catch {
            self.snapshot = .default
            self.error = .loadFailed(error.localizedDescription)
        }
    }

    @discardableResult
    public func setEnabled(_ enabled: Bool) -> Bool {
        apply(
            ShakeToUndoPreferencesSnapshot(
                enabled: enabled,
                sensitivity: snapshot.sensitivity,
                cooldownSeconds: snapshot.cooldownSeconds,
                requireConfirmationPrompt: snapshot.requireConfirmationPrompt,
                playHapticFeedback: snapshot.playHapticFeedback
            )
        )
    }

    @discardableResult
    public func setSensitivity(_ sensitivity: ShakeSensitivity) -> Bool {
        apply(
            ShakeToUndoPreferencesSnapshot(
                enabled: snapshot.enabled,
                sensitivity: sensitivity,
                cooldownSeconds: snapshot.cooldownSeconds,
                requireConfirmationPrompt: snapshot.requireConfirmationPrompt,
                playHapticFeedback: snapshot.playHapticFeedback
            )
        )
    }

    @discardableResult
    public func setCooldownSeconds(_ seconds: Double) -> Bool {
        apply(
            ShakeToUndoPreferencesSnapshot(
                enabled: snapshot.enabled,
                sensitivity: snapshot.sensitivity,
                cooldownSeconds: seconds,
                requireConfirmationPrompt: snapshot.requireConfirmationPrompt,
                playHapticFeedback: snapshot.playHapticFeedback
            )
        )
    }

    @discardableResult
    public func setRequireConfirmationPrompt(_ required: Bool) -> Bool {
        apply(
            ShakeToUndoPreferencesSnapshot(
                enabled: snapshot.enabled,
                sensitivity: snapshot.sensitivity,
                cooldownSeconds: snapshot.cooldownSeconds,
                requireConfirmationPrompt: required,
                playHapticFeedback: snapshot.playHapticFeedback
            )
        )
    }

    @discardableResult
    public func setPlayHapticFeedback(_ enabled: Bool) -> Bool {
        apply(
            ShakeToUndoPreferencesSnapshot(
                enabled: snapshot.enabled,
                sensitivity: snapshot.sensitivity,
                cooldownSeconds: snapshot.cooldownSeconds,
                requireConfirmationPrompt: snapshot.requireConfirmationPrompt,
                playHapticFeedback: enabled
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
        } catch let prefError as ShakeToUndoPreferencesError {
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

    private func apply(_ candidate: ShakeToUndoPreferencesSnapshot) -> Bool {
        if candidate == snapshot {
            return true
        }
        do {
            try store.save(candidate)
            snapshot = candidate
            error = nil
            return true
        } catch let prefError as ShakeToUndoPreferencesError {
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

public struct ShakeToUndoPreferencesErrorBannerView: View {
    public let error: ShakeToUndoPreferencesError
    public let onReset: () -> Void

    public init(error: ShakeToUndoPreferencesError, onReset: @escaping () -> Void) {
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

public struct ShakeToUndoPreferencesCardView: View {
    @ObservedObject private var controller: ShakeToUndoPreferencesController

    public init(controller: ShakeToUndoPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let error = controller.error {
                ShakeToUndoPreferencesErrorBannerView(error: error) {
                    _ = controller.reset()
                }
            }
            Toggle(
                "Shake Device to Undo",
                isOn: Binding(
                    get: { controller.snapshot.enabled },
                    set: { _ = controller.setEnabled($0) }
                )
            )
            Picker(
                "Shake Sensitivity",
                selection: Binding(
                    get: { controller.snapshot.sensitivity },
                    set: { _ = controller.setSensitivity($0) }
                )
            ) {
                ForEach(ShakeSensitivity.allCases) { level in
                    Text(level.displayName).tag(level)
                }
            }
            .disabled(!controller.snapshot.enabled)
            Stepper(
                "Cooldown: \(String(format: "%.1f", controller.snapshot.cooldownSeconds))s",
                value: Binding(
                    get: { controller.snapshot.cooldownSeconds },
                    set: { _ = controller.setCooldownSeconds($0) }
                ),
                in: ShakeToUndoBounds.minCooldownSeconds...ShakeToUndoBounds.maxCooldownSeconds,
                step: 0.5
            )
            .disabled(!controller.snapshot.enabled)
            Toggle(
                "Require Confirmation Prompt",
                isOn: Binding(
                    get: { controller.snapshot.requireConfirmationPrompt },
                    set: { _ = controller.setRequireConfirmationPrompt($0) }
                )
            )
            .disabled(!controller.snapshot.enabled)
            Toggle(
                "Play Haptic Feedback",
                isOn: Binding(
                    get: { controller.snapshot.playHapticFeedback },
                    set: { _ = controller.setPlayHapticFeedback($0) }
                )
            )
            .disabled(!controller.snapshot.enabled)
        }
    }
}
#endif
