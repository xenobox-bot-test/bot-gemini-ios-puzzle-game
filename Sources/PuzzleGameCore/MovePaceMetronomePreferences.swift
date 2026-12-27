import Foundation

public enum MovePaceMetronomeBounds {
    public static let minTargetBPM: Int = 20
    public static let maxTargetBPM: Int = 120
    public static let defaultTargetBPM: Int = 50

    public static let minTolerancePercent: Int = 5
    public static let maxTolerancePercent: Int = 30
    public static let defaultTolerancePercent: Int = 15

    public static func isValidTargetBPM(_ value: Int) -> Bool {
        value >= minTargetBPM && value <= maxTargetBPM
    }

    public static func clampTargetBPM(_ value: Int) -> Int {
        Swift.min(maxTargetBPM, Swift.max(minTargetBPM, value))
    }

    public static func isValidTolerancePercent(_ value: Int) -> Bool {
        value >= minTolerancePercent && value <= maxTolerancePercent
    }

    public static func clampTolerancePercent(_ value: Int) -> Int {
        Swift.min(maxTolerancePercent, Swift.max(minTolerancePercent, value))
    }
}

public enum MovePaceMetronomeCue: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case tick
    case hapticPulse
    case subtleFlash

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .tick:
            return "Audio Tick"
        case .hapticPulse:
            return "Haptic Pulse"
        case .subtleFlash:
            return "Subtle Border Flash"
        }
    }
}

public struct MovePaceMetronomePreferencesSnapshot: Codable, Equatable, Sendable {
    public let isEnabled: Bool
    public let cue: MovePaceMetronomeCue
    public let targetBPM: Int
    public let tolerancePercent: Int
    public let disableInLowPowerMode: Bool

    public init(
        isEnabled: Bool = false,
        cue: MovePaceMetronomeCue = .hapticPulse,
        targetBPM: Int = MovePaceMetronomeBounds.defaultTargetBPM,
        tolerancePercent: Int = MovePaceMetronomeBounds.defaultTolerancePercent,
        disableInLowPowerMode: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.cue = cue
        self.targetBPM = MovePaceMetronomeBounds.clampTargetBPM(targetBPM)
        self.tolerancePercent = MovePaceMetronomeBounds.clampTolerancePercent(tolerancePercent)
        self.disableInLowPowerMode = disableInLowPowerMode
    }

    public static let `default` = MovePaceMetronomePreferencesSnapshot()

    public func beatIntervalSeconds() -> Double {
        let bpm = Double(targetBPM)
        guard bpm.isFinite, bpm > 0 else {
            return 60.0 / Double(MovePaceMetronomeBounds.defaultTargetBPM)
        }
        let interval = 60.0 / bpm
        return interval.isFinite ? interval : 1.2
    }

    public func isWithinPace(moveDurationSeconds: Double, isLowPowerMode: Bool) -> Bool {
        guard isEnabled, moveDurationSeconds.isFinite, moveDurationSeconds > 0 else {
            return false
        }
        if disableInLowPowerMode && isLowPowerMode {
            return false
        }
        let target = beatIntervalSeconds()
        let tolerance = target * (Double(tolerancePercent) / 100.0)
        guard tolerance.isFinite else {
            return false
        }
        return abs(moveDurationSeconds - target) <= tolerance
    }

    public func validated() -> MovePaceMetronomePreferencesSnapshot {
        MovePaceMetronomePreferencesSnapshot(
            isEnabled: isEnabled,
            cue: cue,
            targetBPM: targetBPM,
            tolerancePercent: tolerancePercent,
            disableInLowPowerMode: disableInLowPowerMode
        )
    }

    private enum CodingKeys: String, CodingKey {
        case isEnabled
        case cue
        case targetBPM
        case tolerancePercent
        case disableInLowPowerMode
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let isEnabled = try container.decode(Bool.self, forKey: .isEnabled)
        let cue = try container.decode(MovePaceMetronomeCue.self, forKey: .cue)
        let targetBPM = try container.decode(Int.self, forKey: .targetBPM)
        let tolerancePercent = try container.decode(Int.self, forKey: .tolerancePercent)
        let disableInLowPowerMode = try container.decode(Bool.self, forKey: .disableInLowPowerMode)

