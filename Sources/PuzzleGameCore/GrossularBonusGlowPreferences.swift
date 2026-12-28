import Foundation

public enum GrossularBonusGlowStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case honey
    case laurel
    case burst
}

public enum GrossularBonusGlowError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct GrossularBonusGlowSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.64
    public static let minDurationSeconds: Double = 0.12
    public static let maxDurationSeconds: Double = 2.4

    public static let defaultGlowRadius: Double = 14.0
    public static let minGlowRadius: Double = 0.0
    public static let maxGlowRadius: Double = 42.0

    public static let defaultOpacity: Double = 0.84
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinBonusValue: Int = 100
    public static let minAllowedBonusValue: Int = 10
    public static let maxAllowedBonusValue: Int = 5000

    public var isEnabled: Bool
    public var style: GrossularBonusGlowStyle
    public var durationSeconds: Double
    public var glowRadius: Double
    public var opacity: Double
    public var minBonusValue: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: GrossularBonusGlowStyle = .honey,
        durationSeconds: Double = Self.defaultDurationSeconds,
        glowRadius: Double = Self.defaultGlowRadius,
        opacity: Double = Self.defaultOpacity,
        minBonusValue: Int = Self.defaultMinBonusValue,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.glowRadius = Self.clampGlowRadius(glowRadius)
        self.opacity = Self.clampOpacity(opacity)
        self.minBonusValue = Self.clampMinBonusValue(minBonusValue)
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

    public static func clampGlowRadius(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxGlowRadius }
            if value == -.infinity { return minGlowRadius }
            return defaultGlowRadius
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minGlowRadius), maxGlowRadius)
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

    public static func clampMinBonusValue(_ value: Int) -> Int {
        min(max(value, minAllowedBonusValue), maxAllowedBonusValue)
    }

    public func normalized() -> GrossularBonusGlowSettings {
        GrossularBonusGlowSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            glowRadius: glowRadius,
            opacity: opacity,
            minBonusValue: minBonusValue,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedGlow(
        bonusValue: Int,
        radiusScale: Double,
        isReduceMotionEnabled: Bool
    ) -> GrossularBonusGlowPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, bonusValue >= clamped.minBonusValue else {
            return GrossularBonusGlowPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                glowRadius: 0.0,
                opacity: 0.0
            )
        }

        let safeScale: Double
        if radiusScale.isFinite {
            let bounded = min(max(radiusScale, 0.5), 2.0)
            safeScale = bounded == 0.0 ? 0.5 : bounded
        } else if radiusScale == .infinity {
            safeScale = 2.0
        } else {
            safeScale = 1.0
        }

        let resolvedRadius = Self.clampGlowRadius(clamped.glowRadius * safeScale)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return GrossularBonusGlowPlan(
                isVisible: true,
                style: .honey,
                durationSeconds: 0.0,
                glowRadius: 0.0,
                opacity: clamped.opacity
            )
        }

        return GrossularBonusGlowPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            glowRadius: resolvedRadius,
            opacity: clamped.opacity
        )
    }
}

public struct GrossularBonusGlowPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: GrossularBonusGlowStyle
    public let durationSeconds: Double
    public let glowRadius: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: GrossularBonusGlowStyle,
        durationSeconds: Double,
        glowRadius: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.glowRadius = glowRadius == 0.0 ? 0.0 : glowRadius
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class GrossularBonusGlowPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.grossularBonusGlowPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = GrossularBonusGlowPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> GrossularBonusGlowSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(GrossularBonusGlowSettings.self, from: data) else {
            return GrossularBonusGlowSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: GrossularBonusGlowSettings) -> Result<Void, GrossularBonusGlowError> {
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
