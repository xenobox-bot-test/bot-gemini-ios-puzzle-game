import Foundation

public enum BrightnessContrastBounds {
    public static let minBrightness: Double = -0.3
    public static let maxBrightness: Double = 0.3
    public static let minContrast: Double = 0.75
    public static let maxContrast: Double = 1.5
    public static let minBlueLightFilter: Double = 0.0
    public static let maxBlueLightFilter: Double = 0.6

    public static func isValidBrightness(_ value: Double) -> Bool {
        value.isFinite && value >= minBrightness && value <= maxBrightness
    }

    public static func isValidContrast(_ value: Double) -> Bool {
        value.isFinite && value >= minContrast && value <= maxContrast
    }

    public static func isValidBlueLightFilter(_ value: Double) -> Bool {
        value.isFinite && value >= minBlueLightFilter && value <= maxBlueLightFilter
    }
}

public enum BrightnessContrastPreset: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case standard
    case brightRoom
    case lowLight
    case highContrast
    case custom

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .standard:
            return "Standard"
        case .brightRoom:
            return "Bright Room"
        case .lowLight:
            return "Low Light"
        case .highContrast:
            return "High Contrast"
        case .custom:
            return "Custom"
        }
    }

    public var defaultValues: (brightness: Double, contrast: Double, blueLightFilterStrength: Double)? {
        switch self {
        case .standard:
            return (0.0, 1.0, 0.0)
        case .brightRoom:
            return (0.15, 1.15, 0.0)
        case .lowLight:
            return (-0.15, 0.95, 0.35)
        case .highContrast:
            return (0.0, 1.35, 0.0)
        case .custom:
            return nil
        }
    }
}

public struct BrightnessContrastPreferencesSnapshot: Codable, Equatable, Sendable {
    public let preset: BrightnessContrastPreset
    public let brightness: Double
    public let contrast: Double
    public let blueLightFilterStrength: Double
    public let followSystemHighContrast: Bool

    public init(
        preset: BrightnessContrastPreset = .standard,
        brightness: Double = 0.0,
        contrast: Double = 1.0,
        blueLightFilterStrength: Double = 0.0,
        followSystemHighContrast: Bool = true
    ) {
        self.preset = preset
        self.brightness = Self.clamp(
            brightness,
            min: BrightnessContrastBounds.minBrightness,
            max: BrightnessContrastBounds.maxBrightness,
            fallback: 0.0
        )
        self.contrast = Self.clamp(
            contrast,
            min: BrightnessContrastBounds.minContrast,
            max: BrightnessContrastBounds.maxContrast,
            fallback: 1.0
        )
        self.blueLightFilterStrength = Self.clamp(
            blueLightFilterStrength,
            min: BrightnessContrastBounds.minBlueLightFilter,
            max: BrightnessContrastBounds.maxBlueLightFilter,
            fallback: 0.0
        )
        self.followSystemHighContrast = followSystemHighContrast
    }

    private static func clamp(_ value: Double, min lower: Double, max upper: Double, fallback: Double) -> Double {
        guard value.isFinite else {
            return fallback
        }
        return Swift.min(upper, Swift.max(lower, value))
    }

    private enum CodingKeys: String, CodingKey {
        case preset
        case brightness
        case contrast
        case blueLightFilterStrength
        case followSystemHighContrast
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let decodedBrightness = try container.decode(Double.self, forKey: .brightness)
        guard BrightnessContrastBounds.isValidBrightness(decodedBrightness) else {
            throw DecodingError.dataCorruptedError(
                forKey: .brightness,
                in: container,
                debugDescription: "brightness must be between -0.3 and 0.3"
            )
        }
        let decodedContrast = try container.decode(Double.self, forKey: .contrast)
        guard BrightnessContrastBounds.isValidContrast(decodedContrast) else {
            throw DecodingError.dataCorruptedError(
                forKey: .contrast,
                in: container,
                debugDescription: "contrast must be between 0.75 and 1.5"
            )
        }
        let decodedBlueLight = try container.decode(Double.self, forKey: .blueLightFilterStrength)
        guard BrightnessContrastBounds.isValidBlueLightFilter(decodedBlueLight) else {
            throw DecodingError.dataCorruptedError(
                forKey: .blueLightFilterStrength,
                in: container,
                debugDescription: "blueLightFilterStrength must be between 0.0 and 0.6"
            )
        }
        self.preset = try container.decode(BrightnessContrastPreset.self, forKey: .preset)
        self.brightness = decodedBrightness
        self.contrast = decodedContrast
        self.blueLightFilterStrength = decodedBlueLight
        self.followSystemHighContrast = try container.decode(Bool.self, forKey: .followSystemHighContrast)
    }

