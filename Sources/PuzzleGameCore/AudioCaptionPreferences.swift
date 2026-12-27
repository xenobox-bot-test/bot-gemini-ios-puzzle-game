import Foundation

public enum AudioCaptionBounds {
    public static let minScale: Double = 0.8
    public static let maxScale: Double = 1.5
    public static let minBackgroundOpacity: Double = 0.4
    public static let maxBackgroundOpacity: Double = 1.0
    public static let minDurationSeconds: Double = 1.0
    public static let maxDurationSeconds: Double = 5.0

    public static func isValidScale(_ value: Double) -> Bool {
        value.isFinite && value >= minScale && value <= maxScale
    }

    public static func isValidOpacity(_ value: Double) -> Bool {
        value.isFinite && value >= minBackgroundOpacity && value <= maxBackgroundOpacity
    }

    public static func isValidDuration(_ value: Double) -> Bool {
        value.isFinite && value >= minDurationSeconds && value <= maxDurationSeconds
    }
}

public enum AudioCaptionPlacement: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case top
    case bottom

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .top:
            return "Top"
        case .bottom:
            return "Bottom"
        }
    }
}

public enum AudioCaptionCategory: String, CaseIterable, Codable, Equatable, Sendable {
    case gameplay
    case combo
    case timerWarning
    case milestone
}

public struct AudioCaptionPreferencesSnapshot: Codable, Equatable, Sendable {
    public let enabled: Bool
    public let placement: AudioCaptionPlacement
    public let textScale: Double
    public let backgroundOpacity: Double
    public let displayDurationSeconds: Double
    public let includeAmbientGameplayCues: Bool

    public init(
        enabled: Bool = false,
        placement: AudioCaptionPlacement = .bottom,
        textScale: Double = 1.0,
        backgroundOpacity: Double = 0.75,
        displayDurationSeconds: Double = 2.0,
        includeAmbientGameplayCues: Bool = true
    ) {
        self.enabled = enabled
        self.placement = placement
        self.textScale = Self.clamp(
            textScale,
            min: AudioCaptionBounds.minScale,
            max: AudioCaptionBounds.maxScale,
            fallback: 1.0
        )
        self.backgroundOpacity = Self.clamp(
            backgroundOpacity,
            min: AudioCaptionBounds.minBackgroundOpacity,
            max: AudioCaptionBounds.maxBackgroundOpacity,
            fallback: 0.75
        )
        self.displayDurationSeconds = Self.clamp(
            displayDurationSeconds,
            min: AudioCaptionBounds.minDurationSeconds,
            max: AudioCaptionBounds.maxDurationSeconds,
            fallback: 2.0
        )
        self.includeAmbientGameplayCues = includeAmbientGameplayCues
    }

    private static func clamp(_ value: Double, min lower: Double, max upper: Double, fallback: Double) -> Double {
        guard value.isFinite else {
            return fallback
        }
        return Swift.min(upper, Swift.max(lower, value))
    }

    private enum CodingKeys: String, CodingKey {
        case enabled
        case placement
        case textScale
        case backgroundOpacity
        case displayDurationSeconds
        case includeAmbientGameplayCues
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let decodedScale = try container.decode(Double.self, forKey: .textScale)
        guard AudioCaptionBounds.isValidScale(decodedScale) else {
            throw DecodingError.dataCorruptedError(
                forKey: .textScale,
                in: container,
                debugDescription: "textScale must be between 0.8 and 1.5"
            )
        }
        let decodedOpacity = try container.decode(Double.self, forKey: .backgroundOpacity)
        guard AudioCaptionBounds.isValidOpacity(decodedOpacity) else {
            throw DecodingError.dataCorruptedError(
                forKey: .backgroundOpacity,
                in: container,
                debugDescription: "backgroundOpacity must be between 0.4 and 1.0"
            )
        }
        let decodedDuration = try container.decode(Double.self, forKey: .displayDurationSeconds)
        guard AudioCaptionBounds.isValidDuration(decodedDuration) else {
            throw DecodingError.dataCorruptedError(
                forKey: .displayDurationSeconds,
                in: container,
                debugDescription: "displayDurationSeconds must be between 1.0 and 5.0"
            )
        }
        self.enabled = try container.decode(Bool.self, forKey: .enabled)
        self.placement = try container.decode(AudioCaptionPlacement.self, forKey: .placement)
        self.textScale = decodedScale
        self.backgroundOpacity = decodedOpacity
        self.displayDurationSeconds = decodedDuration
        self.includeAmbientGameplayCues = try container.decode(Bool.self, forKey: .includeAmbientGameplayCues)
    }

    public static let `default` = AudioCaptionPreferencesSnapshot()

