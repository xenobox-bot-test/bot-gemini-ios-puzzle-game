import Foundation

public enum FeldsparPulseCadence: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case gentle
    case rhythmic
    case brisk

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .gentle:
            return "Gentle"
        case .rhythmic:
            return "Rhythmic"
        case .brisk:
            return "Brisk"
        }
    }

    public var cycleSeconds: Double {
        switch self {
        case .gentle:
            return 4.0
        case .rhythmic:
            return 2.4
        case .brisk:
            return 1.2
        }
    }
}

public enum FeldsparSheenPulseBounds {
    public static let minSheenStrength: Double = 0.0
    public static let maxSheenStrength: Double = 1.0
    public static let defaultSheenStrength: Double = 0.50

    public static let minSpecularAngleDegrees: Double = 0.0
    public static let maxSpecularAngleDegrees: Double = 90.0
    public static let defaultSpecularAngleDegrees: Double = 35.0

    public static let defaultPulseCadence: FeldsparPulseCadence = .rhythmic
    public static let defaultPauseWhenIdleEnabled: Bool = true

    public static func isValidSheenStrength(_ value: Double) -> Bool {
        value.isFinite && value >= minSheenStrength && value <= maxSheenStrength
    }

    public static func clampSheenStrength(_ value: Double) -> Double {
        guard value.isFinite else { return defaultSheenStrength }
        let clamped = min(max(value, minSheenStrength), maxSheenStrength)
        return clamped == 0.0 ? 0.0 : clamped
    }

    public static func isValidSpecularAngleDegrees(_ value: Double) -> Bool {
        value.isFinite && value >= minSpecularAngleDegrees && value <= maxSpecularAngleDegrees
    }

    public static func clampSpecularAngleDegrees(_ value: Double) -> Double {
        guard value.isFinite else { return defaultSpecularAngleDegrees }
        let clamped = min(max(value, minSpecularAngleDegrees), maxSpecularAngleDegrees)
        return clamped == 0.0 ? 0.0 : clamped
    }
}

public struct FeldsparSheenPulsePreferencesSnapshot: Codable, Equatable, Sendable {
    public var pulseCadence: FeldsparPulseCadence
    public var sheenStrength: Double
    public var specularAngleDegrees: Double
    public var pauseWhenIdleEnabled: Bool

    public static let `default` = FeldsparSheenPulsePreferencesSnapshot(
        pulseCadence: FeldsparSheenPulseBounds.defaultPulseCadence,
        sheenStrength: FeldsparSheenPulseBounds.defaultSheenStrength,
        specularAngleDegrees: FeldsparSheenPulseBounds.defaultSpecularAngleDegrees,
        pauseWhenIdleEnabled: FeldsparSheenPulseBounds.defaultPauseWhenIdleEnabled
    )

    public init(
        pulseCadence: FeldsparPulseCadence = FeldsparSheenPulseBounds.defaultPulseCadence,
        sheenStrength: Double = FeldsparSheenPulseBounds.defaultSheenStrength,
        specularAngleDegrees: Double = FeldsparSheenPulseBounds.defaultSpecularAngleDegrees,
        pauseWhenIdleEnabled: Bool = FeldsparSheenPulseBounds.defaultPauseWhenIdleEnabled
    ) {
        self.pulseCadence = pulseCadence
        self.sheenStrength = FeldsparSheenPulseBounds.clampSheenStrength(sheenStrength)
        self.specularAngleDegrees = FeldsparSheenPulseBounds.clampSpecularAngleDegrees(specularAngleDegrees)
        self.pauseWhenIdleEnabled = pauseWhenIdleEnabled
    }

    private enum CodingKeys: String, CodingKey {
        case pulseCadence
        case sheenStrength
        case specularAngleDegrees
        case pauseWhenIdleEnabled
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let decodedCadence = try container.decode(FeldsparPulseCadence.self, forKey: .pulseCadence)
        let decodedStrength = try container.decode(Double.self, forKey: .sheenStrength)
        let decodedAngle = try container.decode(Double.self, forKey: .specularAngleDegrees)
        let decodedPause = try container.decode(Bool.self, forKey: .pauseWhenIdleEnabled)

        guard FeldsparSheenPulseBounds.isValidSheenStrength(decodedStrength) else {
            throw DecodingError.dataCorruptedError(
                forKey: .sheenStrength,
                in: container,
                debugDescription: "sheenStrength must be finite and within [0.0, 1.0]."
            )
        }
        guard FeldsparSheenPulseBounds.isValidSpecularAngleDegrees(decodedAngle) else {
            throw DecodingError.dataCorruptedError(
                forKey: .specularAngleDegrees,
                in: container,
                debugDescription: "specularAngleDegrees must be finite and within [0.0, 90.0]."
            )
        }

        self.pulseCadence = decodedCadence
        self.sheenStrength = decodedStrength == 0.0 ? 0.0 : decodedStrength
        self.specularAngleDegrees = decodedAngle == 0.0 ? 0.0 : decodedAngle
        self.pauseWhenIdleEnabled = decodedPause
    }

