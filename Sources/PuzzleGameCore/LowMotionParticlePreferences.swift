import Foundation

public enum LowMotionParticleBounds {
    public static let minMaxParticles: Int = 0
    public static let maxMaxParticles: Int = 120
    public static let minBurstDurationScale: Double = 0.0
    public static let maxBurstDurationScale: Double = 1.5

    public static func isValidMaxParticles(_ value: Int) -> Bool {
        value >= minMaxParticles && value <= maxMaxParticles
    }

    public static func isValidBurstDurationScale(_ value: Double) -> Bool {
        value.isFinite && value >= minBurstDurationScale && value <= maxBurstDurationScale
    }
}

public enum ParticleDensityPreset: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case off
    case subtle
    case standard
    case vivid

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .off:
            return "Off"
        case .subtle:
            return "Subtle"
        case .standard:
            return "Standard"
        case .vivid:
            return "Vivid"
        }
    }

    public var defaultParticleCount: Int {
        switch self {
        case .off:
            return 0
        case .subtle:
            return 20
        case .standard:
            return 60
        case .vivid:
            return 100
        }
    }
}

public struct LowMotionParticlePreferencesSnapshot: Codable, Equatable, Sendable {
    public let densityPreset: ParticleDensityPreset
    public let maxActiveParticles: Int
    public let burstDurationScale: Double
    public let suppressFlashes: Bool
    public let followSystemReduceMotion: Bool

    public init(
        densityPreset: ParticleDensityPreset = .standard,
        maxActiveParticles: Int = 60,
        burstDurationScale: Double = 1.0,
        suppressFlashes: Bool = true,
        followSystemReduceMotion: Bool = true
    ) {
        self.densityPreset = densityPreset
        self.maxActiveParticles = min(
            LowMotionParticleBounds.maxMaxParticles,
            max(LowMotionParticleBounds.minMaxParticles, maxActiveParticles)
        )
        if burstDurationScale.isFinite {
            self.burstDurationScale = min(
                LowMotionParticleBounds.maxBurstDurationScale,
                max(LowMotionParticleBounds.minBurstDurationScale, burstDurationScale)
            )
        } else {
            self.burstDurationScale = 1.0
        }
        self.suppressFlashes = suppressFlashes
        self.followSystemReduceMotion = followSystemReduceMotion
    }

    private enum CodingKeys: String, CodingKey {
        case densityPreset
        case maxActiveParticles
        case burstDurationScale
        case suppressFlashes
        case followSystemReduceMotion
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let decodedCount = try container.decode(Int.self, forKey: .maxActiveParticles)
        guard LowMotionParticleBounds.isValidMaxParticles(decodedCount) else {
            throw DecodingError.dataCorruptedError(
                forKey: .maxActiveParticles,
                in: container,
                debugDescription: "maxActiveParticles must be between 0 and 120"
            )
        }
        let decodedScale = try container.decode(Double.self, forKey: .burstDurationScale)
        guard LowMotionParticleBounds.isValidBurstDurationScale(decodedScale) else {
            throw DecodingError.dataCorruptedError(
                forKey: .burstDurationScale,
                in: container,
                debugDescription: "burstDurationScale must be between 0.0 and 1.5"
            )
        }
        self.densityPreset = try container.decode(ParticleDensityPreset.self, forKey: .densityPreset)
        self.maxActiveParticles = decodedCount
        self.burstDurationScale = decodedScale
        self.suppressFlashes = try container.decode(Bool.self, forKey: .suppressFlashes)
        self.followSystemReduceMotion = try container.decode(Bool.self, forKey: .followSystemReduceMotion)
    }

    public static let `default` = LowMotionParticlePreferencesSnapshot()

    public func effectiveParticleCount(requestedCount: Int, systemReduceMotion: Bool = false) -> Int {
        guard requestedCount > 0, densityPreset != .off else {
            return 0
        }
        if followSystemReduceMotion && systemReduceMotion {
            return 0
        }
        let cappedByUser = min(requestedCount, maxActiveParticles)
        return min(cappedByUser, densityPreset.defaultParticleCount)
    }

