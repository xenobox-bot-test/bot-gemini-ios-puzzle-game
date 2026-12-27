import Foundation

public enum SoundDuckingBounds {
    public static let minDuckPercent: Int = 10
    public static let maxDuckPercent: Int = 80
    public static let defaultDuckPercent: Int = 40
    public static let minRestoreDelayMs: Int = 100
    public static let maxRestoreDelayMs: Int = 1500
    public static let defaultRestoreDelayMs: Int = 350

    public static func isValidDuckPercent(_ value: Int) -> Bool {
        value >= minDuckPercent && value <= maxDuckPercent
    }

    public static func clampDuckPercent(_ value: Int) -> Int {
        Swift.min(maxDuckPercent, Swift.max(minDuckPercent, value))
    }

    public static func isValidRestoreDelayMs(_ value: Int) -> Bool {
        value >= minRestoreDelayMs && value <= maxRestoreDelayMs
    }

    public static func clampRestoreDelayMs(_ value: Int) -> Int {
        Swift.min(maxRestoreDelayMs, Swift.max(minRestoreDelayMs, value))
    }
}

public enum SoundDuckingStrength: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case off
    case subtle
    case strong

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .off:
            return "Off"
        case .subtle:
            return "Subtle"
        case .strong:
            return "Strong"
        }
    }
}

public struct SoundDuckingPreferencesSnapshot: Codable, Equatable, Sendable {
    public let strength: SoundDuckingStrength
    public let duckPercent: Int
    public let restoreDelayMs: Int
    public let duckDuringMilestone: Bool
    public let respectSilentSwitch: Bool

    public init(
        strength: SoundDuckingStrength = .subtle,
        duckPercent: Int = SoundDuckingBounds.defaultDuckPercent,
        restoreDelayMs: Int = SoundDuckingBounds.defaultRestoreDelayMs,
        duckDuringMilestone: Bool = true,
        respectSilentSwitch: Bool = true
    ) {
        self.strength = strength
        self.duckPercent = SoundDuckingBounds.clampDuckPercent(duckPercent)
        self.restoreDelayMs = SoundDuckingBounds.clampRestoreDelayMs(restoreDelayMs)
        self.duckDuringMilestone = duckDuringMilestone
        self.respectSilentSwitch = respectSilentSwitch
    }

    public static let `default` = SoundDuckingPreferencesSnapshot()

    public func effectiveBackgroundVolume(baseVolume: Double) -> Double {
        let clampedBase = Swift.min(1.0, Swift.max(0.0, baseVolume))
        guard strength != .off else {
            return clampedBase
        }
        let factor = strength == .strong ? 1.0 : 0.6
        let reduction = (Double(duckPercent) / 100.0) * factor
        return Swift.max(0.0, clampedBase * (1.0 - reduction))
    }

    public func validated() -> SoundDuckingPreferencesSnapshot {
        SoundDuckingPreferencesSnapshot(
            strength: strength,
            duckPercent: duckPercent,
            restoreDelayMs: restoreDelayMs,
            duckDuringMilestone: duckDuringMilestone,
            respectSilentSwitch: respectSilentSwitch
        )
    }

    private enum CodingKeys: String, CodingKey {
        case strength
        case duckPercent
        case restoreDelayMs
        case duckDuringMilestone
        case respectSilentSwitch
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let strength = try container.decodeIfPresent(SoundDuckingStrength.self, forKey: .strength) ?? .subtle
        let duckPercent = try container.decodeIfPresent(Int.self, forKey: .duckPercent)
            ?? SoundDuckingBounds.defaultDuckPercent
        let restoreDelayMs = try container.decodeIfPresent(Int.self, forKey: .restoreDelayMs)
            ?? SoundDuckingBounds.defaultRestoreDelayMs
        let duckDuringMilestone = try container.decodeIfPresent(Bool.self, forKey: .duckDuringMilestone) ?? true
        let respectSilentSwitch = try container.decodeIfPresent(Bool.self, forKey: .respectSilentSwitch) ?? true

