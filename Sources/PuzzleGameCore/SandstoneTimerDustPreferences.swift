import Foundation

public enum SandstoneGrainTint: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case dune
    case canyon
    case dusk

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .dune:
            return "Dune"
        case .canyon:
            return "Canyon"
        case .dusk:
            return "Dusk"
        }
    }

    public var baseScatter: Double {
        switch self {
        case .dune:
            return 0.65
        case .canyon:
            return 0.80
        case .dusk:
            return 0.50
        }
    }
}

public enum SandstoneTimerDustBounds {
    public static let minFlowDensity: Double = 0.0
    public static let maxFlowDensity: Double = 1.0
    public static let defaultFlowDensity: Double = 0.55

    public static let minTrailFadeSeconds: Double = 0.1
    public static let maxTrailFadeSeconds: Double = 2.0
    public static let defaultTrailFadeSeconds: Double = 0.75

    public static let defaultGrainTint: SandstoneGrainTint = .dune
    public static let defaultFlipBurstEnabled: Bool = true

    public static func isValidFlowDensity(_ value: Double) -> Bool {
        value.isFinite && value >= minFlowDensity && value <= maxFlowDensity
    }

    public static func clampFlowDensity(_ value: Double) -> Double {
        guard value.isFinite else { return defaultFlowDensity }
        let clamped = min(max(value, minFlowDensity), maxFlowDensity)
        return clamped == 0.0 ? 0.0 : clamped
    }

    public static func isValidTrailFadeSeconds(_ value: Double) -> Bool {
        value.isFinite && value >= minTrailFadeSeconds && value <= maxTrailFadeSeconds
    }

    public static func clampTrailFadeSeconds(_ value: Double) -> Double {
        guard value.isFinite else { return defaultTrailFadeSeconds }
        let clamped = min(max(value, minTrailFadeSeconds), maxTrailFadeSeconds)
        return clamped == 0.0 ? 0.0 : clamped
    }
}

public struct SandstoneTimerDustPreferencesSnapshot: Codable, Equatable, Sendable {
    public var grainTint: SandstoneGrainTint
    public var flowDensity: Double
    public var trailFadeSeconds: Double
    public var flipBurstEnabled: Bool

    public static let `default` = SandstoneTimerDustPreferencesSnapshot(
        grainTint: SandstoneTimerDustBounds.defaultGrainTint,
        flowDensity: SandstoneTimerDustBounds.defaultFlowDensity,
        trailFadeSeconds: SandstoneTimerDustBounds.defaultTrailFadeSeconds,
        flipBurstEnabled: SandstoneTimerDustBounds.defaultFlipBurstEnabled
    )

    public init(
        grainTint: SandstoneGrainTint = SandstoneTimerDustBounds.defaultGrainTint,
        flowDensity: Double = SandstoneTimerDustBounds.defaultFlowDensity,
        trailFadeSeconds: Double = SandstoneTimerDustBounds.defaultTrailFadeSeconds,
        flipBurstEnabled: Bool = SandstoneTimerDustBounds.defaultFlipBurstEnabled
    ) {
        self.grainTint = grainTint
        self.flowDensity = SandstoneTimerDustBounds.clampFlowDensity(flowDensity)
        self.trailFadeSeconds = SandstoneTimerDustBounds.clampTrailFadeSeconds(trailFadeSeconds)
        self.flipBurstEnabled = flipBurstEnabled
    }

    private enum CodingKeys: String, CodingKey {
        case grainTint
        case flowDensity
        case trailFadeSeconds
        case flipBurstEnabled
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let decodedTint = try container.decode(SandstoneGrainTint.self, forKey: .grainTint)
        let decodedDensity = try container.decode(Double.self, forKey: .flowDensity)
        let decodedFade = try container.decode(Double.self, forKey: .trailFadeSeconds)
        let decodedBurst = try container.decode(Bool.self, forKey: .flipBurstEnabled)

        guard SandstoneTimerDustBounds.isValidFlowDensity(decodedDensity) else {
            throw DecodingError.dataCorruptedError(
                forKey: .flowDensity,
                in: container,
                debugDescription: "flowDensity must be finite and within [0.0, 1.0]."
            )
        }
        guard SandstoneTimerDustBounds.isValidTrailFadeSeconds(decodedFade) else {
            throw DecodingError.dataCorruptedError(
                forKey: .trailFadeSeconds,
                in: container,
                debugDescription: "trailFadeSeconds must be finite and within [0.1, 2.0]."
            )
        }

