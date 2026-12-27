import Foundation

public enum PocketGuardBounds {
    public static let minIdleLockSeconds: Int = 5
    public static let maxIdleLockSeconds: Int = 120
    public static let defaultIdleLockSeconds: Int = 20

    public static let minUnlockHoldMs: Int = 300
    public static let maxUnlockHoldMs: Int = 2000
    public static let defaultUnlockHoldMs: Int = 800

    public static func isValidIdleLockSeconds(_ value: Int) -> Bool {
        value >= minIdleLockSeconds && value <= maxIdleLockSeconds
    }

    public static func clampIdleLockSeconds(_ value: Int) -> Int {
        Swift.min(maxIdleLockSeconds, Swift.max(minIdleLockSeconds, value))
    }

    public static func isValidUnlockHoldMs(_ value: Int) -> Bool {
        value >= minUnlockHoldMs && value <= maxUnlockHoldMs
    }

    public static func clampUnlockHoldMs(_ value: Int) -> Int {
        Swift.min(maxUnlockHoldMs, Swift.max(minUnlockHoldMs, value))
    }
}

public enum PocketGuardTrigger: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case idleOnly
    case faceDownOnly
    case idleOrFaceDown

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .idleOnly:
            return "Idle Timeout Only"
        case .faceDownOnly:
            return "Face-Down Only"
        case .idleOrFaceDown:
            return "Idle or Face-Down"
        }
    }
}

public struct PocketGuardPreferencesSnapshot: Codable, Equatable, Sendable {
    public let isEnabled: Bool
    public let trigger: PocketGuardTrigger
    public let idleLockSeconds: Int
    public let unlockHoldMs: Int
    public let dimOverlayEnabled: Bool

    public init(
        isEnabled: Bool = true,
        trigger: PocketGuardTrigger = .idleOrFaceDown,
        idleLockSeconds: Int = PocketGuardBounds.defaultIdleLockSeconds,
        unlockHoldMs: Int = PocketGuardBounds.defaultUnlockHoldMs,
        dimOverlayEnabled: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.trigger = trigger
        self.idleLockSeconds = PocketGuardBounds.clampIdleLockSeconds(idleLockSeconds)
        self.unlockHoldMs = PocketGuardBounds.clampUnlockHoldMs(unlockHoldMs)
        self.dimOverlayEnabled = dimOverlayEnabled
    }

    public static let `default` = PocketGuardPreferencesSnapshot()

    public func shouldEngageLock(idleSeconds: Double, isFaceDown: Bool) -> Bool {
        guard isEnabled else {
            return false
        }
        let idleMet = idleSeconds.isFinite && idleSeconds >= 0 && idleSeconds >= Double(idleLockSeconds)
        switch trigger {
        case .idleOnly:
            return idleMet
        case .faceDownOnly:
            return isFaceDown
        case .idleOrFaceDown:
            return idleMet || isFaceDown
        }
    }

    public func unlockProgress(heldMs: Double) -> Double {
        guard isEnabled, heldMs.isFinite, heldMs > 0 else {
            return 0
        }
        let required = Double(unlockHoldMs)
        guard required.isFinite, required > 0 else {
            return 0
        }
        let ratio = heldMs / required
        guard ratio.isFinite else {
            return 1
        }
        return Swift.min(1, Swift.max(0, ratio))
    }

    public func validated() -> PocketGuardPreferencesSnapshot {
        PocketGuardPreferencesSnapshot(
            isEnabled: isEnabled,
            trigger: trigger,
            idleLockSeconds: idleLockSeconds,
            unlockHoldMs: unlockHoldMs,
            dimOverlayEnabled: dimOverlayEnabled
        )
    }

    private enum CodingKeys: String, CodingKey {
        case isEnabled
        case trigger
        case idleLockSeconds
        case unlockHoldMs
        case dimOverlayEnabled
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let isEnabled = try container.decode(Bool.self, forKey: .isEnabled)
        let trigger = try container.decode(PocketGuardTrigger.self, forKey: .trigger)
        let idleLockSeconds = try container.decode(Int.self, forKey: .idleLockSeconds)
        let unlockHoldMs = try container.decode(Int.self, forKey: .unlockHoldMs)
        let dimOverlayEnabled = try container.decode(Bool.self, forKey: .dimOverlayEnabled)

