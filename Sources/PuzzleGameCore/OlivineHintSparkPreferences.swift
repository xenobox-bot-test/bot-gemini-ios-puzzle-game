import Foundation

public enum OlivineHintSparkStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case glint
    case star
    case burst
}

public enum OlivineHintSparkError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct OlivineHintSparkSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.5
    public static let minDurationSeconds: Double = 0.1
    public static let maxDurationSeconds: Double = 2.0

    public static let defaultBrightness: Double = 0.68
    public static let minBrightness: Double = 0.0
    public static let maxBrightness: Double = 1.0

    public static let defaultOpacity: Double = 0.8
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinHintDelaySeconds: Int = 3
    public static let minAllowedHintDelaySeconds: Int = 1
    public static let maxAllowedHintDelaySeconds: Int = 30

    public var isEnabled: Bool
    public var style: OlivineHintSparkStyle
    public var durationSeconds: Double
    public var brightness: Double
    public var opacity: Double
    public var minHintDelaySeconds: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: OlivineHintSparkStyle = .glint,
        durationSeconds: Double = Self.defaultDurationSeconds,
        brightness: Double = Self.defaultBrightness,
        opacity: Double = Self.defaultOpacity,
        minHintDelaySeconds: Int = Self.defaultMinHintDelaySeconds,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.brightness = Self.clampBrightness(brightness)
        self.opacity = Self.clampOpacity(opacity)
        self.minHintDelaySeconds = Self.clampMinHintDelaySeconds(minHintDelaySeconds)
        self.respectsReduceMotion = respectsReduceMotion
    }

    public static func clampDurationSeconds(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxDurationSeconds }
            if value == -.infinity { return minDurationSeconds }
            return defaultDurationSeconds
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minDurationSeconds), maxDurationSeconds)
    }

    public static func clampBrightness(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxBrightness }
            if value == -.infinity { return minBrightness }
            return defaultBrightness
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minBrightness), maxBrightness)
    }

    public static func clampOpacity(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxOpacity }
            if value == -.infinity { return minOpacity }
            return defaultOpacity
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minOpacity), maxOpacity)
    }

    public static func clampMinHintDelaySeconds(_ value: Int) -> Int {
        min(max(value, minAllowedHintDelaySeconds), maxAllowedHintDelaySeconds)
    }

    public func normalized() -> OlivineHintSparkSettings {
        OlivineHintSparkSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            brightness: brightness,
            opacity: opacity,
            minHintDelaySeconds: minHintDelaySeconds,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedSpark(
        hintDelaySeconds: Int,
        brightnessScale: Double,
        isReduceMotionEnabled: Bool
    ) -> OlivineHintSparkPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, hintDelaySeconds >= clamped.minHintDelaySeconds else {
            return OlivineHintSparkPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                brightness: 0.0,
                opacity: 0.0
            )
        }

        let safeScale: Double
        if brightnessScale.isFinite {
            let bounded = min(max(brightnessScale, 0.5), 2.0)
            safeScale = bounded == 0.0 ? 0.5 : bounded
        } else if brightnessScale == .infinity {
            safeScale = 2.0
        } else {
            safeScale = 1.0
        }

        let resolvedBrightness = Self.clampBrightness(clamped.brightness * safeScale)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return OlivineHintSparkPlan(
                isVisible: true,
                style: .glint,
                durationSeconds: 0.0,
                brightness: 0.0,
                opacity: clamped.opacity
            )
        }

        return OlivineHintSparkPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            brightness: resolvedBrightness,
            opacity: clamped.opacity
        )
    }
}

public struct OlivineHintSparkPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: OlivineHintSparkStyle
    public let durationSeconds: Double
    public let brightness: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: OlivineHintSparkStyle,
        durationSeconds: Double,
        brightness: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.brightness = brightness == 0.0 ? 0.0 : brightness
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class OlivineHintSparkPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.olivineHintSparkPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = OlivineHintSparkPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> OlivineHintSparkSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(OlivineHintSparkSettings.self, from: data) else {
            return OlivineHintSparkSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: OlivineHintSparkSettings) -> Result<Void, OlivineHintSparkError> {
        let normalized = settings.normalized()
        guard let data = try? encoder.encode(normalized) else {
            return .failure(.storageEncodingFailed)
        }
        userDefaults.set(data, forKey: key)
        guard userDefaults.data(forKey: key) != nil else {
            return .failure(.storageWriteFailed)
        }
        return .success(())
    }

    public func reset() {
        userDefaults.removeObject(forKey: key)
    }
}