        guard MovePaceMetronomeBounds.isValidTargetBPM(targetBPM) else {
            throw DecodingError.dataCorruptedError(
                forKey: .targetBPM,
                in: container,
                debugDescription: "targetBPM out of range"
            )
        }
        guard MovePaceMetronomeBounds.isValidTolerancePercent(tolerancePercent) else {
            throw DecodingError.dataCorruptedError(
                forKey: .tolerancePercent,
                in: container,
                debugDescription: "tolerancePercent out of range"
            )
        }

        self.isEnabled = isEnabled
        self.cue = cue
        self.targetBPM = targetBPM
        self.tolerancePercent = tolerancePercent
        self.disableInLowPowerMode = disableInLowPowerMode
    }
}

public enum MovePaceMetronomePreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed(String)

    public var displayMessage: String {
        switch self {
        case .corruptedData:
            return "Saved move pace metronome preferences are corrupted. Defaults were restored."
        case .saveFailed(let reason):
            return "Could not save move pace metronome preferences: \(reason)"
        }
    }
}

public protocol MovePaceMetronomePreferencesStore: AnyObject {
    func load() -> Result<MovePaceMetronomePreferencesSnapshot?, MovePaceMetronomePreferencesError>
    func save(_ snapshot: MovePaceMetronomePreferencesSnapshot) -> Result<Void, MovePaceMetronomePreferencesError>
    func clear() -> Result<Void, MovePaceMetronomePreferencesError>
}

public final class InMemoryMovePaceMetronomePreferencesStore: MovePaceMetronomePreferencesStore {
    private var stored: MovePaceMetronomePreferencesSnapshot?
    public var nextLoadError: MovePaceMetronomePreferencesError?
    public var nextSaveError: MovePaceMetronomePreferencesError?
    public var nextClearError: MovePaceMetronomePreferencesError?
    public private(set) var saveCount: Int = 0
    public private(set) var clearCount: Int = 0

    public init(initial: MovePaceMetronomePreferencesSnapshot? = nil) {
        self.stored = initial
    }

    public func load() -> Result<MovePaceMetronomePreferencesSnapshot?, MovePaceMetronomePreferencesError> {
        if let error = nextLoadError {
            nextLoadError = nil
            return .failure(error)
        }
        return .success(stored)
    }

    public func save(_ snapshot: MovePaceMetronomePreferencesSnapshot) -> Result<Void, MovePaceMetronomePreferencesError> {
        if let error = nextSaveError {
            nextSaveError = nil
            return .failure(error)
        }
        stored = snapshot.validated()
        saveCount += 1
        return .success(())
    }

    public func clear() -> Result<Void, MovePaceMetronomePreferencesError> {
        if let error = nextClearError {
            nextClearError = nil
            return .failure(error)
        }
        stored = nil
        clearCount += 1
        return .success(())
    }
}

public final class UserDefaultsMovePaceMetronomePreferencesStore: MovePaceMetronomePreferencesStore {
    public static let defaultStorageKey = "com.puzzlegame.movePaceMetronomePreferences.v1"

    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = UserDefaultsMovePaceMetronomePreferencesStore.defaultStorageKey
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() -> Result<MovePaceMetronomePreferencesSnapshot?, MovePaceMetronomePreferencesError> {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return .success(nil)
        }
        do {
            let decoded = try decoder.decode(MovePaceMetronomePreferencesSnapshot.self, from: data)
            return .success(decoded)
        } catch {
            return .failure(.corruptedData)
        }
    }

    public func save(_ snapshot: MovePaceMetronomePreferencesSnapshot) -> Result<Void, MovePaceMetronomePreferencesError> {
        do {
            let data = try encoder.encode(snapshot.validated())
            userDefaults.set(data, forKey: storageKey)
            return .success(())
        } catch {
            return .failure(.saveFailed(error.localizedDescription))
        }
    }

    public func clear() -> Result<Void, MovePaceMetronomePreferencesError> {
        userDefaults.removeObject(forKey: storageKey)
        return .success(())
    }
}