        self.grainTint = decodedTint
        self.flowDensity = decodedDensity == 0.0 ? 0.0 : decodedDensity
        self.trailFadeSeconds = decodedFade == 0.0 ? 0.0 : decodedFade
        self.flipBurstEnabled = decodedBurst
    }

    public func validated() -> SandstoneTimerDustPreferencesSnapshot {
        SandstoneTimerDustPreferencesSnapshot(
            grainTint: grainTint,
            flowDensity: flowDensity,
            trailFadeSeconds: trailFadeSeconds,
            flipBurstEnabled: flipBurstEnabled
        )
    }

    public func particleCount(remainingRatio: Double, maxParticles: Int) -> Int {
        guard maxParticles > 0, remainingRatio.isFinite, flowDensity > 0.0 else { return 0 }
        let clampedRatio = min(max(remainingRatio, 0.0), 1.0)
        let burstBoost = (flipBurstEnabled && clampedRatio > 0.9) ? 1.15 : 1.0
        let raw = Double(maxParticles) * flowDensity * clampedRatio * grainTint.baseScatter * burstBoost
        guard raw.isFinite, raw >= 0.0 else { return 0 }
        return min(max(Int(raw.rounded()), 0), maxParticles)
    }

    public func trailOpacity(ageSeconds: Double) -> Double {
        guard ageSeconds.isFinite, ageSeconds >= 0.0, trailFadeSeconds.isFinite, trailFadeSeconds > 0.0 else {
            return 0.0
        }
        guard ageSeconds < trailFadeSeconds else { return 0.0 }
        let remaining = 1.0 - (ageSeconds / trailFadeSeconds)
        guard remaining.isFinite else { return 0.0 }
        let clamped = min(max(remaining * flowDensity, 0.0), 1.0)
        return clamped == 0.0 ? 0.0 : clamped
    }
}

public enum SandstoneTimerDustPreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed(String)
}

public protocol SandstoneTimerDustPreferencesStore: Sendable {
    func load() -> Result<SandstoneTimerDustPreferencesSnapshot, SandstoneTimerDustPreferencesError>
    func save(_ snapshot: SandstoneTimerDustPreferencesSnapshot) -> Result<Void, SandstoneTimerDustPreferencesError>
    func clear() -> Result<Void, SandstoneTimerDustPreferencesError>
}

public final class InMemorySandstoneTimerDustPreferencesStore: SandstoneTimerDustPreferencesStore, @unchecked Sendable {
    private let lock = NSLock()
    private var stored: SandstoneTimerDustPreferencesSnapshot
    private var forcedSaveError: SandstoneTimerDustPreferencesError?
    private var forcedLoadError: SandstoneTimerDustPreferencesError?

    public init(initial: SandstoneTimerDustPreferencesSnapshot = .default) {
        self.stored = initial.validated()
    }

    public func setForcedSaveError(_ error: SandstoneTimerDustPreferencesError?) {
        lock.lock()
        defer { lock.unlock() }
        forcedSaveError = error
    }

    public func setForcedLoadError(_ error: SandstoneTimerDustPreferencesError?) {
        lock.lock()
        defer { lock.unlock() }
        forcedLoadError = error
    }

    public func load() -> Result<SandstoneTimerDustPreferencesSnapshot, SandstoneTimerDustPreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        if let forcedLoadError {
            return .failure(forcedLoadError)
        }
        return .success(stored)
    }

    public func save(_ snapshot: SandstoneTimerDustPreferencesSnapshot) -> Result<Void, SandstoneTimerDustPreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        if let forcedSaveError {
            return .failure(forcedSaveError)
        }
        stored = snapshot.validated()
        return .success(())
    }

    public func clear() -> Result<Void, SandstoneTimerDustPreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        stored = .default
        return .success(())
    }
}

