import Foundation

public enum SeleniteSwapSparkStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case seam
    case twin
    case stardust
}

public enum SeleniteSwapSparkError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct SeleniteSwapSparkSettings: Codable, Sendable, Equatable {
    public static let defaultSparkCount: Int = 5
    public static let minSparkCount: Int = 2
    public static let maxSparkCount: Int = 12

    public static let defaultTravelPoints: Double = 18.0
    public static let minTravelPoints: Double = 4.0
    public static let maxTravelPoints: Double = 48.0

    public static let defaultFadeDurationMs: Double = 180.0
    public static let minFadeDurationMs: Double = 60.0
    public static let maxFadeDurationMs: Double = 420.0

    public static let defaultBrightness: Double = 0.78
    public static let minBrightness: Double = 0.15
    public static let maxBrightness: Double = 1.0

    public var isEnabled: Bool
    public var style: SeleniteSwapSparkStyle
    public var sparkCount: Int
    public var travelPoints: Double
    public var fadeDurationMs: Double
    public var brightness: Double
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: SeleniteSwapSparkStyle = .seam,
        sparkCount: Int = Self.defaultSparkCount,
        travelPoints: Double = Self.defaultTravelPoints,
        fadeDurationMs: Double = Self.defaultFadeDurationMs,
        brightness: Double = Self.defaultBrightness,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.sparkCount = Self.clampSparkCount(sparkCount)
        self.travelPoints = Self.clampTravelPoints(travelPoints)
        self.fadeDurationMs = Self.clampFadeDurationMs(fadeDurationMs)
        self.brightness = Self.clampBrightness(brightness)
        self.respectsReduceMotion = respectsReduceMotion
    }

    public static func clampSparkCount(_ value: Int) -> Int {
        min(max(value, minSparkCount), maxSparkCount)
    }

    public static func clampTravelPoints(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxTravelPoints }
            if value == -.infinity { return minTravelPoints }
            return defaultTravelPoints
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minTravelPoints), maxTravelPoints)
    }

    public static func clampFadeDurationMs(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxFadeDurationMs }
            if value == -.infinity { return minFadeDurationMs }
            return defaultFadeDurationMs
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minFadeDurationMs), maxFadeDurationMs)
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

    public func normalized() -> SeleniteSwapSparkSettings {
        SeleniteSwapSparkSettings(
            isEnabled: isEnabled,
            style: style,
            sparkCount: sparkCount,
            travelPoints: travelPoints,
            fadeDurationMs: fadeDurationMs,
            brightness: brightness,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedSparkPlan(
        swapSpeedScale: Double,
        isReduceMotionEnabled: Bool
    ) -> SeleniteSwapSparkPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off else {
            return SeleniteSwapSparkPlan(
                isVisible: false,
                style: .off,
                sparkCount: 0,
                travelPoints: 0.0,
                fadeDurationMs: 0.0,
                brightness: 0.0
            )
        }

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return SeleniteSwapSparkPlan(
                isVisible: true,
                style: .seam,
                sparkCount: Self.minSparkCount,
                travelPoints: Self.minTravelPoints,
                fadeDurationMs: min(clamped.fadeDurationMs, 110.0),
                brightness: min(clamped.brightness, 0.5)
            )
        }

        let safeScale: Double
        if swapSpeedScale.isFinite {
            let positive = min(max(swapSpeedScale, 0.5), 2.0)
            safeScale = positive == 0.0 ? 0.5 : positive
        } else if swapSpeedScale == .infinity {
            safeScale = 2.0
        } else {
            safeScale = 1.0
        }

        let resolvedTravel = Self.clampTravelPoints(clamped.travelPoints * safeScale)
        let resolvedBrightness = Self.clampBrightness(clamped.brightness * min(0.85 + safeScale * 0.15, 1.15))

        return SeleniteSwapSparkPlan(
            isVisible: true,
            style: clamped.style,
            sparkCount: clamped.sparkCount,
            travelPoints: resolvedTravel,
            fadeDurationMs: clamped.fadeDurationMs,
            brightness: resolvedBrightness
        )
    }
}

public struct SeleniteSwapSparkPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: SeleniteSwapSparkStyle
    public let sparkCount: Int
    public let travelPoints: Double
    public let fadeDurationMs: Double
    public let brightness: Double

    public init(
        isVisible: Bool,
        style: SeleniteSwapSparkStyle,
        sparkCount: Int,
        travelPoints: Double,
        fadeDurationMs: Double,
        brightness: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.sparkCount = sparkCount
        self.travelPoints = travelPoints == 0.0 ? 0.0 : travelPoints
        self.fadeDurationMs = fadeDurationMs == 0.0 ? 0.0 : fadeDurationMs
        self.brightness = brightness == 0.0 ? 0.0 : brightness
    }
}

public final class SeleniteSwapSparkPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.seleniteSwapSparkPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = SeleniteSwapSparkPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> SeleniteSwapSparkSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(SeleniteSwapSparkSettings.self, from: data) else {
            return SeleniteSwapSparkSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: SeleniteSwapSparkSettings) -> Result<Void, SeleniteSwapSparkError> {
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