        guard PocketGuardBounds.isValidIdleLockSeconds(idleLockSeconds) else {
            throw DecodingError.dataCorruptedError(
                forKey: .idleLockSeconds,
                in: container,
                debugDescription: "idleLockSeconds out of range"
            )
        }
        guard PocketGuardBounds.isValidUnlockHoldMs(unlockHoldMs) else {
            throw DecodingError.dataCorruptedError(
                forKey: .unlockHoldMs,
                in: container,
                debugDescription: "unlockHoldMs out of range"
            )
        }

        self.isEnabled = isEnabled
        self.trigger = trigger
        self.idleLockSeconds = idleLockSeconds
        self.unlockHoldMs = unlockHoldMs
        self.dimOverlayEnabled = dimOverlayEnabled
    }
}

public enum PocketGuardPreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed(String)

    public var displayMessage: String {
        switch self {
        case .corruptedData:
            return "Saved pocket guard preferences are corrupted. Defaults were restored."
        case .saveFailed(let reason):
            return "Could not save pocket guard preferences: \(reason)"
        }
    }
}

public protocol PocketGuardPreferencesStore: AnyObject {
    func load() -> Result<PocketGuardPreferencesSnapshot?, PocketGuardPreferencesError>
    func save(_ snapshot: PocketGuardPreferencesSnapshot) -> Result<Void, PocketGuardPreferencesError>
    func clear() -> Result<Void, PocketGuardPreferencesError>
}

public final class InMemoryPocketGuardPreferencesStore: PocketGuardPreferencesStore {
    private var stored: PocketGuardPreferencesSnapshot?
    public var nextLoadError: PocketGuardPreferencesError?
    public var nextSaveError: PocketGuardPreferencesError?
    public var nextClearError: PocketGuardPreferencesError?
    public private(set) var saveCount: Int = 0
    public private(set) var clearCount: Int = 0

    public init(initial: PocketGuardPreferencesSnapshot? = nil) {
        self.stored = initial
    }

    public func load() -> Result<PocketGuardPreferencesSnapshot?, PocketGuardPreferencesError> {
        if let error = nextLoadError {
            nextLoadError = nil
            return .failure(error)
        }
        return .success(stored)
    }

    public func save(_ snapshot: PocketGuardPreferencesSnapshot) -> Result<Void, PocketGuardPreferencesError> {
        if let error = nextSaveError {
            nextSaveError = nil
            return .failure(error)
        }
        stored = snapshot.validated()
        saveCount += 1
        return .success(())
    }

    public func clear() -> Result<Void, PocketGuardPreferencesError> {
        if let error = nextClearError {
            nextClearError = nil
            return .failure(error)
        }
        stored = nil
        clearCount += 1
        return .success(())
    }
}

public final class UserDefaultsPocketGuardPreferencesStore: PocketGuardPreferencesStore {
    public static let defaultStorageKey = "com.puzzlegame.pocketGuardPreferences.v1"

    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = UserDefaultsPocketGuardPreferencesStore.defaultStorageKey
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() -> Result<PocketGuardPreferencesSnapshot?, PocketGuardPreferencesError> {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return .success(nil)
        }
        do {
            let decoded = try decoder.decode(PocketGuardPreferencesSnapshot.self, from: data)
            return .success(decoded)
        } catch {
            return .failure(.corruptedData)
        }
    }

    public func save(_ snapshot: PocketGuardPreferencesSnapshot) -> Result<Void, PocketGuardPreferencesError> {
        do {
            let data = try encoder.encode(snapshot.validated())
            userDefaults.set(data, forKey: storageKey)
            return .success(())
        } catch {
            return .failure(.saveFailed(error.localizedDescription))
        }
    }

    public func clear() -> Result<Void, PocketGuardPreferencesError> {
        userDefaults.removeObject(forKey: storageKey)
        return .success(())
    }
}