    public func shouldShowCaption(for category: AudioCaptionCategory) -> Bool {
        guard enabled else {
            return false
        }
        if category == .gameplay && !includeAmbientGameplayCues {
            return false
        }
        return true
    }

    public func resolvedDurationSeconds(for category: AudioCaptionCategory) -> Double {
        let multiplier: Double
        switch category {
        case .gameplay:
            multiplier = 1.0
        case .combo:
            multiplier = 1.15
        case .timerWarning, .milestone:
            multiplier = 1.5
        }
        return Swift.min(AudioCaptionBounds.maxDurationSeconds, displayDurationSeconds * multiplier)
    }
}

public enum AudioCaptionPreferencesError: Error, Equatable, Sendable {
    case loadFailed(String)
    case saveFailed(String)
    case corruptedData(String)

    public var message: String {
        switch self {
        case .loadFailed(let detail):
            return "Failed to load audio caption preferences: \(detail)"
        case .saveFailed(let detail):
            return "Failed to save audio caption preferences: \(detail)"
        case .corruptedData(let detail):
            return "Audio caption preferences were corrupted: \(detail)"
        }
    }
}

public protocol AudioCaptionPreferencesStore: AnyObject {
    func load() throws -> AudioCaptionPreferencesSnapshot?
    func save(_ snapshot: AudioCaptionPreferencesSnapshot) throws
    func clear() throws
}

public final class InMemoryAudioCaptionPreferencesStore: AudioCaptionPreferencesStore {
    public private(set) var storedSnapshot: AudioCaptionPreferencesSnapshot?
    public private(set) var saveCallCount: Int = 0
    public private(set) var clearCallCount: Int = 0
    public var forcedLoadError: AudioCaptionPreferencesError?
    public var forcedSaveError: AudioCaptionPreferencesError?

    public init(initialSnapshot: AudioCaptionPreferencesSnapshot? = nil) {
        self.storedSnapshot = initialSnapshot
    }

    public func load() throws -> AudioCaptionPreferencesSnapshot? {
        if let forcedLoadError {
            throw forcedLoadError
        }
        return storedSnapshot
    }

    public func save(_ snapshot: AudioCaptionPreferencesSnapshot) throws {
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

public final class UserDefaultsAudioCaptionPreferencesStore: AudioCaptionPreferencesStore {
    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = "com.puzzlegame.audioCaptionPreferences.v1"
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() throws -> AudioCaptionPreferencesSnapshot? {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return nil
        }
        do {
            return try decoder.decode(AudioCaptionPreferencesSnapshot.self, from: data)
        } catch {
            throw AudioCaptionPreferencesError.corruptedData(error.localizedDescription)
        }
    }

    public func save(_ snapshot: AudioCaptionPreferencesSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: storageKey)
        } catch {
            throw AudioCaptionPreferencesError.saveFailed(error.localizedDescription)
        }
    }

    public func clear() throws {
        userDefaults.removeObject(forKey: storageKey)
    }
}