        guard SoundDuckingBounds.isValidDuckPercent(duckPercent) else {
            throw DecodingError.dataCorruptedError(
                forKey: .duckPercent,
                in: container,
                debugDescription: "duckPercent out of bounds"
            )
        }
        guard SoundDuckingBounds.isValidRestoreDelayMs(restoreDelayMs) else {
            throw DecodingError.dataCorruptedError(
                forKey: .restoreDelayMs,
                in: container,
                debugDescription: "restoreDelayMs out of bounds"
            )
        }

        self.init(
            strength: strength,
            duckPercent: duckPercent,
            restoreDelayMs: restoreDelayMs,
            duckDuringMilestone: duckDuringMilestone,
            respectSilentSwitch: respectSilentSwitch
        )
    }
}

public enum SoundDuckingPreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed(String)

    public var userMessage: String {
        switch self {
        case .corruptedData:
            return "Saved sound ducking settings could not be read."
        case .saveFailed(let detail):
            return "Could not save sound ducking settings: \(detail)"
        }
    }
}

public protocol SoundDuckingPreferencesStore: AnyObject {
    func load() -> Result<SoundDuckingPreferencesSnapshot?, SoundDuckingPreferencesError>
    func save(_ snapshot: SoundDuckingPreferencesSnapshot) -> Result<Void, SoundDuckingPreferencesError>
    func clear() -> Result<Void, SoundDuckingPreferencesError>
}

public final class InMemorySoundDuckingPreferencesStore: SoundDuckingPreferencesStore {
    public private(set) var stored: SoundDuckingPreferencesSnapshot?
    public private(set) var saveCallCount: Int = 0
    public private(set) var clearCallCount: Int = 0
    public var nextLoadError: SoundDuckingPreferencesError?
    public var nextSaveError: SoundDuckingPreferencesError?
    public var nextClearError: SoundDuckingPreferencesError?

    public init(initial: SoundDuckingPreferencesSnapshot? = nil) {
        self.stored = initial
    }

    public func load() -> Result<SoundDuckingPreferencesSnapshot?, SoundDuckingPreferencesError> {
        if let error = nextLoadError {
            nextLoadError = nil
            return .failure(error)
        }
        return .success(stored?.validated())
    }

    public func save(_ snapshot: SoundDuckingPreferencesSnapshot) -> Result<Void, SoundDuckingPreferencesError> {
        saveCallCount += 1
        if let error = nextSaveError {
            nextSaveError = nil
            return .failure(error)
        }
        stored = snapshot.validated()
        return .success(())
    }

    public func clear() -> Result<Void, SoundDuckingPreferencesError> {
        clearCallCount += 1
        if let error = nextClearError {
            nextClearError = nil
            return .failure(error)
        }
        stored = nil
        return .success(())
    }
}

public final class UserDefaultsSoundDuckingPreferencesStore: SoundDuckingPreferencesStore {
    public static let defaultStorageKey = "com.puzzlegame.soundDuckingPreferences.v1"

    private let defaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        defaults: UserDefaults = .standard,
        storageKey: String = UserDefaultsSoundDuckingPreferencesStore.defaultStorageKey
    ) {
        self.defaults = defaults
        self.storageKey = storageKey
    }

    public func load() -> Result<SoundDuckingPreferencesSnapshot?, SoundDuckingPreferencesError> {
        guard let data = defaults.data(forKey: storageKey) else {
            return .success(nil)
        }
        do {
            let decoded = try decoder.decode(SoundDuckingPreferencesSnapshot.self, from: data)
            return .success(decoded.validated())
        } catch {
            return .failure(.corruptedData)
        }
    }

    public func save(_ snapshot: SoundDuckingPreferencesSnapshot) -> Result<Void, SoundDuckingPreferencesError> {
        do {
            let data = try encoder.encode(snapshot.validated())
            defaults.set(data, forKey: storageKey)
            return .success(())
        } catch {
            return .failure(.saveFailed(error.localizedDescription))
        }
    }

    public func clear() -> Result<Void, SoundDuckingPreferencesError> {
        defaults.removeObject(forKey: storageKey)
        return .success(())
    }
}

