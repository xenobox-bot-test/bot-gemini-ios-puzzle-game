import Foundation

public enum PebbleTapSoundBounds {
    public static let minVolumePercent: Int = 5
    public static let maxVolumePercent: Int = 100
    public static let defaultVolumePercent: Int = 60

    public static let minPitchVariancePercent: Int = 0
    public static let maxPitchVariancePercent: Int = 25
    public static let defaultPitchVariancePercent: Int = 8

    public static func isValidVolumePercent(_ value: Int) -> Bool {
        value >= minVolumePercent && value <= maxVolumePercent
    }

    public static func clampVolumePercent(_ value: Int) -> Int {
        Swift.min(maxVolumePercent, Swift.max(minVolumePercent, value))
    }

    public static func isValidPitchVariancePercent(_ value: Int) -> Bool {
        value >= minPitchVariancePercent && value <= maxPitchVariancePercent
    }

    public static func clampPitchVariancePercent(_ value: Int) -> Int {
        Swift.min(maxPitchVariancePercent, Swift.max(minPitchVariancePercent, value))
    }
}

public enum PebbleTapMaterial: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case riverStone
    case bamboo
    case ceramic

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .riverStone:
            return "River Stone"
        case .bamboo:
            return "Bamboo Click"
        case .ceramic:
            return "Ceramic Tile"
        }
    }

    public var baseGain: Double {
        switch self {
        case .riverStone:
            return 0.85
        case .bamboo:
            return 0.95
        case .ceramic:
            return 0.78
        }
    }
}

public struct PebbleTapSoundPreferencesSnapshot: Codable, Equatable, Sendable {
    public let isEnabled: Bool
    public let material: PebbleTapMaterial
    public let volumePercent: Int
    public let pitchVariancePercent: Int
    public let muteDuringSilentMode: Bool

    public init(
        isEnabled: Bool = true,
        material: PebbleTapMaterial = .riverStone,
        volumePercent: Int = PebbleTapSoundBounds.defaultVolumePercent,
        pitchVariancePercent: Int = PebbleTapSoundBounds.defaultPitchVariancePercent,
        muteDuringSilentMode: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.material = material
        self.volumePercent = PebbleTapSoundBounds.clampVolumePercent(volumePercent)
        self.pitchVariancePercent = PebbleTapSoundBounds.clampPitchVariancePercent(pitchVariancePercent)
        self.muteDuringSilentMode = muteDuringSilentMode
    }

    public static let `default` = PebbleTapSoundPreferencesSnapshot()

    public func effectiveGain(isSilentModeActive: Bool) -> Double {
        guard isEnabled, !(muteDuringSilentMode && isSilentModeActive) else {
            return 0
        }
        let normalizedVolume = Double(volumePercent) / 100.0
        let gain = normalizedVolume * material.baseGain
        guard gain.isFinite else {
            return 0
        }
        return Swift.min(1.0, Swift.max(0.0, gain))
    }

    public func pitchMultiplier(seedNormalized: Double) -> Double {
        guard isEnabled, seedNormalized.isFinite else {
            return 1.0
        }
        let clampedSeed = Swift.min(1.0, Swift.max(-1.0, seedNormalized))
        let variance = Double(pitchVariancePercent) / 100.0
        let multiplier = 1.0 + clampedSeed * variance
        guard multiplier.isFinite else {
            return 1.0
        }
        return multiplier
    }

    public func validated() -> PebbleTapSoundPreferencesSnapshot {
        PebbleTapSoundPreferencesSnapshot(
            isEnabled: isEnabled,
            material: material,
            volumePercent: volumePercent,
            pitchVariancePercent: pitchVariancePercent,
            muteDuringSilentMode: muteDuringSilentMode
        )
    }

    private enum CodingKeys: String, CodingKey {
        case isEnabled
        case material
        case volumePercent
        case pitchVariancePercent
        case muteDuringSilentMode
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let isEnabled = try container.decode(Bool.self, forKey: .isEnabled)
        let material = try container.decode(PebbleTapMaterial.self, forKey: .material)
        let volumePercent = try container.decode(Int.self, forKey: .volumePercent)
        let pitchVariancePercent = try container.decode(Int.self, forKey: .pitchVariancePercent)
        let muteDuringSilentMode = try container.decode(Bool.self, forKey: .muteDuringSilentMode)

