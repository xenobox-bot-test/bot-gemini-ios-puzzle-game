import Foundation

public enum WitheriteBoardGlowStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case ambient
    case halo
    case radiant
}

public enum WitheriteBoardGlowError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct WitheriteBoardGlowSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.65
    public static let minDurationSeconds: Double = 0.15
    public static let maxDurationSeconds: Double = 2.4

    public static let defaultBlurRadius: Double = 14.0
    public static let minBlurRadius: Double = 0.0
    public static let maxBlurRadius: Double = 40.0

    public static let defaultOpacity: Double = 0.62
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinComboCount: Int = 2
    public static let minAllowedComboCount: Int = 1
    public static let maxAllowedComboCount: Int = 20

    public var isEnabled: Bool
    public var style: WitheriteBoardGlowStyle
    public var durationSeconds: Double
    public var blurRadius: Double
    public var opacity: Double
    public var minComboCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: WitheriteBoardGlowStyle = .ambient,
        durationSeconds: Double = Self.defaultDurationSeconds,
        blurRadius: Double = Self.defaultBlurRadius,
        opacity: Double = Self.defaultOpacity,
        minComboCount: Int = Self.defaultMinComboCount,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.blurRadius = Self.clampBlurRadius(blurRadius)
        self.opacity = Self.clampOpacity(opacity)
        self.minComboCount = Self.clampMinComboCount(minComboCount)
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

    public static func clampBlurRadius(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxBlurRadius }
            if value == -.infinity { return minBlurRadius }
            return defaultBlurRadius
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minBlurRadius), maxBlurRadius)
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

    public static func clampMinComboCount(_ value: Int) -> Int {
        min(max(value, minAllowedComboCount), maxAllowedComboCount)
    }

    public func normalized() -> WitheriteBoardGlowSettings {
        WitheriteBoardGlowSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            blurRadius: blurRadius,
            opacity: opacity,
            minComboCount: minComboCount,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedGlow(
        comboCount: Int,
        radiusScale: Double,
        isReduceMotionEnabled: Bool
    ) -> WitheriteBoardGlowPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, comboCount >= clamped.minComboCount else {
            return WitheriteBoardGlowPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                blurRadius: 0.0,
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

        let resolvedBlurRadius = Self.clampBlurRadius(clamped.blurRadius * safeScale)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return WitheriteBoardGlowPlan(
                isVisible: true,
                style: .ambient,
                durationSeconds: 0.0,
                blurRadius: 0.0,
                opacity: clamped.opacity
            )
        }

        return WitheriteBoardGlowPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            blurRadius: resolvedBlurRadius,
            opacity: clamped.opacity
        )
    }
}

public struct WitheriteBoardGlowPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: WitheriteBoardGlowStyle
    public let durationSeconds: Double
    public let blurRadius: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: WitheriteBoardGlowStyle,
        durationSeconds: Double,
        blurRadius: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.blurRadius = blurRadius == 0.0 ? 0.0 : blurRadius
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class WitheriteBoardGlowPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.witheriteBoardGlowPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = WitheriteBoardGlowPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> WitheriteBoardGlowSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(WitheriteBoardGlowSettings.self, from: data) else {
            return WitheriteBoardGlowSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: WitheriteBoardGlowSettings) -> Result<Void, WitheriteBoardGlowError> {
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