@MainActor
public final class AudioCaptionPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: AudioCaptionPreferencesSnapshot
    @Published public private(set) var error: AudioCaptionPreferencesError?

    private let store: AudioCaptionPreferencesStore

    public init(store: AudioCaptionPreferencesStore) {
        self.store = store
        do {
            if let loaded = try store.load() {
                self.snapshot = loaded
                self.error = nil
            } else {
                self.snapshot = .default
                self.error = nil
            }
        } catch let prefError as AudioCaptionPreferencesError {
            self.snapshot = .default
            self.error = prefError
        } catch {
            self.snapshot = .default
            self.error = .loadFailed(error.localizedDescription)
        }
    }

    @discardableResult
    public func setEnabled(_ enabled: Bool) -> Bool {
        apply(
            AudioCaptionPreferencesSnapshot(
                enabled: enabled,
                placement: snapshot.placement,
                textScale: snapshot.textScale,
                backgroundOpacity: snapshot.backgroundOpacity,
                displayDurationSeconds: snapshot.displayDurationSeconds,
                includeAmbientGameplayCues: snapshot.includeAmbientGameplayCues
            )
        )
    }

    @discardableResult
    public func setPlacement(_ placement: AudioCaptionPlacement) -> Bool {
        apply(
            AudioCaptionPreferencesSnapshot(
                enabled: snapshot.enabled,
                placement: placement,
                textScale: snapshot.textScale,
                backgroundOpacity: snapshot.backgroundOpacity,
                displayDurationSeconds: snapshot.displayDurationSeconds,
                includeAmbientGameplayCues: snapshot.includeAmbientGameplayCues
            )
        )
    }

    @discardableResult
    public func setTextScale(_ scale: Double) -> Bool {
        apply(
            AudioCaptionPreferencesSnapshot(
                enabled: snapshot.enabled,
                placement: snapshot.placement,
                textScale: scale,
                backgroundOpacity: snapshot.backgroundOpacity,
                displayDurationSeconds: snapshot.displayDurationSeconds,
                includeAmbientGameplayCues: snapshot.includeAmbientGameplayCues
            )
        )
    }

    @discardableResult
    public func setBackgroundOpacity(_ opacity: Double) -> Bool {
        apply(
            AudioCaptionPreferencesSnapshot(
                enabled: snapshot.enabled,
                placement: snapshot.placement,
                textScale: snapshot.textScale,
                backgroundOpacity: opacity,
                displayDurationSeconds: snapshot.displayDurationSeconds,
                includeAmbientGameplayCues: snapshot.includeAmbientGameplayCues
            )
        )
    }

    @discardableResult
    public func setDisplayDurationSeconds(_ seconds: Double) -> Bool {
        apply(
            AudioCaptionPreferencesSnapshot(
                enabled: snapshot.enabled,
                placement: snapshot.placement,
                textScale: snapshot.textScale,
                backgroundOpacity: snapshot.backgroundOpacity,
                displayDurationSeconds: seconds,
                includeAmbientGameplayCues: snapshot.includeAmbientGameplayCues
            )
        )
    }

    @discardableResult
    public func setIncludeAmbientGameplayCues(_ include: Bool) -> Bool {
        apply(
            AudioCaptionPreferencesSnapshot(
                enabled: snapshot.enabled,
                placement: snapshot.placement,
                textScale: snapshot.textScale,
                backgroundOpacity: snapshot.backgroundOpacity,
                displayDurationSeconds: snapshot.displayDurationSeconds,
                includeAmbientGameplayCues: include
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
        } catch let prefError as AudioCaptionPreferencesError {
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

    private func apply(_ candidate: AudioCaptionPreferencesSnapshot) -> Bool {
        if candidate == snapshot {
            return true
        }
        do {
            try store.save(candidate)
            snapshot = candidate
            error = nil
            return true
        } catch let prefError as AudioCaptionPreferencesError {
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

public struct AudioCaptionPreferencesErrorBannerView: View {
    public let error: AudioCaptionPreferencesError
    public let onReset: () -> Void

    public init(error: AudioCaptionPreferencesError, onReset: @escaping () -> Void) {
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

public struct AudioCaptionPreferencesCardView: View {
    @ObservedObject private var controller: AudioCaptionPreferencesController

    public init(controller: AudioCaptionPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let error = controller.error {
                AudioCaptionPreferencesErrorBannerView(error: error) {
                    _ = controller.reset()
                }
            }
            Toggle(
                "Enable Audio Captions",
                isOn: Binding(
                    get: { controller.snapshot.enabled },
                    set: { _ = controller.setEnabled($0) }
                )
            )
            Picker(
                "Caption Placement",
                selection: Binding(
                    get: { controller.snapshot.placement },
                    set: { _ = controller.setPlacement($0) }
                )
            ) {
                ForEach(AudioCaptionPlacement.allCases) { placement in
                    Text(placement.displayName).tag(placement)
                }
            }
            .disabled(!controller.snapshot.enabled)
            Toggle(
                "Include Gameplay Sound Cues",
                isOn: Binding(
                    get: { controller.snapshot.includeAmbientGameplayCues },
                    set: { _ = controller.setIncludeAmbientGameplayCues($0) }
                )
            )
            .disabled(!controller.snapshot.enabled)
            VStack(alignment: .leading, spacing: 4) {
                Text("Text Size: \(Int((controller.snapshot.textScale * 100).rounded()))%")
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.textScale },
                        set: { _ = controller.setTextScale($0) }
                    ),
                    in: AudioCaptionBounds.minScale...AudioCaptionBounds.maxScale,
                    step: 0.1
                )
            }
            .disabled(!controller.snapshot.enabled)
            VStack(alignment: .leading, spacing: 4) {
                Text("Background Opacity: \(Int((controller.snapshot.backgroundOpacity * 100).rounded()))%")
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.backgroundOpacity },
                        set: { _ = controller.setBackgroundOpacity($0) }
                    ),
                    in: AudioCaptionBounds.minBackgroundOpacity...AudioCaptionBounds.maxBackgroundOpacity,
                    step: 0.05
                )
            }
            .disabled(!controller.snapshot.enabled)
            Stepper(
                "Display Duration: \(String(format: "%.1f", controller.snapshot.displayDurationSeconds))s",
                value: Binding(
                    get: { controller.snapshot.displayDurationSeconds },
                    set: { _ = controller.setDisplayDurationSeconds($0) }
                ),
                in: AudioCaptionBounds.minDurationSeconds...AudioCaptionBounds.maxDurationSeconds,
                step: 0.5
            )
            .disabled(!controller.snapshot.enabled)
        }
    }
}
#endif