@MainActor
public final class PocketGuardPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: PocketGuardPreferencesSnapshot
    @Published public private(set) var error: PocketGuardPreferencesError?

    private let store: PocketGuardPreferencesStore

    public init(store: PocketGuardPreferencesStore = UserDefaultsPocketGuardPreferencesStore()) {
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
        apply(PocketGuardPreferencesSnapshot(
            isEnabled: value,
            trigger: snapshot.trigger,
            idleLockSeconds: snapshot.idleLockSeconds,
            unlockHoldMs: snapshot.unlockHoldMs,
            dimOverlayEnabled: snapshot.dimOverlayEnabled
        ))
    }

    @discardableResult
    public func setTrigger(_ value: PocketGuardTrigger) -> Bool {
        apply(PocketGuardPreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            trigger: value,
            idleLockSeconds: snapshot.idleLockSeconds,
            unlockHoldMs: snapshot.unlockHoldMs,
            dimOverlayEnabled: snapshot.dimOverlayEnabled
        ))
    }

    @discardableResult
    public func setIdleLockSeconds(_ value: Int) -> Bool {
        apply(PocketGuardPreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            trigger: snapshot.trigger,
            idleLockSeconds: value,
            unlockHoldMs: snapshot.unlockHoldMs,
            dimOverlayEnabled: snapshot.dimOverlayEnabled
        ))
    }

    @discardableResult
    public func setUnlockHoldMs(_ value: Int) -> Bool {
        apply(PocketGuardPreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            trigger: snapshot.trigger,
            idleLockSeconds: snapshot.idleLockSeconds,
            unlockHoldMs: value,
            dimOverlayEnabled: snapshot.dimOverlayEnabled
        ))
    }

    @discardableResult
    public func setDimOverlayEnabled(_ value: Bool) -> Bool {
        apply(PocketGuardPreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            trigger: snapshot.trigger,
            idleLockSeconds: snapshot.idleLockSeconds,
            unlockHoldMs: snapshot.unlockHoldMs,
            dimOverlayEnabled: value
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

    private func apply(_ candidate: PocketGuardPreferencesSnapshot) -> Bool {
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

public struct PocketGuardPreferencesErrorBannerView: View {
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

public struct PocketGuardPreferencesCardView: View {
    @ObservedObject private var controller: PocketGuardPreferencesController

    public init(controller: PocketGuardPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Pocket Guard")
                .font(.headline)

            if let error = controller.error {
                PocketGuardPreferencesErrorBannerView(
                    message: error.displayMessage,
                    onDismiss: { controller.dismissError() }
                )
            }

            Toggle(
                "Enable Pocket Guard",
                isOn: Binding(
                    get: { controller.snapshot.isEnabled },
                    set: { controller.setEnabled($0) }
                )
            )

            Picker(
                "Lock Trigger",
                selection: Binding(
                    get: { controller.snapshot.trigger },
                    set: { controller.setTrigger($0) }
                )
            ) {
                ForEach(PocketGuardTrigger.allCases) { trigger in
                    Text(trigger.displayName).tag(trigger)
                }
            }
            .disabled(!controller.snapshot.isEnabled)

            Stepper(
                value: Binding(
                    get: { controller.snapshot.idleLockSeconds },
                    set: { controller.setIdleLockSeconds($0) }
                ),
                in: PocketGuardBounds.minIdleLockSeconds...PocketGuardBounds.maxIdleLockSeconds,
                step: 5
            ) {
                Text("Idle Lock Delay: \(controller.snapshot.idleLockSeconds) s")
            }
            .disabled(!controller.snapshot.isEnabled || controller.snapshot.trigger == .faceDownOnly)

            Stepper(
                value: Binding(
                    get: { controller.snapshot.unlockHoldMs },
                    set: { controller.setUnlockHoldMs($0) }
                ),
                in: PocketGuardBounds.minUnlockHoldMs...PocketGuardBounds.maxUnlockHoldMs,
                step: 100
            ) {
                Text("Unlock Hold Duration: \(controller.snapshot.unlockHoldMs) ms")
            }
            .disabled(!controller.snapshot.isEnabled)

            Toggle(
                "Dim Locked Overlay",
                isOn: Binding(
                    get: { controller.snapshot.dimOverlayEnabled },
                    set: { controller.setDimOverlayEnabled($0) }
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