        guard PebbleTapSoundBounds.isValidVolumePercent(volumePercent) else {
            throw DecodingError.dataCorruptedError(forKey: .volumePercent, in: container, debugDescription: "volumePercent out of range")
        }
        guard PebbleTapSoundBounds.isValidPitchVariancePercent(pitchVariancePercent) else {
            throw DecodingError.dataCorruptedError(forKey: .pitchVariancePercent, in: container, debugDescription: "pitchVariancePercent out of range")
        }

        self.isEnabled = isEnabled
        self.material = material
        self.volumePercent = volumePercent
        self.pitchVariancePercent = pitchVariancePercent
        self.muteDuringSilentMode = muteDuringSilentMode
    }
}

public enum PebbleTapSoundPreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed(String)

    public var displayMessage: String {
        switch self {
        case .corruptedData:
            return "Saved pebble tap sound preferences are corrupted. Defaults were restored."
        case .saveFailed(let reason):
            return "Could not save pebble tap sound preferences: \(reason)"
        }
    }
}

public protocol PebbleTapSoundPreferencesStore: AnyObject {
    func load() -> Result<PebbleTapSoundPreferencesSnapshot?, PebbleTapSoundPreferencesError>
    func save(_ snapshot: PebbleTapSoundPreferencesSnapshot) -> Result<Void, PebbleTapSoundPreferencesError>
    func clear() -> Result<Void, PebbleTapSoundPreferencesError>
}

public final class InMemoryPebbleTapSoundPreferencesStore: PebbleTapSoundPreferencesStore {
    private var stored: PebbleTapSoundPreferencesSnapshot?
    public var nextLoadError: PebbleTapSoundPreferencesError?
    public var nextSaveError: PebbleTapSoundPreferencesError?
    public var nextClearError: PebbleTapSoundPreferencesError?
    public private(set) var saveCount: Int = 0
    public private(set) var clearCount: Int = 0

    public init(initial: PebbleTapSoundPreferencesSnapshot? = nil) {
        self.stored = initial
    }

    public func load() -> Result<PebbleTapSoundPreferencesSnapshot?, PebbleTapSoundPreferencesError> {
        if let error = nextLoadError {
            nextLoadError = nil
            return .failure(error)
        }
        return .success(stored)
    }

    public func save(_ snapshot: PebbleTapSoundPreferencesSnapshot) -> Result<Void, PebbleTapSoundPreferencesError> {
        if let error = nextSaveError {
            nextSaveError = nil
            return .failure(error)
        }
        stored = snapshot.validated()
        saveCount += 1
        return .success(())
    }

    public func clear() -> Result<Void, PebbleTapSoundPreferencesError> {
        if let error = nextClearError {
            nextClearError = nil
            return .failure(error)
        }
        stored = nil
        clearCount += 1
        return .success(())
    }
}

public final class UserDefaultsPebbleTapSoundPreferencesStore: PebbleTapSoundPreferencesStore {
    public static let defaultStorageKey = "com.puzzlegame.pebbleTapSoundPreferences.v1"

    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = UserDefaultsPebbleTapSoundPreferencesStore.defaultStorageKey
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() -> Result<PebbleTapSoundPreferencesSnapshot?, PebbleTapSoundPreferencesError> {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return .success(nil)
        }
        do {
            let decoded = try decoder.decode(PebbleTapSoundPreferencesSnapshot.self, from: data)
            return .success(decoded)
        } catch {
            return .failure(.corruptedData)
        }
    }

    public func save(_ snapshot: PebbleTapSoundPreferencesSnapshot) -> Result<Void, PebbleTapSoundPreferencesError> {
        do {
            let data = try encoder.encode(snapshot.validated())
            userDefaults.set(data, forKey: storageKey)
            return .success(())
        } catch {
            return .failure(.saveFailed(error.localizedDescription))
        }
    }

    public func clear() -> Result<Void, PebbleTapSoundPreferencesError> {
        userDefaults.removeObject(forKey: storageKey)
        return .success(())
    }
}

