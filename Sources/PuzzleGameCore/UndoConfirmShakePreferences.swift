import Foundation

public enum UndoConfirmShakeBounds {
    public static let minThresholdMilliG: Int = 150
    public static let maxThresholdMilliG: Int = 350
    public static let defaultThresholdMilliG: Int = 220

    public static let minCooldownMs: Int = 300
    public static let maxCooldownMs: Int = 2000
    public static let defaultCooldownMs: Int = 750

    public static func isValidThresholdMilliG(_ value: Int) -> Bool {
        value >= minThresholdMilliG && value <= maxThresholdMilliG
    }

    public static func clampThresholdMilliG(_ value: Int) -> Int {
        Swift.min(maxThresholdMilliG, Swift.max(minThresholdMilliG, value))
    }

    public static func isValidCooldownMs(_ value: Int) -> Bool {
        value >= minCooldownMs && value <= maxCooldownMs
    }

    public static func clampCooldownMs(_ value: Int) -> Int {
        Swift.min(maxCooldownMs, Swift.max(minCooldownMs, value))
    }
}

public enum UndoConfirmShakeSensitivity: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case gentle
    case standard
    case firm

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .gentle:
            return "Gentle"
        case .standard:
            return "Standard"
        case .firm:
            return "Firm"
        }
    }

    public var multiplier: Double {
        switch self {
        case .gentle:
            return 0.85
        case .standard:
            return 1.0
        case .firm:
            return 1.2
        }
    }
}

public struct UndoConfirmShakePreferencesSnapshot: Codable, Equatable, Sendable {
    public let isEnabled: Bool
    public let sensitivity: UndoConfirmShakeSensitivity
    public let thresholdMilliG: Int
    public let cooldownMs: Int
    public let showConfirmationBanner: Bool

    public init(
        isEnabled: Bool = false,
        sensitivity: UndoConfirmShakeSensitivity = .standard,
        thresholdMilliG: Int = UndoConfirmShakeBounds.defaultThresholdMilliG,
        cooldownMs: Int = UndoConfirmShakeBounds.defaultCooldownMs,
        showConfirmationBanner: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.sensitivity = sensitivity
        self.thresholdMilliG = UndoConfirmShakeBounds.clampThresholdMilliG(thresholdMilliG)
        self.cooldownMs = UndoConfirmShakeBounds.clampCooldownMs(cooldownMs)
        self.showConfirmationBanner = showConfirmationBanner
    }

    public static let `default` = UndoConfirmShakePreferencesSnapshot()

    public func effectiveThresholdG() -> Double {
        let baseG = Double(thresholdMilliG) / 100.0
        let scaled = baseG * sensitivity.multiplier
        return scaled.isFinite ? scaled : 2.2
    }

    public func triggersUndo(peakAccelerationG: Double) -> Bool {
        guard isEnabled, peakAccelerationG.isFinite, peakAccelerationG > 0 else {
            return false
        }
        return peakAccelerationG >= effectiveThresholdG()
    }

    public func validated() -> UndoConfirmShakePreferencesSnapshot {
        UndoConfirmShakePreferencesSnapshot(
            isEnabled: isEnabled,
            sensitivity: sensitivity,
            thresholdMilliG: thresholdMilliG,
            cooldownMs: cooldownMs,
            showConfirmationBanner: showConfirmationBanner
        )
    }

    private enum CodingKeys: String, CodingKey {
        case isEnabled
        case sensitivity
        case thresholdMilliG
        case cooldownMs
        case showConfirmationBanner
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let isEnabled = try container.decode(Bool.self, forKey: .isEnabled)
        let sensitivity = try container.decode(UndoConfirmShakeSensitivity.self, forKey: .sensitivity)
        let thresholdMilliG = try container.decode(Int.self, forKey: .thresholdMilliG)
        let cooldownMs = try container.decode(Int.self, forKey: .cooldownMs)
        let showConfirmationBanner = try container.decode(Bool.self, forKey: .showConfirmationBanner)