    public func validated() -> FeldsparSheenPulsePreferencesSnapshot {
        FeldsparSheenPulsePreferencesSnapshot(
            pulseCadence: pulseCadence,
            sheenStrength: sheenStrength,
            specularAngleDegrees: specularAngleDegrees,
            pauseWhenIdleEnabled: pauseWhenIdleEnabled
        )
    }

    public func pulseFactor(elapsedSeconds: Double, isIdle: Bool) -> Double {
        if pauseWhenIdleEnabled && isIdle {
            return 0.0
        }
        guard sheenStrength.isFinite, sheenStrength > 0.0 else { return 0.0 }
        guard elapsedSeconds.isFinite else { return 0.0 }
        let safeElapsed = max(elapsedSeconds, 0.0)
        let cycle = pulseCadence.cycleSeconds
        guard cycle.isFinite, cycle > 0.0 else { return 0.0 }
        let phase = (safeElapsed.truncatingRemainder(dividingBy: cycle)) / cycle
        let wave = 0.5 + 0.5 * sin(phase * 2.0 * .pi)
        let raw = sheenStrength * wave
        guard raw.isFinite else { return 0.0 }
        let clamped = min(max(raw, 0.0), 1.0)
        return clamped == 0.0 ? 0.0 : clamped
    }

    public func normalizedAngleRadians(tiltOffsetDegrees: Double) -> Double {
        if tiltOffsetDegrees == .infinity {
            return .pi / 2.0
        }
        if tiltOffsetDegrees == -.infinity {
            return 0.0
        }
        let safeTilt = tiltOffsetDegrees.isFinite ? tiltOffsetDegrees : 0.0
        let combined = min(max(specularAngleDegrees + safeTilt, 0.0), 90.0)
        let radians = combined * .pi / 180.0
        guard radians.isFinite else { return 0.0 }
        return radians == 0.0 ? 0.0 : radians
    }
}

public enum FeldsparSheenPulsePreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed(String)
}

public protocol FeldsparSheenPulsePreferencesStore: Sendable {
    func load() -> Result<FeldsparSheenPulsePreferencesSnapshot, FeldsparSheenPulsePreferencesError>
    func save(_ snapshot: FeldsparSheenPulsePreferencesSnapshot) -> Result<Void, FeldsparSheenPulsePreferencesError>
    func clear() -> Result<Void, FeldsparSheenPulsePreferencesError>
}

public final class InMemoryFeldsparSheenPulsePreferencesStore: FeldsparSheenPulsePreferencesStore, @unchecked Sendable {
    private let lock = NSLock()
    private var stored: FeldsparSheenPulsePreferencesSnapshot
    private var forcedSaveError: FeldsparSheenPulsePreferencesError?
    private var forcedLoadError: FeldsparSheenPulsePreferencesError?

    public init(initial: FeldsparSheenPulsePreferencesSnapshot = .default) {
        self.stored = initial.validated()
    }

    public func setForcedSaveError(_ error: FeldsparSheenPulsePreferencesError?) {
        lock.lock()
        defer { lock.unlock() }
        forcedSaveError = error
    }

    public func setForcedLoadError(_ error: FeldsparSheenPulsePreferencesError?) {
        lock.lock()
        defer { lock.unlock() }
        forcedLoadError = error
    }

    public func load() -> Result<FeldsparSheenPulsePreferencesSnapshot, FeldsparSheenPulsePreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        if let forcedLoadError {
            return .failure(forcedLoadError)
        }
        return .success(stored)
    }

    public func save(_ snapshot: FeldsparSheenPulsePreferencesSnapshot) -> Result<Void, FeldsparSheenPulsePreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        if let forcedSaveError {
            return .failure(forcedSaveError)
        }
        stored = snapshot.validated()
        return .success(())
    }

    public func clear() -> Result<Void, FeldsparSheenPulsePreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        stored = .default
        return .success(())
    }
}

public final class UserDefaultsFeldsparSheenPulsePreferencesStore: FeldsparSheenPulsePreferencesStore, @unchecked Sendable {
    public static let defaultStorageKey = "com.puzzlegame.feldsparSheenPulsePreferences.v1"

    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = UserDefaultsFeldsparSheenPulsePreferencesStore.defaultStorageKey
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() -> Result<FeldsparSheenPulsePreferencesSnapshot, FeldsparSheenPulsePreferencesError> {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return .success(.default)
        }
        do {
            let decoded = try decoder.decode(FeldsparSheenPulsePreferencesSnapshot.self, from: data)
            return .success(decoded.validated())
        } catch {
            return .failure(.corruptedData)
        }
    }

    public func save(_ snapshot: FeldsparSheenPulsePreferencesSnapshot) -> Result<Void, FeldsparSheenPulsePreferencesError> {
        do {
            let data = try encoder.encode(snapshot.validated())
            userDefaults.set(data, forKey: storageKey)
            return .success(())
        } catch {
            return .failure(.saveFailed(error.localizedDescription))
        }
    }

    public func clear() -> Result<Void, FeldsparSheenPulsePreferencesError> {
        userDefaults.removeObject(forKey: storageKey)
        return .success(())
    }
}