    public static let `default` = BrightnessContrastPreferencesSnapshot()

    public func effectiveContrast(systemIncreaseContrast: Bool = false) -> Double {
        guard followSystemHighContrast && systemIncreaseContrast else {
            return contrast
        }
        return Swift.min(BrightnessContrastBounds.maxContrast, Swift.max(contrast, 1.25))
    }

    public func adjustedLuminance(for luminance: Double, systemIncreaseContrast: Bool = false) -> Double {
        guard luminance.isFinite else {
            return 0.5
        }
        let appliedContrast = effectiveContrast(systemIncreaseContrast: systemIncreaseContrast)
        let shifted = (luminance - 0.5) * appliedContrast + 0.5 + brightness
        return Swift.min(1.0, Swift.max(0.0, shifted))
    }
}

public enum BrightnessContrastPreferencesError: Error, Equatable, Sendable {
    case loadFailed(String)
    case saveFailed(String)
    case corruptedData(String)

    public var message: String {
        switch self {
        case .loadFailed(let detail):
            return "Failed to load brightness and contrast preferences: \(detail)"
        case .saveFailed(let detail):
            return "Failed to save brightness and contrast preferences: \(detail)"
        case .corruptedData(let detail):
            return "Brightness and contrast preferences were corrupted: \(detail)"
        }
    }
}

public protocol BrightnessContrastPreferencesStore: AnyObject {
    func load() throws -> BrightnessContrastPreferencesSnapshot?
    func save(_ snapshot: BrightnessContrastPreferencesSnapshot) throws
    func clear() throws
}

public final class InMemoryBrightnessContrastPreferencesStore: BrightnessContrastPreferencesStore {
    public private(set) var storedSnapshot: BrightnessContrastPreferencesSnapshot?
    public private(set) var saveCallCount: Int = 0
    public private(set) var clearCallCount: Int = 0
    public var forcedLoadError: BrightnessContrastPreferencesError?
    public var forcedSaveError: BrightnessContrastPreferencesError?

    public init(initialSnapshot: BrightnessContrastPreferencesSnapshot? = nil) {
        self.storedSnapshot = initialSnapshot
    }

    public func load() throws -> BrightnessContrastPreferencesSnapshot? {
        if let forcedLoadError {
            throw forcedLoadError
        }
        return storedSnapshot
    }

    public func save(_ snapshot: BrightnessContrastPreferencesSnapshot) throws {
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

public final class UserDefaultsBrightnessContrastPreferencesStore: BrightnessContrastPreferencesStore {
    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = "com.puzzlegame.brightnessContrastPreferences.v1"
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() throws -> BrightnessContrastPreferencesSnapshot? {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return nil
        }
        do {
            return try decoder.decode(BrightnessContrastPreferencesSnapshot.self, from: data)
        } catch {
            throw BrightnessContrastPreferencesError.corruptedData(error.localizedDescription)
        }
    }

    public func save(_ snapshot: BrightnessContrastPreferencesSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: storageKey)
        } catch {
            throw BrightnessContrastPreferencesError.saveFailed(error.localizedDescription)
        }
    }

    public func clear() throws {
        userDefaults.removeObject(forKey: storageKey)
    }
}