        guard UndoConfirmShakeBounds.isValidThresholdMilliG(thresholdMilliG) else {
            throw DecodingError.dataCorruptedError(
                forKey: .thresholdMilliG,
                in: container,
                debugDescription: "thresholdMilliG out of range"
            )
        }
        guard UndoConfirmShakeBounds.isValidCooldownMs(cooldownMs) else {
            throw DecodingError.dataCorruptedError(
                forKey: .cooldownMs,
                in: container,
                debugDescription: "cooldownMs out of range"
            )
        }

        self.isEnabled = isEnabled
        self.sensitivity = sensitivity
        self.thresholdMilliG = thresholdMilliG
        self.cooldownMs = cooldownMs
        self.showConfirmationBanner = showConfirmationBanner
    }
}

public enum UndoConfirmShakePreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed(String)

    public var displayMessage: String {
        switch self {
        case .corruptedData:
            return "Saved shake-to-undo preferences are corrupted. Defaults were restored."
        case .saveFailed(let reason):
            return "Could not save shake-to-undo preferences: \(reason)"
        }
    }
}

public protocol UndoConfirmShakePreferencesStore: AnyObject {
    func load() -> Result<UndoConfirmShakePreferencesSnapshot?, UndoConfirmShakePreferencesError>
    func save(_ snapshot: UndoConfirmShakePreferencesSnapshot) -> Result<Void, UndoConfirmShakePreferencesError>
    func clear() -> Result<Void, UndoConfirmShakePreferencesError>
}

public final class InMemoryUndoConfirmShakePreferencesStore: UndoConfirmShakePreferencesStore {
    private var stored: UndoConfirmShakePreferencesSnapshot?
    public var nextLoadError: UndoConfirmShakePreferencesError?
    public var nextSaveError: UndoConfirmShakePreferencesError?
    public var nextClearError: UndoConfirmShakePreferencesError?
    public private(set) var saveCount: Int = 0
    public private(set) var clearCount: Int = 0

    public init(initial: UndoConfirmShakePreferencesSnapshot? = nil) {
        self.stored = initial
    }

    public func load() -> Result<UndoConfirmShakePreferencesSnapshot?, UndoConfirmShakePreferencesError> {
        if let error = nextLoadError {
            nextLoadError = nil
            return .failure(error)
        }
        return .success(stored)
    }

    public func save(_ snapshot: UndoConfirmShakePreferencesSnapshot) -> Result<Void, UndoConfirmShakePreferencesError> {
        if let error = nextSaveError {
            nextSaveError = nil
            return .failure(error)
        }
        stored = snapshot.validated()
        saveCount += 1
        return .success(())
    }

    public func clear() -> Result<Void, UndoConfirmShakePreferencesError> {
        if let error = nextClearError {
            nextClearError = nil
            return .failure(error)
        }
        stored = nil
        clearCount += 1
        return .success(())
    }
}

public final class UserDefaultsUndoConfirmShakePreferencesStore: UndoConfirmShakePreferencesStore {
    public static let defaultStorageKey = "com.puzzlegame.undoConfirmShakePreferences.v1"

    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = UserDefaultsUndoConfirmShakePreferencesStore.defaultStorageKey
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() -> Result<UndoConfirmShakePreferencesSnapshot?, UndoConfirmShakePreferencesError> {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return .success(nil)
        }
        do {
            let decoded = try decoder.decode(UndoConfirmShakePreferencesSnapshot.self, from: data)
            return .success(decoded)
        } catch {
            return .failure(.corruptedData)
        }
    }

    public func save(_ snapshot: UndoConfirmShakePreferencesSnapshot) -> Result<Void, UndoConfirmShakePreferencesError> {
        do {
            let data = try encoder.encode(snapshot.validated())
            userDefaults.set(data, forKey: storageKey)
            return .success(())
        } catch {
            return .failure(.saveFailed(error.localizedDescription))
        }
    }

    public func clear() -> Result<Void, UndoConfirmShakePreferencesError> {
        userDefaults.removeObject(forKey: storageKey)
        return .success(())
    }
}

@MainActor
public final class UndoConfirmShakePreferencesController: ObservableObject {
    @Published public private(set) var snapshot: UndoConfirmShakePreferencesSnapshot
    @Published public private(set) var error: UndoConfirmShakePreferencesError?

    private let store: UndoConfirmShakePreferencesStore

