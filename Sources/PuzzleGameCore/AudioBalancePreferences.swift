import Foundation

public enum AudioBalanceBounds {
    public static let minPan: Double = -1.0
    public static let maxPan: Double = 1.0
    public static let minDuckingMultiplier: Double = 0.1
    public static let maxDuckingMultiplier: Double = 1.0

    public static func isValidPan(_ value: Double) -> Bool {
        value.isFinite && value >= minPan && value <= maxPan
    }

    public static func isValidDuckingMultiplier(_ value: Double) -> Bool {
        value.isFinite && value >= minDuckingMultiplier && value <= maxDuckingMultiplier
    }
}

public struct AudioChannelGains: Equatable, Sendable {
    public let left: Double
    public let right: Double

    public init(left: Double, right: Double) {
        self.left = left
        self.right = right
    }
}

public struct AudioBalancePreferencesSnapshot: Codable, Equatable, Sendable {
    public let monoDownmixEnabled: Bool
    public let panBalance: Double
    public let spatialAudioEnabled: Bool
    public let duckDuringVoiceOver: Bool
    public let voiceOverDuckingMultiplier: Double

    public init(
        monoDownmixEnabled: Bool = false,
        panBalance: Double = 0.0,
        spatialAudioEnabled: Bool = true,
        duckDuringVoiceOver: Bool = true,
        voiceOverDuckingMultiplier: Double = 0.4
    ) {
        self.monoDownmixEnabled = monoDownmixEnabled
        self.panBalance = Self.clamp(
            panBalance,
            min: AudioBalanceBounds.minPan,
            max: AudioBalanceBounds.maxPan,
            fallback: 0.0
        )
        self.spatialAudioEnabled = spatialAudioEnabled
        self.duckDuringVoiceOver = duckDuringVoiceOver
        self.voiceOverDuckingMultiplier = Self.clamp(
            voiceOverDuckingMultiplier,
            min: AudioBalanceBounds.minDuckingMultiplier,
            max: AudioBalanceBounds.maxDuckingMultiplier,
            fallback: 0.4
        )
    }

    private static func clamp(_ value: Double, min lower: Double, max upper: Double, fallback: Double) -> Double {
        guard value.isFinite else {
            return fallback
        }
        return Swift.min(upper, Swift.max(lower, value))
    }

    private enum CodingKeys: String, CodingKey {
        case monoDownmixEnabled
        case panBalance
        case spatialAudioEnabled
        case duckDuringVoiceOver
        case voiceOverDuckingMultiplier
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let decodedPan = try container.decode(Double.self, forKey: .panBalance)
        guard AudioBalanceBounds.isValidPan(decodedPan) else {
            throw DecodingError.dataCorruptedError(
                forKey: .panBalance,
                in: container,
                debugDescription: "panBalance must be between -1.0 and 1.0"
            )
        }
        let decodedDucking = try container.decode(Double.self, forKey: .voiceOverDuckingMultiplier)
        guard AudioBalanceBounds.isValidDuckingMultiplier(decodedDucking) else {
            throw DecodingError.dataCorruptedError(
                forKey: .voiceOverDuckingMultiplier,
                in: container,
                debugDescription: "voiceOverDuckingMultiplier must be between 0.1 and 1.0"
            )
        }
        self.monoDownmixEnabled = try container.decode(Bool.self, forKey: .monoDownmixEnabled)
        self.panBalance = decodedPan
        self.spatialAudioEnabled = try container.decode(Bool.self, forKey: .spatialAudioEnabled)
        self.duckDuringVoiceOver = try container.decode(Bool.self, forKey: .duckDuringVoiceOver)
        self.voiceOverDuckingMultiplier = decodedDucking
    }

    public static let `default` = AudioBalancePreferencesSnapshot()

    public func effectiveSpatialAudioEnabled() -> Bool {
        spatialAudioEnabled && !monoDownmixEnabled
    }

    public func channelGains(isVoiceOverSpeaking: Bool = false) -> AudioChannelGains {
        let ducking = (duckDuringVoiceOver && isVoiceOverSpeaking) ? voiceOverDuckingMultiplier : 1.0
        let leftGain = panBalance <= 0 ? 1.0 : (1.0 - panBalance)
        let rightGain = panBalance >= 0 ? 1.0 : (1.0 + panBalance)
        return AudioChannelGains(left: leftGain * ducking, right: rightGain * ducking)
    }
}