@MainActor
public final class FeldsparSheenPulsePreferencesController: ObservableObject {
    @Published public private(set) var snapshot: FeldsparSheenPulsePreferencesSnapshot
    @Published public private(set) var error: FeldsparSheenPulsePreferencesError?

    private let store: any FeldsparSheenPulsePreferencesStore

    public init(store: any FeldsparSheenPulsePreferencesStore = UserDefaultsFeldsparSheenPulsePreferencesStore()) {
        self.store = store
        switch store.load() {
        case .success(let loaded):
            self.snapshot = loaded.validated()
            self.error = nil
        case .failure(let loadError):
            self.snapshot = .default
            self.error = loadError
        }
    }

    public func setPulseCadence(_ cadence: FeldsparPulseCadence) {
        var next = snapshot
        next.pulseCadence = cadence
        apply(next)
    }

    public func setSheenStrength(_ strength: Double) {
        var next = snapshot
        next.sheenStrength = FeldsparSheenPulseBounds.clampSheenStrength(strength)
        apply(next)
    }

    public func setSpecularAngleDegrees(_ degrees: Double) {
        var next = snapshot
        next.specularAngleDegrees = FeldsparSheenPulseBounds.clampSpecularAngleDegrees(degrees)
        apply(next)
    }

    public func setPauseWhenIdleEnabled(_ enabled: Bool) {
        var next = snapshot
        next.pauseWhenIdleEnabled = enabled
        apply(next)
    }

    public func reset() {
        switch store.clear() {
        case .success:
            snapshot = .default
            error = nil
        case .failure(let clearError):
            error = clearError
        }
    }

    public func dismissError() {
        error = nil
    }

    private func apply(_ candidate: FeldsparSheenPulsePreferencesSnapshot) {
        let validated = candidate.validated()
        guard validated != snapshot else {
            return
        }
        switch store.save(validated) {
        case .success:
            snapshot = validated
            error = nil
        case .failure(let saveError):
            error = saveError
        }
    }
}

#if canImport(SwiftUI)
import SwiftUI

public struct FeldsparSheenPulseErrorBannerView: View {
    public let error: FeldsparSheenPulsePreferencesError
    public let onDismiss: () -> Void

    public init(error: FeldsparSheenPulsePreferencesError, onDismiss: @escaping () -> Void) {
        self.error = error
        self.onDismiss = onDismiss
    }

    public var body: some View {
        HStack {
            Text(message)
                .font(.footnote)
                .foregroundStyle(.red)
            Spacer()
            Button("Dismiss", action: onDismiss)
                .font(.footnote.weight(.semibold))
        }
        .padding(10)
        .background(Color.red.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }

    private var message: String {
        switch error {
        case .corruptedData:
            return "Saved feldspar sheen pulse settings were corrupted and reset to defaults."
        case .saveFailed(let reason):
            return "Could not save feldspar sheen pulse settings: \(reason)"
        }
    }
}

public struct FeldsparSheenPulseCardView: View {
    @ObservedObject public var controller: FeldsparSheenPulsePreferencesController

    public init(controller: FeldsparSheenPulsePreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Feldspar Sheen Pulse")
                .font(.headline)

            if let error = controller.error {
                FeldsparSheenPulseErrorBannerView(error: error) {
                    controller.dismissError()
                }
            }

            Picker(
                "Pulse Cadence",
                selection: Binding(
                    get: { controller.snapshot.pulseCadence },
                    set: { controller.setPulseCadence($0) }
                )
            ) {
                ForEach(FeldsparPulseCadence.allCases) { cadence in
                    Text(cadence.displayName).tag(cadence)
                }
            }
            .pickerStyle(.segmented)

            VStack(alignment: .leading, spacing: 4) {
                Text("Sheen Strength: \(Int((controller.snapshot.sheenStrength * 100).rounded()))%")
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.sheenStrength },
                        set: { controller.setSheenStrength($0) }
                    ),
                    in: FeldsparSheenPulseBounds.minSheenStrength...FeldsparSheenPulseBounds.maxSheenStrength
                )
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("Specular Angle: \(String(format: "%.0f°", controller.snapshot.specularAngleDegrees))")
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.specularAngleDegrees },
                        set: { controller.setSpecularAngleDegrees($0) }
                    ),
                    in: FeldsparSheenPulseBounds.minSpecularAngleDegrees...FeldsparSheenPulseBounds.maxSpecularAngleDegrees
                )
            }

            Toggle(
                "Pause When Idle",
                isOn: Binding(
                    get: { controller.snapshot.pauseWhenIdleEnabled },
                    set: { controller.setPauseWhenIdleEnabled($0) }
                )
            )

            Button("Reset Sheen Defaults") {
                controller.reset()
            }
            .buttonStyle(.borderless)
        }
        .padding()
        .background(Color.secondary.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}
#endif