    public init(store: UndoConfirmShakePreferencesStore = UserDefaultsUndoConfirmShakePreferencesStore()) {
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
        apply(UndoConfirmShakePreferencesSnapshot(
            isEnabled: value,
            sensitivity: snapshot.sensitivity,
            thresholdMilliG: snapshot.thresholdMilliG,
            cooldownMs: snapshot.cooldownMs,
            showConfirmationBanner: snapshot.showConfirmationBanner
        ))
    }

    @discardableResult
    public func setSensitivity(_ value: UndoConfirmShakeSensitivity) -> Bool {
        apply(UndoConfirmShakePreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            sensitivity: value,
            thresholdMilliG: snapshot.thresholdMilliG,
            cooldownMs: snapshot.cooldownMs,
            showConfirmationBanner: snapshot.showConfirmationBanner
        ))
    }

    @discardableResult
    public func setThresholdMilliG(_ value: Int) -> Bool {
        apply(UndoConfirmShakePreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            sensitivity: snapshot.sensitivity,
            thresholdMilliG: value,
            cooldownMs: snapshot.cooldownMs,
            showConfirmationBanner: snapshot.showConfirmationBanner
        ))
    }

    @discardableResult
    public func setCooldownMs(_ value: Int) -> Bool {
        apply(UndoConfirmShakePreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            sensitivity: snapshot.sensitivity,
            thresholdMilliG: snapshot.thresholdMilliG,
            cooldownMs: value,
            showConfirmationBanner: snapshot.showConfirmationBanner
        ))
    }

    @discardableResult
    public func setShowConfirmationBanner(_ value: Bool) -> Bool {
        apply(UndoConfirmShakePreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            sensitivity: snapshot.sensitivity,
            thresholdMilliG: snapshot.thresholdMilliG,
            cooldownMs: snapshot.cooldownMs,
            showConfirmationBanner: value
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

    private func apply(_ candidate: UndoConfirmShakePreferencesSnapshot) -> Bool {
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

public struct UndoConfirmShakePreferencesErrorBannerView: View {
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

public struct UndoConfirmShakePreferencesCardView: View {
    @ObservedObject private var controller: UndoConfirmShakePreferencesController

    public init(controller: UndoConfirmShakePreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Shake to Undo")
                .font(.headline)

            if let error = controller.error {
                UndoConfirmShakePreferencesErrorBannerView(
                    message: error.displayMessage,
                    onDismiss: { controller.dismissError() }
                )
            }

            Toggle(
                "Enable Shake to Undo",
                isOn: Binding(
                    get: { controller.snapshot.isEnabled },
                    set: { controller.setEnabled($0) }
                )
            )

            Picker(
                "Sensitivity",
                selection: Binding(
                    get: { controller.snapshot.sensitivity },
                    set: { controller.setSensitivity($0) }
                )
            ) {
                ForEach(UndoConfirmShakeSensitivity.allCases) { sensitivity in
                    Text(sensitivity.displayName).tag(sensitivity)
                }
            }
            .disabled(!controller.snapshot.isEnabled)

            Stepper(
                value: Binding(
                    get: { controller.snapshot.thresholdMilliG },
                    set: { controller.setThresholdMilliG($0) }
                ),
                in: UndoConfirmShakeBounds.minThresholdMilliG...UndoConfirmShakeBounds.maxThresholdMilliG,
                step: 10
            ) {
                Text("Threshold: \(controller.snapshot.thresholdMilliG) cg")
            }
            .disabled(!controller.snapshot.isEnabled)

            Stepper(
                value: Binding(
                    get: { controller.snapshot.cooldownMs },
                    set: { controller.setCooldownMs($0) }
                ),
                in: UndoConfirmShakeBounds.minCooldownMs...UndoConfirmShakeBounds.maxCooldownMs,
                step: 50
            ) {
                Text("Cooldown: \(controller.snapshot.cooldownMs) ms")
            }
            .disabled(!controller.snapshot.isEnabled)

            Toggle(
                "Show Confirmation Banner",
                isOn: Binding(
                    get: { controller.snapshot.showConfirmationBanner },
                    set: { controller.setShowConfirmationBanner($0) }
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
