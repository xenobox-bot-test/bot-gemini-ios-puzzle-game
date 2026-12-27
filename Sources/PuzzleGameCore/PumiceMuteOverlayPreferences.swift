import Foundation

public enum PumiceOverlayStyle: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case badge
    case toast
    case banner

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .badge:
            return "Badge"
        case .toast:
            return "Toast"
        case .banner:
            return "Banner"
        }
    }

    public var durationMultiplier: Double {
        switch self {
        case .badge:
            return 0.8
        case .toast:
            return 1.0
        case .banner:
            return 1.2
        }
    }
}

public enum PumiceMuteOverlayBounds {
    public static let minDisplayDurationSeconds: Double = 0.5
    public static let maxDisplayDurationSeconds: Double = 4.0
    public static let defaultDisplayDurationSeconds: Double = 1.5
    public static let maxEffectiveDurationSeconds: Double = 5.0

    public static let minOverlayOpacity: Double = 0.2
    public static let maxOverlayOpacity: Double = 1.0
    public static let defaultOverlayOpacity: Double = 0.85

    public static let minAmbientBrightness: Double = 0.0
    public static let maxAmbientBrightness: Double = 1.0

    public static let defaultOverlayStyle: PumiceOverlayStyle = .toast
    public static let defaultShowChannelLabelEnabled: Bool = true

    public static func isValidDisplayDurationSeconds(_ value: Double) -> Bool {
        value.isFinite && value >= minDisplayDurationSeconds && value <= maxDisplayDurationSeconds
    }

    public static func clampDisplayDurationSeconds(_ value: Double) -> Double {
        guard value.isFinite else { return defaultDisplayDurationSeconds }
        let clamped = min(max(value, minDisplayDurationSeconds), maxDisplayDurationSeconds)
        return clamped == 0.0 ? 0.0 : clamped
    }

    public static func isValidOverlayOpacity(_ value: Double) -> Bool {
        value.isFinite && value >= minOverlayOpacity && value <= maxOverlayOpacity
    }

    public static func clampOverlayOpacity(_ value: Double) -> Double {
        guard value.isFinite else { return defaultOverlayOpacity }
        let clamped = min(max(value, minOverlayOpacity), maxOverlayOpacity)
        return clamped == 0.0 ? 0.0 : clamped
    }
}

public struct PumiceMuteOverlayPreferencesSnapshot: Codable, Equatable, Sendable {
    public var overlayStyle: PumiceOverlayStyle
    public var displayDurationSeconds: Double
    public var overlayOpacity: Double
    public var showChannelLabelEnabled: Bool

    public static let `default` = PumiceMuteOverlayPreferencesSnapshot(
        overlayStyle: PumiceMuteOverlayBounds.defaultOverlayStyle,
        displayDurationSeconds: PumiceMuteOverlayBounds.defaultDisplayDurationSeconds,
        overlayOpacity: PumiceMuteOverlayBounds.defaultOverlayOpacity,
        showChannelLabelEnabled: PumiceMuteOverlayBounds.defaultShowChannelLabelEnabled
    )

    public init(
        overlayStyle: PumiceOverlayStyle = PumiceMuteOverlayBounds.defaultOverlayStyle,
        displayDurationSeconds: Double = PumiceMuteOverlayBounds.defaultDisplayDurationSeconds,
        overlayOpacity: Double = PumiceMuteOverlayBounds.defaultOverlayOpacity,
        showChannelLabelEnabled: Bool = PumiceMuteOverlayBounds.defaultShowChannelLabelEnabled
    ) {
        self.overlayStyle = overlayStyle
        self.displayDurationSeconds = PumiceMuteOverlayBounds.clampDisplayDurationSeconds(displayDurationSeconds)
        self.overlayOpacity = PumiceMuteOverlayBounds.clampOverlayOpacity(overlayOpacity)
        self.showChannelLabelEnabled = showChannelLabelEnabled
    }

    private enum CodingKeys: String, CodingKey {
        case overlayStyle
        case displayDurationSeconds
        case overlayOpacity
        case showChannelLabelEnabled
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let decodedStyle = try container.decode(PumiceOverlayStyle.self, forKey: .overlayStyle)
        let decodedDuration = try container.decode(Double.self, forKey: .displayDurationSeconds)
        let decodedOpacity = try container.decode(Double.self, forKey: .overlayOpacity)
        let decodedShowChannel = try container.decode(Bool.self, forKey: .showChannelLabelEnabled)

        guard PumiceMuteOverlayBounds.isValidDisplayDurationSeconds(decodedDuration) else {
            throw DecodingError.dataCorruptedError(
                forKey: .displayDurationSeconds,
                in: container,
                debugDescription: "displayDurationSeconds must be finite and within [0.5, 4.0]."
            )
        }
        guard PumiceMuteOverlayBounds.isValidOverlayOpacity(decodedOpacity) else {
            throw DecodingError.dataCorruptedError(
                forKey: .overlayOpacity,
                in: container,
                debugDescription: "overlayOpacity must be finite and within [0.2, 1.0]."
            )
        }

