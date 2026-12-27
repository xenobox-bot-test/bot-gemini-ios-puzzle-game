import Foundation

public enum AlabasterWarmthTone: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case candle
    case ivory
    case frost

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .candle:
            return "Candle"
        case .ivory:
            return "Ivory"
        case .frost:
            return "Frost"
        }
    }

    public var luminanceScale: Double {
        switch self {
        case .candle:
            return 0.72
        case .ivory:
            return 0.85
        case .frost:
            return 0.94
        }
    }
}

public enum AlabasterHaloDimmerBounds {
    public static let minHaloOpacity: Double = 0.0
    public static let maxHaloOpacity: Double = 1.0
    public static let defaultHaloOpacity: Double = 0.45

    public static let minDimmerFadeSeconds: Double = 0.1
    public static let maxDimmerFadeSeconds: Double = 3.0
    public static let defaultDimmerFadeSeconds: Double = 0.8

    public static let defaultWarmthTone: AlabasterWarmthTone = .ivory
    public static let defaultAutoDimIdleEnabled: Bool = true

    public static func isValidHaloOpacity(_ value: Double) -> Bool {
        value.isFinite && value >= minHaloOpacity && value <= maxHaloOpacity
    }

    public static func clampHaloOpacity(_ value: Double) -> Double {
        guard value.isFinite else { return defaultHaloOpacity }
        let clamped = min(max(value, minHaloOpacity), maxHaloOpacity)
        return clamped == 0.0 ? 0.0 : clamped
    }

    public static func isValidDimmerFadeSeconds(_ value: Double) -> Bool {
        value.isFinite && value >= minDimmerFadeSeconds && value <= maxDimmerFadeSeconds
    }

    public static func clampDimmerFadeSeconds(_ value: Double) -> Double {
        guard value.isFinite else { return defaultDimmerFadeSeconds }
        let clamped = min(max(value, minDimmerFadeSeconds), maxDimmerFadeSeconds)
        return clamped == 0.0 ? 0.0 : clamped
    }
}

public struct AlabasterHaloDimmerPreferencesSnapshot: Codable, Equatable, Sendable {
    public var warmthTone: AlabasterWarmthTone
    public var haloOpacity: Double
    public var dimmerFadeSeconds: Double
    public var autoDimIdleEnabled: Bool

    public static let `default` = AlabasterHaloDimmerPreferencesSnapshot(
        warmthTone: AlabasterHaloDimmerBounds.defaultWarmthTone,
        haloOpacity: AlabasterHaloDimmerBounds.defaultHaloOpacity,
        dimmerFadeSeconds: AlabasterHaloDimmerBounds.defaultDimmerFadeSeconds,
        autoDimIdleEnabled: AlabasterHaloDimmerBounds.defaultAutoDimIdleEnabled
    )

    public init(
        warmthTone: AlabasterWarmthTone = AlabasterHaloDimmerBounds.defaultWarmthTone,
        haloOpacity: Double = AlabasterHaloDimmerBounds.defaultHaloOpacity,
        dimmerFadeSeconds: Double = AlabasterHaloDimmerBounds.defaultDimmerFadeSeconds,
        autoDimIdleEnabled: Bool = AlabasterHaloDimmerBounds.defaultAutoDimIdleEnabled
    ) {
        self.warmthTone = warmthTone
        self.haloOpacity = AlabasterHaloDimmerBounds.clampHaloOpacity(haloOpacity)
        self.dimmerFadeSeconds = AlabasterHaloDimmerBounds.clampDimmerFadeSeconds(dimmerFadeSeconds)
        self.autoDimIdleEnabled = autoDimIdleEnabled
    }

    private enum CodingKeys: String, CodingKey {
        case warmthTone
        case haloOpacity
        case dimmerFadeSeconds
        case autoDimIdleEnabled
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let decodedTone = try container.decode(AlabasterWarmthTone.self, forKey: .warmthTone)
        let decodedOpacity = try container.decode(Double.self, forKey: .haloOpacity)
        let decodedFade = try container.decode(Double.self, forKey: .dimmerFadeSeconds)
        let decodedAutoDim = try container.decode(Bool.self, forKey: .autoDimIdleEnabled)

        guard AlabasterHaloDimmerBounds.isValidHaloOpacity(decodedOpacity) else {
            throw DecodingError.dataCorruptedError(
                forKey: .haloOpacity,
                in: container,
                debugDescription: "haloOpacity must be finite and within [0.0, 1.0]."
            )
        }
        guard AlabasterHaloDimmerBounds.isValidDimmerFadeSeconds(decodedFade) else {
            throw DecodingError.dataCorruptedError(
                forKey: .dimmerFadeSeconds,
                in: container,
                debugDescription: "dimmerFadeSeconds must be finite and within [0.1, 3.0]."
            )
        }

