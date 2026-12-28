import Foundation

public enum RiebeckiteDropShadowStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case soft
    case crisp
    case deep
}

public enum RiebeckiteDropShadowError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct RiebeckiteDropShadowSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.4
    public static let minDurationSeconds: Double = 0.08
    public static let maxDurationSeconds: Double = 2.0

    public static let defaultShadowRadius: Double = 8.0
    public static let minShadowRadius: Double = 1.0
    public static let maxShadowRadius: Double = 28.0

    public static let defaultOpacity: Double = 0.45
    public static let minOpacity: Double = 0.05
    public static let maxOpacity: Double = 1.0

    public static let defaultMinElevationTier: Int = 1
    public static let minAllowedElevationTier: Int = 1
    public static let maxAllowedElevationTier: Int = 10

    public var isEnabled: Bool
    public var style: RiebeckiteDropShadowStyle
    public var durationSeconds: Double
    public var shadowRadius: Double
    public var opacity: Double
    public var minElevationTier: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: RiebeckiteDropShadowStyle = .soft,
        durationSeconds: Double = Self.defaultDurationSeconds,
        shadowRadius: Double = Self.defaultShadowRadius,
        opacity: Double = Self.defaultOpacity,
        minElevationTier: Int = Self.defaultMinElevationTier,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.shadowRadius = Self.clampShadowRadius(shadowRadius)
        self.opacity = Self.clampOpacity(opacity)
        self.minElevationTier = Self.clampMinElevationTier(minElevationTier)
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

    public static func clampShadowRadius(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxShadowRadius }
            if value == -.infinity { return minShadowRadius }
            return defaultShadowRadius
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minShadowRadius), maxShadowRadius)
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

    public static func clampMinElevationTier(_ value: Int) -> Int {
        min(max(value, minAllowedElevationTier), maxAllowedElevationTier)
    }

    public func normalized() -> RiebeckiteDropShadowSettings {
        RiebeckiteDropShadowSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            shadowRadius: shadowRadius,
            opacity: opacity,
            minElevationTier: minElevationTier,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedShadow(
        elevationTier: Int,
        radiusScale: Double,
        isReduceMotionEnabled: Bool
    ) -> RiebeckiteDropShadowPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, elevationTier >= clamped.minElevationTier else {
            return RiebeckiteDropShadowPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                shadowRadius: 0.0,
                opacity: 0.0
            )
        }

        let safeScale: Double
        if radiusScale.isFinite {
            let normalizedScale = radiusScale == 0.0 ? 0.0 : radiusScale
            safeScale = min(max(normalizedScale, 0.5), 2.0)
        } else if radiusScale == .infinity {
            safeScale = 2.0
        } else if radiusScale == -.infinity {
            safeScale = 0.5
        } else {
            safeScale = 1.0
        }

        let resolvedRadius = Self.clampShadowRadius(clamped.shadowRadius * safeScale)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return RiebeckiteDropShadowPlan(
                isVisible: true,
                style: .soft,
                durationSeconds: 0.0,
                shadowRadius: clamped.shadowRadius,
                opacity: clamped.opacity
            )
        }

        return RiebeckiteDropShadowPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            shadowRadius: resolvedRadius,
            opacity: clamped.opacity
        )
    }
}

public struct RiebeckiteDropShadowPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: RiebeckiteDropShadowStyle
    public let durationSeconds: Double
    public let shadowRadius: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: RiebeckiteDropShadowStyle,
        durationSeconds: Double,
        shadowRadius: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.shadowRadius = shadowRadius == 0.0 ? 0.0 : shadowRadius
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class RiebeckiteDropShadowPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.riebeckiteDropShadowPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = RiebeckiteDropShadowPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> RiebeckiteDropShadowSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(RiebeckiteDropShadowSettings.self, from: data) else {
            return RiebeckiteDropShadowSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: RiebeckiteDropShadowSettings) -> Result<Void, RiebeckiteDropShadowError> {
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