@MainActor
public final class SoundDuckingPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: SoundDuckingPreferencesSnapshot
    @Published public private(set) var error: SoundDuckingPreferencesError?

    private let store: SoundDuckingPreferencesStore

    public init(store: SoundDuckingPreferencesStore = InMemorySoundDuckingPreferencesStore()) {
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
    public func setStrength(_ strength: SoundDuckingStrength) -> Bool {
        apply(
            SoundDuckingPreferencesSnapshot(
                strength: strength,
                duckPercent: snapshot.duckPercent,
                restoreDelayMs: snapshot.restoreDelayMs,
                duckDuringMilestone: snapshot.duckDuringMilestone,
                respectSilentSwitch: snapshot.respectSilentSwitch
            )
        )
    }

    @discardableResult
    public func setDuckPercent(_ percent: Int) -> Bool {
        apply(
            SoundDuckingPreferencesSnapshot(
                strength: snapshot.strength,
                duckPercent: percent,
                restoreDelayMs: snapshot.restoreDelayMs,
                duckDuringMilestone: snapshot.duckDuringMilestone,
                respectSilentSwitch: snapshot.respectSilentSwitch
            )
        )
    }

    @discardableResult
    public func setRestoreDelayMs(_ ms: Int) -> Bool {
        apply(
            SoundDuckingPreferencesSnapshot(
                strength: snapshot.strength,
                duckPercent: snapshot.duckPercent,
                restoreDelayMs: ms,
                duckDuringMilestone: snapshot.duckDuringMilestone,
                respectSilentSwitch: snapshot.respectSilentSwitch
            )
        )
    }

    @discardableResult
    public func setDuckDuringMilestone(_ enabled: Bool) -> Bool {
        apply(
            SoundDuckingPreferencesSnapshot(
                strength: snapshot.strength,
                duckPercent: snapshot.duckPercent,
                restoreDelayMs: snapshot.restoreDelayMs,
                duckDuringMilestone: enabled,
                respectSilentSwitch: snapshot.respectSilentSwitch
            )
        )
    }

    @discardableResult
    public func setRespectSilentSwitch(_ enabled: Bool) -> Bool {
        apply(
            SoundDuckingPreferencesSnapshot(
                strength: snapshot.strength,
                duckPercent: snapshot.duckPercent,
                restoreDelayMs: snapshot.restoreDelayMs,
                duckDuringMilestone: snapshot.duckDuringMilestone,
                respectSilentSwitch: enabled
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

    private func apply(_ candidate: SoundDuckingPreferencesSnapshot) -> Bool {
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

public struct SoundDuckingPreferencesErrorBannerView: View {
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

public struct SoundDuckingPreferencesCardView: View {
    @ObservedObject public var controller: SoundDuckingPreferencesController

    public init(controller: SoundDuckingPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let error = controller.error {
                SoundDuckingPreferencesErrorBannerView(
                    message: error.userMessage,
                    onDismiss: { controller.dismissError() }
                )
            }
            Picker(
                "Ducking Strength",
                selection: Binding(
                    get: { controller.snapshot.strength },
                    set: { _ = controller.setStrength($0) }
                )
            ) {
                ForEach(SoundDuckingStrength.allCases) { option in
                    Text(option.displayName).tag(option)
                }
            }
            Stepper(
                "Duck Level: \(controller.snapshot.duckPercent)%",
                value: Binding(
                    get: { controller.snapshot.duckPercent },
                    set: { _ = controller.setDuckPercent($0) }
                ),
                in: SoundDuckingBounds.minDuckPercent...SoundDuckingBounds.maxDuckPercent,
                step: 5
            )
            .disabled(controller.snapshot.strength == .off)
            Stepper(
                "Restore Delay: \(controller.snapshot.restoreDelayMs)ms",
                value: Binding(
                    get: { controller.snapshot.restoreDelayMs },
                    set: { _ = controller.setRestoreDelayMs($0) }
                ),
                in: SoundDuckingBounds.minRestoreDelayMs...SoundDuckingBounds.maxRestoreDelayMs,
                step: 50
            )
            .disabled(controller.snapshot.strength == .off)
            Toggle(
                "Duck During Milestones",
                isOn: Binding(
                    get: { controller.snapshot.duckDuringMilestone },
                    set: { _ = controller.setDuckDuringMilestone($0) }
                )
            )
            .disabled(controller.snapshot.strength == .off)
            Toggle(
                "Respect Silent Switch",
                isOn: Binding(
                    get: { controller.snapshot.respectSilentSwitch },
                    set: { _ = controller.setRespectSilentSwitch($0) }
                )
            )
        }
    }
}
#endif