@MainActor
public final class BrightnessContrastPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: BrightnessContrastPreferencesSnapshot
    @Published public private(set) var error: BrightnessContrastPreferencesError?

    private let store: BrightnessContrastPreferencesStore

    public init(store: BrightnessContrastPreferencesStore) {
        self.store = store
        do {
            if let loaded = try store.load() {
                self.snapshot = loaded
                self.error = nil
            } else {
                self.snapshot = .default
                self.error = nil
            }
        } catch let prefError as BrightnessContrastPreferencesError {
            self.snapshot = .default
            self.error = prefError
        } catch {
            self.snapshot = .default
            self.error = .loadFailed(error.localizedDescription)
        }
    }

    @discardableResult
    public func setPreset(_ preset: BrightnessContrastPreset) -> Bool {
        if let values = preset.defaultValues {
            return apply(
                BrightnessContrastPreferencesSnapshot(
                    preset: preset,
                    brightness: values.brightness,
                    contrast: values.contrast,
                    blueLightFilterStrength: values.blueLightFilterStrength,
                    followSystemHighContrast: snapshot.followSystemHighContrast
                )
            )
        }
        return apply(
            BrightnessContrastPreferencesSnapshot(
                preset: .custom,
                brightness: snapshot.brightness,
                contrast: snapshot.contrast,
                blueLightFilterStrength: snapshot.blueLightFilterStrength,
                followSystemHighContrast: snapshot.followSystemHighContrast
            )
        )
    }

    @discardableResult
    public func setBrightness(_ brightness: Double) -> Bool {
        apply(
            BrightnessContrastPreferencesSnapshot(
                preset: .custom,
                brightness: brightness,
                contrast: snapshot.contrast,
                blueLightFilterStrength: snapshot.blueLightFilterStrength,
                followSystemHighContrast: snapshot.followSystemHighContrast
            )
        )
    }

    @discardableResult
    public func setContrast(_ contrast: Double) -> Bool {
        apply(
            BrightnessContrastPreferencesSnapshot(
                preset: .custom,
                brightness: snapshot.brightness,
                contrast: contrast,
                blueLightFilterStrength: snapshot.blueLightFilterStrength,
                followSystemHighContrast: snapshot.followSystemHighContrast
            )
        )
    }

    @discardableResult
    public func setBlueLightFilterStrength(_ strength: Double) -> Bool {
        apply(
            BrightnessContrastPreferencesSnapshot(
                preset: .custom,
                brightness: snapshot.brightness,
                contrast: snapshot.contrast,
                blueLightFilterStrength: strength,
                followSystemHighContrast: snapshot.followSystemHighContrast
            )
        )
    }

    @discardableResult
    public func setFollowSystemHighContrast(_ enabled: Bool) -> Bool {
        apply(
            BrightnessContrastPreferencesSnapshot(
                preset: snapshot.preset,
                brightness: snapshot.brightness,
                contrast: snapshot.contrast,
                blueLightFilterStrength: snapshot.blueLightFilterStrength,
                followSystemHighContrast: enabled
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
        } catch let prefError as BrightnessContrastPreferencesError {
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

    private func apply(_ candidate: BrightnessContrastPreferencesSnapshot) -> Bool {
        if candidate == snapshot {
            return true
        }
        do {
            try store.save(candidate)
            snapshot = candidate
            error = nil
            return true
        } catch let prefError as BrightnessContrastPreferencesError {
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

public struct BrightnessContrastPreferencesErrorBannerView: View {
    public let error: BrightnessContrastPreferencesError
    public let onReset: () -> Void

    public init(error: BrightnessContrastPreferencesError, onReset: @escaping () -> Void) {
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

public struct BrightnessContrastPreferencesCardView: View {
    @ObservedObject private var controller: BrightnessContrastPreferencesController

    public init(controller: BrightnessContrastPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let error = controller.error {
                BrightnessContrastPreferencesErrorBannerView(error: error) {
                    _ = controller.reset()
                }
            }
            Picker(
                "Display Preset",
                selection: Binding(
                    get: { controller.snapshot.preset },
                    set: { _ = controller.setPreset($0) }
                )
            ) {
                ForEach(BrightnessContrastPreset.allCases) { preset in
                    Text(preset.displayName).tag(preset)
                }
            }
            VStack(alignment: .leading, spacing: 4) {
                Text("Brightness Offset: \(String(format: "%+.2f", controller.snapshot.brightness))")
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.brightness },
                        set: { _ = controller.setBrightness($0) }
                    ),
                    in: BrightnessContrastBounds.minBrightness...BrightnessContrastBounds.maxBrightness,
                    step: 0.05
                )
            }
            VStack(alignment: .leading, spacing: 4) {
                Text("Contrast: \(Int((controller.snapshot.contrast * 100).rounded()))%")
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.contrast },
                        set: { _ = controller.setContrast($0) }
                    ),
                    in: BrightnessContrastBounds.minContrast...BrightnessContrastBounds.maxContrast,
                    step: 0.05
                )
            }
            VStack(alignment: .leading, spacing: 4) {
                Text("Blue-Light Filter: \(Int((controller.snapshot.blueLightFilterStrength * 100).rounded()))%")
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.blueLightFilterStrength },
                        set: { _ = controller.setBlueLightFilterStrength($0) }
                    ),
                    in: BrightnessContrastBounds.minBlueLightFilter...BrightnessContrastBounds.maxBlueLightFilter,
                    step: 0.05
                )
            }
            Toggle(
                "Follow System Increase Contrast",
                isOn: Binding(
                    get: { controller.snapshot.followSystemHighContrast },
                    set: { _ = controller.setFollowSystemHighContrast($0) }
                )
            )
        }
    }
}
#endif