        self.warmthTone = decodedTone
        self.haloOpacity = decodedOpacity == 0.0 ? 0.0 : decodedOpacity
        self.dimmerFadeSeconds = decodedFade == 0.0 ? 0.0 : decodedFade
        self.autoDimIdleEnabled = decodedAutoDim
    }

    public func validated() -> AlabasterHaloDimmerPreferencesSnapshot {
        AlabasterHaloDimmerPreferencesSnapshot(
            warmthTone: warmthTone,
            haloOpacity: haloOpacity,
            dimmerFadeSeconds: dimmerFadeSeconds,
            autoDimIdleEnabled: autoDimIdleEnabled
        )
    }

    public func effectiveHaloOpacity(idleSeconds: Double) -> Double {
        let base = haloOpacity * warmthTone.luminanceScale
        guard base.isFinite else { return 0.0 }
        if !autoDimIdleEnabled {
            let clamped = min(max(base, 0.0), 1.0)
            return clamped == 0.0 ? 0.0 : clamped
        }
        guard idleSeconds.isFinite, idleSeconds >= 0.0, dimmerFadeSeconds.isFinite, dimmerFadeSeconds > 0.0 else {
            return 0.0
        }
        let progress = min(idleSeconds / dimmerFadeSeconds, 1.0)
        let dimmed = base * (1.0 - 0.65 * progress)
        guard dimmed.isFinite else { return 0.0 }
        let clamped = min(max(dimmed, 0.0), 1.0)
        return clamped == 0.0 ? 0.0 : clamped
    }

    public func focusRingContrast(ambientBrightness: Double) -> Double {
        guard ambientBrightness.isFinite else { return 0.0 }
        let clampedBrightness = min(max(ambientBrightness, 0.0), 1.0)
        let compensation = 0.55 + 0.45 * (1.0 - clampedBrightness)
        let result = warmthTone.luminanceScale * haloOpacity * compensation
        guard result.isFinite else { return 0.0 }
        let clamped = min(max(result, 0.0), 1.0)
        return clamped == 0.0 ? 0.0 : clamped
    }
}

public enum AlabasterHaloDimmerPreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed(String)
}

public protocol AlabasterHaloDimmerPreferencesStore: Sendable {
    func load() -> Result<AlabasterHaloDimmerPreferencesSnapshot, AlabasterHaloDimmerPreferencesError>
    func save(_ snapshot: AlabasterHaloDimmerPreferencesSnapshot) -> Result<Void, AlabasterHaloDimmerPreferencesError>
    func clear() -> Result<Void, AlabasterHaloDimmerPreferencesError>
}

public final class InMemoryAlabasterHaloDimmerPreferencesStore: AlabasterHaloDimmerPreferencesStore, @unchecked Sendable {
    private let lock = NSLock()
    private var stored: AlabasterHaloDimmerPreferencesSnapshot
    private var forcedSaveError: AlabasterHaloDimmerPreferencesError?
    private var forcedLoadError: AlabasterHaloDimmerPreferencesError?

    public init(initial: AlabasterHaloDimmerPreferencesSnapshot = .default) {
        self.stored = initial.validated()
    }

    public func setForcedSaveError(_ error: AlabasterHaloDimmerPreferencesError?) {
        lock.lock()
        defer { lock.unlock() }
        forcedSaveError = error
    }

    public func setForcedLoadError(_ error: AlabasterHaloDimmerPreferencesError?) {
        lock.lock()
        defer { lock.unlock() }
        forcedLoadError = error
    }

    public func load() -> Result<AlabasterHaloDimmerPreferencesSnapshot, AlabasterHaloDimmerPreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        if let forcedLoadError {
            return .failure(forcedLoadError)
        }
        return .success(stored)
    }

    public func save(_ snapshot: AlabasterHaloDimmerPreferencesSnapshot) -> Result<Void, AlabasterHaloDimmerPreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        if let forcedSaveError {
            return .failure(forcedSaveError)
        }
        stored = snapshot.validated()
        return .success(())
    }

    public func clear() -> Result<Void, AlabasterHaloDimmerPreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        stored = .default
        return .success(())
    }
}