@MainActor
public final class PebbleTapSoundPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: PebbleTapSoundPreferencesSnapshot
    @Published public private(set) var error: PebbleTapSoundPreferencesError?

    private let store: PebbleTapSoundPreferencesStore

    public init(store: PebbleTapSoundPreferencesStore = UserDefaultsPebbleTapSoundPreferencesStore()) {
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
        apply(PebbleTapSoundPreferencesSnapshot(
            isEnabled: value,
            material: snapshot.material,
            volumePercent: snapshot.volumePercent,
            pitchVariancePercent: snapshot.pitchVariancePercent,
            muteDuringSilentMode: snapshot.muteDuringSilentMode
        ))
    }

    @discardableResult
    public func setMaterial(_ value: PebbleTapMaterial) -> Bool {
        apply(PebbleTapSoundPreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            material: value,
            volumePercent: snapshot.volumePercent,
            pitchVariancePercent: snapshot.pitchVariancePercent,
            muteDuringSilentMode: snapshot.muteDuringSilentMode
        ))
    }

    @discardableResult
    public func setVolumePercent(_ value: Int) -> Bool {
        apply(PebbleTapSoundPreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            material: snapshot.material,
            volumePercent: value,
            pitchVariancePercent: snapshot.pitchVariancePercent,
            muteDuringSilentMode: snapshot.muteDuringSilentMode
        ))
    }

    @discardableResult
    public func setPitchVariancePercent(_ value: Int) -> Bool {
        apply(PebbleTapSoundPreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            material: snapshot.material,
            volumePercent: snapshot.volumePercent,
            pitchVariancePercent: value,
            muteDuringSilentMode: snapshot.muteDuringSilentMode
        ))
    }

    @discardableResult
    public func setMuteDuringSilentMode(_ value: Bool) -> Bool {
        apply(PebbleTapSoundPreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            material: snapshot.material,
            volumePercent: snapshot.volumePercent,
            pitchVariancePercent: snapshot.pitchVariancePercent,
            muteDuringSilentMode: value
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

    private func apply(_ candidate: PebbleTapSoundPreferencesSnapshot) -> Bool {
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

public struct PebbleTapSoundPreferencesErrorBannerView: View {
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

public struct PebbleTapSoundPreferencesCardView: View {
    @ObservedObject private var controller: PebbleTapSoundPreferencesController

    public init(controller: PebbleTapSoundPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Pebble Tap Sound")
                .font(.headline)

            if let error = controller.error {
                PebbleTapSoundPreferencesErrorBannerView(
                    message: error.displayMessage,
                    onDismiss: { controller.dismissError() }
                )
            }

            Toggle(
                "Enable Tap Sound",
                isOn: Binding(
                    get: { controller.snapshot.isEnabled },
                    set: { controller.setEnabled($0) }
                )
            )

            Picker(
                "Tap Material",
                selection: Binding(
                    get: { controller.snapshot.material },
                    set: { controller.setMaterial($0) }
                )
            ) {
                ForEach(PebbleTapMaterial.allCases) { material in
                    Text(material.displayName).tag(material)
                }
            }
            .disabled(!controller.snapshot.isEnabled)

            Stepper(
                value: Binding(
                    get: { controller.snapshot.volumePercent },
                    set: { controller.setVolumePercent($0) }
                ),
                in: PebbleTapSoundBounds.minVolumePercent...PebbleTapSoundBounds.maxVolumePercent,
                step: 5
            ) {
                Text("Volume: \(controller.snapshot.volumePercent)%")
            }
            .disabled(!controller.snapshot.isEnabled)

            Stepper(
                value: Binding(
                    get: { controller.snapshot.pitchVariancePercent },
                    set: { controller.setPitchVariancePercent($0) }
                ),
                in: PebbleTapSoundBounds.minPitchVariancePercent...PebbleTapSoundBounds.maxPitchVariancePercent
            ) {
                Text("Pitch Variance: \(controller.snapshot.pitchVariancePercent)%")
            }
            .disabled(!controller.snapshot.isEnabled)

            Toggle(
                "Mute in Silent Mode",
                isOn: Binding(
                    get: { controller.snapshot.muteDuringSilentMode },
                    set: { controller.setMuteDuringSilentMode($0) }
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