    public func effectiveBurstDuration(baseSeconds: Double, systemReduceMotion: Bool = false) -> Double {
        guard baseSeconds.isFinite, baseSeconds > 0, densityPreset != .off else {
            return 0.0
        }
        if followSystemReduceMotion && systemReduceMotion {
            return 0.0
        }
        return baseSeconds * burstDurationScale
    }
}

public enum LowMotionParticlePreferencesError: Error, Equatable, Sendable {
    case loadFailed(String)
    case saveFailed(String)
    case corruptedData(String)

    public var message: String {
        switch self {
        case .loadFailed(let detail):
            return "Failed to load particle preferences: \(detail)"
        case .saveFailed(let detail):
            return "Failed to save particle preferences: \(detail)"
        case .corruptedData(let detail):
            return "Particle preferences were corrupted: \(detail)"
        }
    }
}

public protocol LowMotionParticlePreferencesStore: AnyObject {
    func load() throws -> LowMotionParticlePreferencesSnapshot?
    func save(_ snapshot: LowMotionParticlePreferencesSnapshot) throws
    func clear() throws
}

public final class InMemoryLowMotionParticlePreferencesStore: LowMotionParticlePreferencesStore {
    public private(set) var storedSnapshot: LowMotionParticlePreferencesSnapshot?
    public private(set) var saveCallCount: Int = 0
    public private(set) var clearCallCount: Int = 0
    public var forcedLoadError: LowMotionParticlePreferencesError?
    public var forcedSaveError: LowMotionParticlePreferencesError?

    public init(initialSnapshot: LowMotionParticlePreferencesSnapshot? = nil) {
        self.storedSnapshot = initialSnapshot
    }

    public func load() throws -> LowMotionParticlePreferencesSnapshot? {
        if let forcedLoadError {
            throw forcedLoadError
        }
        return storedSnapshot
    }

    public func save(_ snapshot: LowMotionParticlePreferencesSnapshot) throws {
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

public final class UserDefaultsLowMotionParticlePreferencesStore: LowMotionParticlePreferencesStore {
    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = "com.puzzlegame.lowMotionParticlePreferences.v1"
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() throws -> LowMotionParticlePreferencesSnapshot? {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return nil
        }
        do {
            return try decoder.decode(LowMotionParticlePreferencesSnapshot.self, from: data)
        } catch {
            throw LowMotionParticlePreferencesError.corruptedData(error.localizedDescription)
        }
    }

    public func save(_ snapshot: LowMotionParticlePreferencesSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: storageKey)
        } catch {
            throw LowMotionParticlePreferencesError.saveFailed(error.localizedDescription)
        }
    }

    public func clear() throws {
        userDefaults.removeObject(forKey: storageKey)
    }
}

@MainActor
public final class LowMotionParticlePreferencesController: ObservableObject {
    @Published public private(set) var snapshot: LowMotionParticlePreferencesSnapshot
    @Published public private(set) var error: LowMotionParticlePreferencesError?

    private let store: LowMotionParticlePreferencesStore

    public init(store: LowMotionParticlePreferencesStore) {
        self.store = store
        do {
            if let loaded = try store.load() {
                self.snapshot = loaded
                self.error = nil
            } else {
                self.snapshot = .default
                self.error = nil
            }
        } catch let prefError as LowMotionParticlePreferencesError {
            self.snapshot = .default
            self.error = prefError
        } catch {
            self.snapshot = .default
            self.error = .loadFailed(error.localizedDescription)
        }
    }

    @discardableResult
    public func setDensityPreset(_ preset: ParticleDensityPreset) -> Bool {
        apply(
            LowMotionParticlePreferencesSnapshot(
                densityPreset: preset,
                maxActiveParticles: preset.defaultParticleCount,
                burstDurationScale: snapshot.burstDurationScale,
                suppressFlashes: snapshot.suppressFlashes,
                followSystemReduceMotion: snapshot.followSystemReduceMotion
            )
        )
    }

    @discardableResult
    public func setMaxActiveParticles(_ count: Int) -> Bool {
        apply(
            LowMotionParticlePreferencesSnapshot(
                densityPreset: snapshot.densityPreset,
                maxActiveParticles: count,
                burstDurationScale: snapshot.burstDurationScale,
                suppressFlashes: snapshot.suppressFlashes,
                followSystemReduceMotion: snapshot.followSystemReduceMotion
            )
        )
    }