public final class UserDefaultsAlabasterHaloDimmerPreferencesStore: AlabasterHaloDimmerPreferencesStore, @unchecked Sendable {
    public static let defaultStorageKey = "com.puzzlegame.alabasterHaloDimmerPreferences.v1"

    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = UserDefaultsAlabasterHaloDimmerPreferencesStore.defaultStorageKey
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() -> Result<AlabasterHaloDimmerPreferencesSnapshot, AlabasterHaloDimmerPreferencesError> {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return .success(.default)
        }
        do {
            let decoded = try decoder.decode(AlabasterHaloDimmerPreferencesSnapshot.self, from: data)
            return .success(decoded.validated())
        } catch {
            return .failure(.corruptedData)
        }
    }

    public func save(_ snapshot: AlabasterHaloDimmerPreferencesSnapshot) -> Result<Void, AlabasterHaloDimmerPreferencesError> {
        do {
            let data = try encoder.encode(snapshot.validated())
            userDefaults.set(data, forKey: storageKey)
            return .success(())
        } catch {
            return .failure(.saveFailed(error.localizedDescription))
        }
    }

    public func clear() -> Result<Void, AlabasterHaloDimmerPreferencesError> {
        userDefaults.removeObject(forKey: storageKey)
        return .success(())
    }
}

@MainActor
public final class AlabasterHaloDimmerPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: AlabasterHaloDimmerPreferencesSnapshot
    @Published public private(set) var error: AlabasterHaloDimmerPreferencesError?

    private let store: any AlabasterHaloDimmerPreferencesStore

    public init(store: any AlabasterHaloDimmerPreferencesStore = UserDefaultsAlabasterHaloDimmerPreferencesStore()) {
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

    public func setWarmthTone(_ tone: AlabasterWarmthTone) {
        var next = snapshot
        next.warmthTone = tone
        apply(next)
    }

    public func setHaloOpacity(_ opacity: Double) {
        var next = snapshot
        next.haloOpacity = AlabasterHaloDimmerBounds.clampHaloOpacity(opacity)
        apply(next)
    }

    public func setDimmerFadeSeconds(_ seconds: Double) {
        var next = snapshot
        next.dimmerFadeSeconds = AlabasterHaloDimmerBounds.clampDimmerFadeSeconds(seconds)
        apply(next)
    }

    public func setAutoDimIdleEnabled(_ enabled: Bool) {
        var next = snapshot
        next.autoDimIdleEnabled = enabled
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

    private func apply(_ candidate: AlabasterHaloDimmerPreferencesSnapshot) {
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

public struct AlabasterHaloDimmerErrorBannerView: View {
    public let error: AlabasterHaloDimmerPreferencesError
    public let onDismiss: () -> Void

    public init(error: AlabasterHaloDimmerPreferencesError, onDismiss: @escaping () -> Void) {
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
            return "Saved alabaster halo dimmer settings were corrupted and reset to defaults."
        case .saveFailed(let reason):
            return "Could not save alabaster halo dimmer settings: \(reason)"
        }
    }
}

public struct AlabasterHaloDimmerCardView: View {
    @ObservedObject public var controller: AlabasterHaloDimmerPreferencesController

    public init(controller: AlabasterHaloDimmerPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Alabaster Halo Dimmer")
                .font(.headline)

            if let error = controller.error {
                AlabasterHaloDimmerErrorBannerView(error: error) {
                    controller.dismissError()
                }
            }

            Picker(
                "Warmth Tone",
                selection: Binding(
                    get: { controller.snapshot.warmthTone },
                    set: { controller.setWarmthTone($0) }
                )
            ) {
                ForEach(AlabasterWarmthTone.allCases) { tone in
                    Text(tone.displayName).tag(tone)
                }
            }
            .pickerStyle(.segmented)

            VStack(alignment: .leading, spacing: 4) {
                Text("Halo Opacity: \(Int((controller.snapshot.haloOpacity * 100).rounded()))%")
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.haloOpacity },
                        set: { controller.setHaloOpacity($0) }
                    ),
                    in: AlabasterHaloDimmerBounds.minHaloOpacity...AlabasterHaloDimmerBounds.maxHaloOpacity
                )
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("Dimmer Fade: \(String(format: "%.2fs", controller.snapshot.dimmerFadeSeconds))")
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.dimmerFadeSeconds },
                        set: { controller.setDimmerFadeSeconds($0) }
                    ),
                    in: AlabasterHaloDimmerBounds.minDimmerFadeSeconds...AlabasterHaloDimmerBounds.maxDimmerFadeSeconds
                )
            }

            Toggle(
                "Auto-Dim When Idle",
                isOn: Binding(
                    get: { controller.snapshot.autoDimIdleEnabled },
                    set: { controller.setAutoDimIdleEnabled($0) }
                )
            )

            Button("Reset Halo Defaults") {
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
