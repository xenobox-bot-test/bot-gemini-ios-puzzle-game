import Foundation

public enum HauyneTileSparkStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case cobalt
    case star
    case prism
}

public enum HauyneTileSparkError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct HauyneTileSparkSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.38
    public static let minDurationSeconds: Double = 0.08
    public static let maxDurationSeconds: Double = 1.6

    public static let defaultSparkIntensity: Double = 0.65
    public static let minSparkIntensity: Double = 0.0
    public static let maxSparkIntensity: Double = 1.0

    public static let defaultOpacity: Double = 0.8
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinTileTier: Int = 2
    public static let minAllowedTileTier: Int = 1
    public static let maxAllowedTileTier: Int = 10

    public var isEnabled: Bool
    public var style: HauyneTileSparkStyle
    public var durationSeconds: Double
    public var sparkIntensity: Double
    public var opacity: Double
    public var minTileTier: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: HauyneTileSparkStyle = .cobalt,
        durationSeconds: Double = Self.defaultDurationSeconds,
        sparkIntensity: Double = Self.defaultSparkIntensity,
        opacity: Double = Self.defaultOpacity,
        minTileTier: Int = Self.defaultMinTileTier,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.sparkIntensity = Self.clampSparkIntensity(sparkIntensity)
        self.opacity = Self.clampOpacity(opacity)
        self.minTileTier = Self.clampMinTileTier(minTileTier)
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

    public static func clampSparkIntensity(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxSparkIntensity }
            if value == -.infinity { return minSparkIntensity }
            return defaultSparkIntensity
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minSparkIntensity), maxSparkIntensity)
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

    public static func clampMinTileTier(_ value: Int) -> Int {
        min(max(value, minAllowedTileTier), maxAllowedTileTier)
    }

    public func normalized() -> HauyneTileSparkSettings {
        HauyneTileSparkSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            sparkIntensity: sparkIntensity,
            opacity: opacity,
            minTileTier: minTileTier,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedSpark(
        tileTier: Int,
        intensityScale: Double,
        isReduceMotionEnabled: Bool
    ) -> HauyneTileSparkPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, tileTier >= clamped.minTileTier else {
            return HauyneTileSparkPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                sparkIntensity: 0.0,
                opacity: 0.0
            )
        }

        let safeScale: Double
        if intensityScale.isFinite {
            let bounded = min(max(intensityScale, 0.5), 2.0)
            safeScale = bounded == 0.0 ? 0.5 : bounded
        } else if intensityScale == .infinity {
            safeScale = 2.0
        } else {
            safeScale = 1.0
        }

        let resolvedIntensity = Self.clampSparkIntensity(clamped.sparkIntensity * safeScale)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return HauyneTileSparkPlan(
                isVisible: true,
                style: .cobalt,
                durationSeconds: 0.0,
                sparkIntensity: 0.0,
                opacity: clamped.opacity
            )
        }

        return HauyneTileSparkPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            sparkIntensity: resolvedIntensity,
            opacity: clamped.opacity
        )
    }
}

public struct HauyneTileSparkPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: HauyneTileSparkStyle
    public let durationSeconds: Double
    public let sparkIntensity: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: HauyneTileSparkStyle,
        durationSeconds: Double,
        sparkIntensity: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.sparkIntensity = sparkIntensity == 0.0 ? 0.0 : sparkIntensity
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class HauyneTileSparkPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.hauyneTileSparkPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = HauyneTileSparkPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> HauyneTileSparkSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(HauyneTileSparkSettings.self, from: data) else {
            return HauyneTileSparkSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: HauyneTileSparkSettings) -> Result<Void, HauyneTileSparkError> {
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