    @discardableResult
    public func setBurstDurationScale(_ scale: Double) -> Bool {
        apply(
            LowMotionParticlePreferencesSnapshot(
                densityPreset: snapshot.densityPreset,
                maxActiveParticles: snapshot.maxActiveParticles,
                burstDurationScale: scale,
                suppressFlashes: snapshot.suppressFlashes,
                followSystemReduceMotion: snapshot.followSystemReduceMotion
            )
        )
    }

    @discardableResult
    public func setSuppressFlashes(_ suppress: Bool) -> Bool {
        apply(
            LowMotionParticlePreferencesSnapshot(
                densityPreset: snapshot.densityPreset,
                maxActiveParticles: snapshot.maxActiveParticles,
                burstDurationScale: snapshot.burstDurationScale,
                suppressFlashes: suppress,
                followSystemReduceMotion: snapshot.followSystemReduceMotion
            )
        )
    }

    @discardableResult
    public func setFollowSystemReduceMotion(_ follow: Bool) -> Bool {
        apply(
            LowMotionParticlePreferencesSnapshot(
                densityPreset: snapshot.densityPreset,
                maxActiveParticles: snapshot.maxActiveParticles,
                burstDurationScale: snapshot.burstDurationScale,
                suppressFlashes: snapshot.suppressFlashes,
                followSystemReduceMotion: follow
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
        } catch let prefError as LowMotionParticlePreferencesError {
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

    private func apply(_ candidate: LowMotionParticlePreferencesSnapshot) -> Bool {
        if candidate == snapshot {
            return true
        }
        do {
            try store.save(candidate)
            snapshot = candidate
            error = nil
            return true
        } catch let prefError as LowMotionParticlePreferencesError {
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

public struct LowMotionParticlePreferencesErrorBannerView: View {
    public let error: LowMotionParticlePreferencesError
    public let onReset: () -> Void

    public init(error: LowMotionParticlePreferencesError, onReset: @escaping () -> Void) {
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

public struct LowMotionParticlePreferencesCardView: View {
    @ObservedObject private var controller: LowMotionParticlePreferencesController

    public init(controller: LowMotionParticlePreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let error = controller.error {
                LowMotionParticlePreferencesErrorBannerView(error: error) {
                    _ = controller.reset()
                }
            }
            Picker(
                "Particle Density",
                selection: Binding(
                    get: { controller.snapshot.densityPreset },
                    set: { _ = controller.setDensityPreset($0) }
                )
            ) {
                ForEach(ParticleDensityPreset.allCases) { preset in
                    Text(preset.displayName).tag(preset)
                }
            }
            Stepper(
                "Max Active Particles: \(controller.snapshot.maxActiveParticles)",
                value: Binding(
                    get: { controller.snapshot.maxActiveParticles },
                    set: { _ = controller.setMaxActiveParticles($0) }
                ),
                in: LowMotionParticleBounds.minMaxParticles...LowMotionParticleBounds.maxMaxParticles,
                step: 10
            )
            .disabled(controller.snapshot.densityPreset == .off)
            VStack(alignment: .leading, spacing: 4) {
                Text("Burst Duration Scale: \(Int((controller.snapshot.burstDurationScale * 100).rounded()))%")
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.burstDurationScale },
                        set: { _ = controller.setBurstDurationScale($0) }
                    ),
                    in: LowMotionParticleBounds.minBurstDurationScale...LowMotionParticleBounds.maxBurstDurationScale,
                    step: 0.1
                )
            }
            .disabled(controller.snapshot.densityPreset == .off)
            Toggle(
                "Suppress Bright Flashes",
                isOn: Binding(
                    get: { controller.snapshot.suppressFlashes },
                    set: { _ = controller.setSuppressFlashes($0) }
                )
            )
            Toggle(
                "Follow System Reduce Motion",
                isOn: Binding(
                    get: { controller.snapshot.followSystemReduceMotion },
                    set: { _ = controller.setFollowSystemReduceMotion($0) }
                )
            )
        }
    }
}
#endif