public enum AudioBalancePreferencesError: Error, Equatable, Sendable {
    case loadFailed(String)
    case saveFailed(String)
    case corruptedData(String)

    public var message: String {
        switch self {
        case .loadFailed(let detail):
            return "Failed to load audio balance preferences: \(detail)"
        case .saveFailed(let detail):
            return "Failed to save audio balance preferences: \(detail)"
        case .corruptedData(let detail):
            return "Audio balance preferences were corrupted: \(detail)"
        }
    }
}

public protocol AudioBalancePreferencesStore: AnyObject {
    func load() throws -> AudioBalancePreferencesSnapshot?
    func save(_ snapshot: AudioBalancePreferencesSnapshot) throws
    func clear() throws
}

public final class InMemoryAudioBalancePreferencesStore: AudioBalancePreferencesStore {
    public private(set) var storedSnapshot: AudioBalancePreferencesSnapshot?
    public private(set) var saveCallCount: Int = 0
    public private(set) var clearCallCount: Int = 0
    public var forcedLoadError: AudioBalancePreferencesError?
    public var forcedSaveError: AudioBalancePreferencesError?

    public init(initialSnapshot: AudioBalancePreferencesSnapshot? = nil) {
        self.storedSnapshot = initialSnapshot
    }

    public func load() throws -> AudioBalancePreferencesSnapshot? {
        if let forcedLoadError {
            throw forcedLoadError
        }
        return storedSnapshot
    }

    public func save(_ snapshot: AudioBalancePreferencesSnapshot) throws {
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

public final class UserDefaultsAudioBalancePreferencesStore: AudioBalancePreferencesStore {
    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = "com.puzzlegame.audioBalancePreferences.v1"
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() throws -> AudioBalancePreferencesSnapshot? {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return nil
        }
        do {
            return try decoder.decode(AudioBalancePreferencesSnapshot.self, from: data)
        } catch {
            throw AudioBalancePreferencesError.corruptedData(error.localizedDescription)
        }
    }

    public func save(_ snapshot: AudioBalancePreferencesSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: storageKey)
        } catch {
            throw AudioBalancePreferencesError.saveFailed(error.localizedDescription)
        }
    }

    public func clear() throws {
        userDefaults.removeObject(forKey: storageKey)
    }
}

@MainActor
public final class AudioBalancePreferencesController: ObservableObject {
    @Published public private(set) var snapshot: AudioBalancePreferencesSnapshot
    @Published public private(set) var error: AudioBalancePreferencesError?

    private let store: AudioBalancePreferencesStore

    public init(store: AudioBalancePreferencesStore) {
        self.store = store
        do {
            if let loaded = try store.load() {
                self.snapshot = loaded
                self.error = nil
            } else {
                self.snapshot = .default
                self.error = nil
            }
        } catch let prefError as AudioBalancePreferencesError {
            self.snapshot = .default
            self.error = prefError
        } catch {
            self.snapshot = .default
            self.error = .loadFailed(error.localizedDescription)
        }
    }

    @discardableResult
    public func setMonoDownmixEnabled(_ enabled: Bool) -> Bool {
        apply(
            AudioBalancePreferencesSnapshot(
                monoDownmixEnabled: enabled,
                panBalance: snapshot.panBalance,
                spatialAudioEnabled: snapshot.spatialAudioEnabled,
                duckDuringVoiceOver: snapshot.duckDuringVoiceOver,
                voiceOverDuckingMultiplier: snapshot.voiceOverDuckingMultiplier
            )
        )
    }

    @discardableResult
    public func setPanBalance(_ balance: Double) -> Bool {
        apply(
            AudioBalancePreferencesSnapshot(
                monoDownmixEnabled: snapshot.monoDownmixEnabled,
                panBalance: balance,
                spatialAudioEnabled: snapshot.spatialAudioEnabled,
                duckDuringVoiceOver: snapshot.duckDuringVoiceOver,
                voiceOverDuckingMultiplier: snapshot.voiceOverDuckingMultiplier
            )
        )
    }