@MainActor
public final class MovePaceMetronomePreferencesController: ObservableObject {
    @Published public private(set) var snapshot: MovePaceMetronomePreferencesSnapshot
    @Published public private(set) var error: MovePaceMetronomePreferencesError?

    private let store: MovePaceMetronomePreferencesStore

    public init(store: MovePaceMetronomePreferencesStore = UserDefaultsMovePaceMetronomePreferencesStore()) {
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
        apply(MovePaceMetronomePreferencesSnapshot(
            isEnabled: value,
            cue: snapshot.cue,
            targetBPM: snapshot.targetBPM,
            tolerancePercent: snapshot.tolerancePercent,
            disableInLowPowerMode: snapshot.disableInLowPowerMode
        ))
    }

    @discardableResult
    public func setCue(_ value: MovePaceMetronomeCue) -> Bool {
        apply(MovePaceMetronomePreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            cue: value,
            targetBPM: snapshot.targetBPM,
            tolerancePercent: snapshot.tolerancePercent,
            disableInLowPowerMode: snapshot.disableInLowPowerMode
        ))
    }

    @discardableResult
    public func setTargetBPM(_ value: Int) -> Bool {
        apply(MovePaceMetronomePreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            cue: snapshot.cue,
            targetBPM: value,
            tolerancePercent: snapshot.tolerancePercent,
            disableInLowPowerMode: snapshot.disableInLowPowerMode
        ))
    }

    @discardableResult
    public func setTolerancePercent(_ value: Int) -> Bool {
        apply(MovePaceMetronomePreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            cue: snapshot.cue,
            targetBPM: snapshot.targetBPM,
            tolerancePercent: value,
            disableInLowPowerMode: snapshot.disableInLowPowerMode
        ))
    }

    @discardableResult
    public func setDisableInLowPowerMode(_ value: Bool) -> Bool {
        apply(MovePaceMetronomePreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            cue: snapshot.cue,
            targetBPM: snapshot.targetBPM,
            tolerancePercent: snapshot.tolerancePercent,
            disableInLowPowerMode: value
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

    private func apply(_ candidate: MovePaceMetronomePreferencesSnapshot) -> Bool {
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

public struct MovePaceMetronomePreferencesErrorBannerView: View {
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

public struct MovePaceMetronomePreferencesCardView: View {
    @ObservedObject private var controller: MovePaceMetronomePreferencesController

    public init(controller: MovePaceMetronomePreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Move Pace Metronome")
                .font(.headline)

            if let error = controller.error {
                MovePaceMetronomePreferencesErrorBannerView(
                    message: error.displayMessage,
                    onDismiss: { controller.dismissError() }
                )
            }

            Toggle(
                "Enable Pace Metronome",
                isOn: Binding(
                    get: { controller.snapshot.isEnabled },
                    set: { controller.setEnabled($0) }
                )
            )

            Picker(
                "Cue Type",
                selection: Binding(
                    get: { controller.snapshot.cue },
                    set: { controller.setCue($0) }
                )
            ) {
                ForEach(MovePaceMetronomeCue.allCases) { cue in
                    Text(cue.displayName).tag(cue)
                }
            }
            .disabled(!controller.snapshot.isEnabled)

            Stepper(
                value: Binding(
                    get: { controller.snapshot.targetBPM },
                    set: { controller.setTargetBPM($0) }
                ),
                in: MovePaceMetronomeBounds.minTargetBPM...MovePaceMetronomeBounds.maxTargetBPM,
                step: 5
            ) {
                Text("Target Pace: \(controller.snapshot.targetBPM) BPM")
            }
            .disabled(!controller.snapshot.isEnabled)

            Stepper(
                value: Binding(
                    get: { controller.snapshot.tolerancePercent },
                    set: { controller.setTolerancePercent($0) }
                ),
                in: MovePaceMetronomeBounds.minTolerancePercent...MovePaceMetronomeBounds.maxTolerancePercent,
                step: 5
            ) {
                Text("Tolerance: \(controller.snapshot.tolerancePercent)%")
            }
            .disabled(!controller.snapshot.isEnabled)

            Toggle(
                "Disable in Low Power Mode",
                isOn: Binding(
                    get: { controller.snapshot.disableInLowPowerMode },
                    set: { controller.setDisableInLowPowerMode($0) }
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