        self.overlayStyle = decodedStyle
        self.displayDurationSeconds = decodedDuration == 0.0 ? 0.0 : decodedDuration
        self.overlayOpacity = decodedOpacity == 0.0 ? 0.0 : decodedOpacity
        self.showChannelLabelEnabled = decodedShowChannel
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(overlayStyle, forKey: .overlayStyle)
        try container.encode(displayDurationSeconds == 0.0 ? 0.0 : displayDurationSeconds, forKey: .displayDurationSeconds)
        try container.encode(overlayOpacity == 0.0 ? 0.0 : overlayOpacity, forKey: .overlayOpacity)
        try container.encode(showChannelLabelEnabled, forKey: .showChannelLabelEnabled)
    }

    public func effectiveDisplayDurationSeconds(isReduceMotionActive: Bool) -> Double {
        if isReduceMotionActive {
            return PumiceMuteOverlayBounds.minDisplayDurationSeconds
        }
        let baseDuration = PumiceMuteOverlayBounds.clampDisplayDurationSeconds(displayDurationSeconds)
        let raw = baseDuration * overlayStyle.durationMultiplier
        guard raw.isFinite, raw > 0.0 else { return 0.0 }
        let clamped = min(raw, PumiceMuteOverlayBounds.maxEffectiveDurationSeconds)
        return clamped == 0.0 ? 0.0 : clamped
    }

    public func effectiveOverlayOpacity(ambientBrightness: Double) -> Double {
        let baseOpacity = PumiceMuteOverlayBounds.clampOverlayOpacity(overlayOpacity)
        let safeBrightness: Double
        if ambientBrightness == .infinity {
            safeBrightness = PumiceMuteOverlayBounds.maxAmbientBrightness
        } else if ambientBrightness == -.infinity {
            safeBrightness = PumiceMuteOverlayBounds.minAmbientBrightness
        } else if ambientBrightness.isFinite {
            safeBrightness = min(max(ambientBrightness, PumiceMuteOverlayBounds.minAmbientBrightness), PumiceMuteOverlayBounds.maxAmbientBrightness)
        } else {
            safeBrightness = 0.5
        }
        let raw = baseOpacity * (0.7 + safeBrightness * 0.3)
        guard raw.isFinite, raw > 0.0 else { return 0.0 }
        let clamped = min(max(raw, PumiceMuteOverlayBounds.minOverlayOpacity), PumiceMuteOverlayBounds.maxOverlayOpacity)
        return clamped == 0.0 ? 0.0 : clamped
    }
}

public enum PumiceMuteOverlayPreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed(String)

    public var message: String {
        switch self {
        case .corruptedData:
            return "Saved mute overlay preferences are corrupted."
        case .saveFailed(let reason):
            return "Failed to save mute overlay preferences: \(reason)"
        }
    }
}

public protocol PumiceMuteOverlayPreferencesStore: Sendable {
    func load() -> Result<PumiceMuteOverlayPreferencesSnapshot, PumiceMuteOverlayPreferencesError>
    func save(_ snapshot: PumiceMuteOverlayPreferencesSnapshot) -> Result<Void, PumiceMuteOverlayPreferencesError>
    func clear() -> Result<Void, PumiceMuteOverlayPreferencesError>
}

public final class UserDefaultsPumiceMuteOverlayPreferencesStore: PumiceMuteOverlayPreferencesStore, @unchecked Sendable {
    public static let defaultStorageKey = "com.puzzlegame.pumiceMuteOverlayPreferences.v1"

    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = UserDefaultsPumiceMuteOverlayPreferencesStore.defaultStorageKey
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() -> Result<PumiceMuteOverlayPreferencesSnapshot, PumiceMuteOverlayPreferencesError> {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return .success(.default)
        }
        do {
            let decoded = try decoder.decode(PumiceMuteOverlayPreferencesSnapshot.self, from: data)
            return .success(decoded)
        } catch {
            return .failure(.corruptedData)
        }
    }

    public func save(_ snapshot: PumiceMuteOverlayPreferencesSnapshot) -> Result<Void, PumiceMuteOverlayPreferencesError> {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: storageKey)
            return .success(())
        } catch {
            return .failure(.saveFailed(error.localizedDescription))
        }
    }

    public func clear() -> Result<Void, PumiceMuteOverlayPreferencesError> {
        userDefaults.removeObject(forKey: storageKey)
        return .success(())
    }
}

public final class InMemoryPumiceMuteOverlayPreferencesStore: PumiceMuteOverlayPreferencesStore, @unchecked Sendable {
    private let lock = NSLock()
    private var snapshot: PumiceMuteOverlayPreferencesSnapshot?
    private var forcedLoadError: PumiceMuteOverlayPreferencesError?
    private var forcedSaveError: PumiceMuteOverlayPreferencesError?

    public init(initialSnapshot: PumiceMuteOverlayPreferencesSnapshot? = nil) {
        self.snapshot = initialSnapshot
    }

    public func setForcedLoadError(_ error: PumiceMuteOverlayPreferencesError?) {
        lock.lock()
        defer { lock.unlock() }
        forcedLoadError = error
    }