    @discardableResult
    public func setSpatialAudioEnabled(_ enabled: Bool) -> Bool {
        apply(
            AudioBalancePreferencesSnapshot(
                monoDownmixEnabled: snapshot.monoDownmixEnabled,
                panBalance: snapshot.panBalance,
                spatialAudioEnabled: enabled,
                duckDuringVoiceOver: snapshot.duckDuringVoiceOver,
                voiceOverDuckingMultiplier: snapshot.voiceOverDuckingMultiplier
            )
        )
    }

    @discardableResult
    public func setDuckDuringVoiceOver(_ enabled: Bool) -> Bool {
        apply(
            AudioBalancePreferencesSnapshot(
                monoDownmixEnabled: snapshot.monoDownmixEnabled,
                panBalance: snapshot.panBalance,
                spatialAudioEnabled: snapshot.spatialAudioEnabled,
                duckDuringVoiceOver: enabled,
                voiceOverDuckingMultiplier: snapshot.voiceOverDuckingMultiplier
            )
        )
    }

    @discardableResult
    public func setVoiceOverDuckingMultiplier(_ multiplier: Double) -> Bool {
        apply(
            AudioBalancePreferencesSnapshot(
                monoDownmixEnabled: snapshot.monoDownmixEnabled,
                panBalance: snapshot.panBalance,
                spatialAudioEnabled: snapshot.spatialAudioEnabled,
                duckDuringVoiceOver: snapshot.duckDuringVoiceOver,
                voiceOverDuckingMultiplier: multiplier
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
        } catch let prefError as AudioBalancePreferencesError {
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

    private func apply(_ candidate: AudioBalancePreferencesSnapshot) -> Bool {
        if candidate == snapshot {
            return true
        }
        do {
            try store.save(candidate)
            snapshot = candidate
            error = nil
            return true
        } catch let prefError as AudioBalancePreferencesError {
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

public struct AudioBalancePreferencesErrorBannerView: View {
    public let error: AudioBalancePreferencesError
    public let onReset: () -> Void

    public init(error: AudioBalancePreferencesError, onReset: @escaping () -> Void) {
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

public struct AudioBalancePreferencesCardView: View {
    @ObservedObject private var controller: AudioBalancePreferencesController

    public init(controller: AudioBalancePreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let error = controller.error {
                AudioBalancePreferencesErrorBannerView(error: error) {
                    _ = controller.reset()
                }
            }
            Toggle(
                "Mono Audio Downmix",
                isOn: Binding(
                    get: { controller.snapshot.monoDownmixEnabled },
                    set: { _ = controller.setMonoDownmixEnabled($0) }
                )
            )
            Toggle(
                "Spatial Audio Effects",
                isOn: Binding(
                    get: { controller.snapshot.spatialAudioEnabled },
                    set: { _ = controller.setSpatialAudioEnabled($0) }
                )
            )
            .disabled(controller.snapshot.monoDownmixEnabled)
            VStack(alignment: .leading, spacing: 4) {
                Text("Left / Right Balance: \(String(format: "%+.2f", controller.snapshot.panBalance))")
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.panBalance },
                        set: { _ = controller.setPanBalance($0) }
                    ),
                    in: AudioBalanceBounds.minPan...AudioBalanceBounds.maxPan,
                    step: 0.1
                )
            }
            Toggle(
                "Duck Game Audio for VoiceOver",
                isOn: Binding(
                    get: { controller.snapshot.duckDuringVoiceOver },
                    set: { _ = controller.setDuckDuringVoiceOver($0) }
                )
            )
            VStack(alignment: .leading, spacing: 4) {
                Text("VoiceOver Ducking: \(Int((controller.snapshot.voiceOverDuckingMultiplier * 100).rounded()))%")
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.voiceOverDuckingMultiplier },
                        set: { _ = controller.setVoiceOverDuckingMultiplier($0) }
                    ),
                    in: AudioBalanceBounds.minDuckingMultiplier...AudioBalanceBounds.maxDuckingMultiplier,
                    step: 0.05
                )
            }
            .disabled(!controller.snapshot.duckDuringVoiceOver)
        }
    }
}
#endif