public final class UserDefaultsSandstoneTimerDustPreferencesStore: SandstoneTimerDustPreferencesStore, @unchecked Sendable {
    public static let defaultStorageKey = "com.puzzlegame.sandstoneTimerDustPreferences.v1"

    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = UserDefaultsSandstoneTimerDustPreferencesStore.defaultStorageKey
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() -> Result<SandstoneTimerDustPreferencesSnapshot, SandstoneTimerDustPreferencesError> {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return .success(.default)
        }
        do {
            let decoded = try decoder.decode(SandstoneTimerDustPreferencesSnapshot.self, from: data)
            return .success(decoded.validated())
        } catch {
            return .failure(.corruptedData)
        }
    }

    public func save(_ snapshot: SandstoneTimerDustPreferencesSnapshot) -> Result<Void, SandstoneTimerDustPreferencesError> {
        do {
            let data = try encoder.encode(snapshot.validated())
            userDefaults.set(data, forKey: storageKey)
            return .success(())
        } catch {
            return .failure(.saveFailed(error.localizedDescription))
        }
    }

    public func clear() -> Result<Void, SandstoneTimerDustPreferencesError> {
        userDefaults.removeObject(forKey: storageKey)
        return .success(())
    }
}

@MainActor
public final class SandstoneTimerDustPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: SandstoneTimerDustPreferencesSnapshot
    @Published public private(set) var error: SandstoneTimerDustPreferencesError?

    private let store: any SandstoneTimerDustPreferencesStore

    public init(store: any SandstoneTimerDustPreferencesStore = UserDefaultsSandstoneTimerDustPreferencesStore()) {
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

    public func setGrainTint(_ tint: SandstoneGrainTint) {
        var next = snapshot
        next.grainTint = tint
        apply(next)
    }

    public func setFlowDensity(_ density: Double) {
        var next = snapshot
        next.flowDensity = SandstoneTimerDustBounds.clampFlowDensity(density)
        apply(next)
    }

    public func setTrailFadeSeconds(_ seconds: Double) {
        var next = snapshot
        next.trailFadeSeconds = SandstoneTimerDustBounds.clampTrailFadeSeconds(seconds)
        apply(next)
    }

    public func setFlipBurstEnabled(_ enabled: Bool) {
        var next = snapshot
        next.flipBurstEnabled = enabled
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

    private func apply(_ candidate: SandstoneTimerDustPreferencesSnapshot) {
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

public struct SandstoneTimerDustErrorBannerView: View {
    public let error: SandstoneTimerDustPreferencesError
    public let onDismiss: () -> Void

    public init(error: SandstoneTimerDustPreferencesError, onDismiss: @escaping () -> Void) {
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
            return "Saved sandstone dust settings were corrupted and reset to defaults."
        case .saveFailed(let reason):
            return "Could not save sandstone dust settings: \(reason)"
        }
    }
}

public struct SandstoneTimerDustCardView: View {
    @ObservedObject public var controller: SandstoneTimerDustPreferencesController

    public init(controller: SandstoneTimerDustPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Sandstone Timer Dust")
                .font(.headline)

            if let error = controller.error {
                SandstoneTimerDustErrorBannerView(error: error) {
                    controller.dismissError()
                }
            }

            Picker(
                "Grain Tint",
                selection: Binding(
                    get: { controller.snapshot.grainTint },
                    set: { controller.setGrainTint($0) }
                )
            ) {
                ForEach(SandstoneGrainTint.allCases) { tint in
                    Text(tint.displayName).tag(tint)
                }
            }
            .pickerStyle(.segmented)

            VStack(alignment: .leading, spacing: 4) {
                Text("Flow Density: \(Int((controller.snapshot.flowDensity * 100).rounded()))%")
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.flowDensity },
                        set: { controller.setFlowDensity($0) }
                    ),
                    in: SandstoneTimerDustBounds.minFlowDensity...SandstoneTimerDustBounds.maxFlowDensity
                )
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("Trail Fade: \(String(format: "%.2fs", controller.snapshot.trailFadeSeconds))")
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.trailFadeSeconds },
                        set: { controller.setTrailFadeSeconds($0) }
                    ),
                    in: SandstoneTimerDustBounds.minTrailFadeSeconds...SandstoneTimerDustBounds.maxTrailFadeSeconds
                )
            }

            Toggle(
                "Flip Burst",
                isOn: Binding(
                    get: { controller.snapshot.flipBurstEnabled },
                    set: { controller.setFlipBurstEnabled($0) }
                )
            )

            Button("Reset Dust Defaults") {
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