    public func setForcedSaveError(_ error: PumiceMuteOverlayPreferencesError?) {
        lock.lock()
        defer { lock.unlock() }
        forcedSaveError = error
    }

    public func load() -> Result<PumiceMuteOverlayPreferencesSnapshot, PumiceMuteOverlayPreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        if let error = forcedLoadError {
            return .failure(error)
        }
        return .success(snapshot ?? .default)
    }

    public func save(_ snapshot: PumiceMuteOverlayPreferencesSnapshot) -> Result<Void, PumiceMuteOverlayPreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        if let error = forcedSaveError {
            return .failure(error)
        }
        self.snapshot = snapshot
        return .success(())
    }

    public func clear() -> Result<Void, PumiceMuteOverlayPreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        if let error = forcedSaveError {
            return .failure(error)
        }
        snapshot = nil
        return .success(())
    }
}

#if canImport(Combine) && canImport(SwiftUI)
import Combine
import SwiftUI

@MainActor
public final class PumiceMuteOverlayPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: PumiceMuteOverlayPreferencesSnapshot
    @Published public private(set) var error: PumiceMuteOverlayPreferencesError?

    private let store: PumiceMuteOverlayPreferencesStore

    public init(store: PumiceMuteOverlayPreferencesStore = UserDefaultsPumiceMuteOverlayPreferencesStore()) {
        self.store = store
        switch store.load() {
        case .success(let loaded):
            self.snapshot = loaded
            self.error = nil
        case .failure(let loadError):
            self.snapshot = .default
            self.error = loadError
        }
    }

    public func setOverlayStyle(_ style: PumiceOverlayStyle) {
        var next = snapshot
        next.overlayStyle = style
        persist(next)
    }

    public func setDisplayDurationSeconds(_ seconds: Double) {
        var next = snapshot
        next.displayDurationSeconds = PumiceMuteOverlayBounds.clampDisplayDurationSeconds(seconds)
        persist(next)
    }

    public func setOverlayOpacity(_ opacity: Double) {
        var next = snapshot
        next.overlayOpacity = PumiceMuteOverlayBounds.clampOverlayOpacity(opacity)
        persist(next)
    }

    public func setShowChannelLabelEnabled(_ enabled: Bool) {
        var next = snapshot
        next.showChannelLabelEnabled = enabled
        persist(next)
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

    private func persist(_ next: PumiceMuteOverlayPreferencesSnapshot) {
        switch store.save(next) {
        case .success:
            snapshot = next
            error = nil
        case .failure(let saveError):
            error = saveError
        }
    }
}

public struct PumiceMuteOverlayErrorBannerView: View {
    public let error: PumiceMuteOverlayPreferencesError
    public let onDismiss: () -> Void

    public init(error: PumiceMuteOverlayPreferencesError, onDismiss: @escaping () -> Void) {
        self.error = error
        self.onDismiss = onDismiss
    }

    public var body: some View {
        HStack {
            Text(error.message)
                .font(.footnote)
                .foregroundColor(.red)
            Spacer()
            Button("Dismiss", action: onDismiss)
                .font(.footnote)
        }
        .padding(8)
        .background(Color.red.opacity(0.1))
        .cornerRadius(8)
    }
}

public struct PumiceMuteOverlayPreferencesCardView: View {
    @ObservedObject public var controller: PumiceMuteOverlayPreferencesController

    public init(controller: PumiceMuteOverlayPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Mute Overlay")
                .font(.headline)

            if let error = controller.error {
                PumiceMuteOverlayErrorBannerView(error: error) {
                    controller.dismissError()
                }
            }

            Picker(
                "Style",
                selection: Binding(
                    get: { controller.snapshot.overlayStyle },
                    set: { controller.setOverlayStyle($0) }
                )
            ) {
                ForEach(PumiceOverlayStyle.allCases) { style in
                    Text(style.displayName).tag(style)
                }
            }
            .pickerStyle(.segmented)

            VStack(alignment: .leading, spacing: 4) {
                Text(String(format: "Duration: %.1fs", controller.snapshot.displayDurationSeconds))
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.displayDurationSeconds },
                        set: { controller.setDisplayDurationSeconds($0) }
                    ),
                    in: PumiceMuteOverlayBounds.minDisplayDurationSeconds...PumiceMuteOverlayBounds.maxDisplayDurationSeconds
                )
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("Opacity: \(Int((controller.snapshot.overlayOpacity * 100.0).rounded()))%")
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.overlayOpacity },
                        set: { controller.setOverlayOpacity($0) }
                    ),
                    in: PumiceMuteOverlayBounds.minOverlayOpacity...PumiceMuteOverlayBounds.maxOverlayOpacity
                )
            }

            Toggle(
                "Show Channel Label",
                isOn: Binding(
                    get: { controller.snapshot.showChannelLabelEnabled },
                    set: { controller.setShowChannelLabelEnabled($0) }
                )
            )

            Button("Reset to Default") {
                controller.reset()
            }
            .font(.subheadline)
        }
        .padding()
        .background(Color.secondary.opacity(0.08))
        .cornerRadius(12)
    }
}
#endif
