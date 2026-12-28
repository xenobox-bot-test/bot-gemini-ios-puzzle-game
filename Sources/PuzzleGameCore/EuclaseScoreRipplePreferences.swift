import Foundation

public enum EuclaseScoreRippleStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case soft
    case ring
    case cascade
}

public enum EuclaseScoreRippleError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct EuclaseScoreRippleSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.62
    public static let minDurationSeconds: Double = 0.12
    public static let maxDurationSeconds: Double = 2.8

    public static let defaultRippleRadius: Double = 18.0
    public static let minRippleRadius: Double = 4.0
    public static let maxRippleRadius: Double = 64.0

    public static let defaultOpacity: Double = 0.72
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinScoreDelta: Int = 50
    public static let minAllowedScoreDelta: Int = 10
    public static let maxAllowedScoreDelta: Int = 5000

    public var isEnabled: Bool
    public var style: EuclaseScoreRippleStyle
    public var durationSeconds: Double
    public var rippleRadius: Double
    public var opacity: Double
    public var minScoreDelta: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: EuclaseScoreRippleStyle = .soft,
        durationSeconds: Double = Self.defaultDurationSeconds,
        rippleRadius: Double = Self.defaultRippleRadius,
        opacity: Double = Self.defaultOpacity,
        minScoreDelta: Int = Self.defaultMinScoreDelta,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.rippleRadius = Self.clampRippleRadius(rippleRadius)
        self.opacity = Self.clampOpacity(opacity)
        self.minScoreDelta = Self.clampMinScoreDelta(minScoreDelta)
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

    public static func clampRippleRadius(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxRippleRadius }
            if value == -.infinity { return minRippleRadius }
            return defaultRippleRadius
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minRippleRadius), maxRippleRadius)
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

    public static func clampMinScoreDelta(_ value: Int) -> Int {
        min(max(value, minAllowedScoreDelta), maxAllowedScoreDelta)
    }

    public func normalized() -> EuclaseScoreRippleSettings {
        EuclaseScoreRippleSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            rippleRadius: rippleRadius,
            opacity: opacity,
            minScoreDelta: minScoreDelta,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedRipple(
        scoreDelta: Int,
        scaleMultiplier: Double,
        isReduceMotionEnabled: Bool
    ) -> EuclaseScoreRipplePlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, scoreDelta >= clamped.minScoreDelta else {
            return EuclaseScoreRipplePlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                rippleRadius: 0.0,
                opacity: 0.0
            )
        }

        let safeMultiplier: Double
        if scaleMultiplier.isFinite {
            let normalizedMultiplier = scaleMultiplier == 0.0 ? 0.0 : scaleMultiplier
            safeMultiplier = min(max(normalizedMultiplier, 0.5), 2.0)
        } else if scaleMultiplier == .infinity {
            safeMultiplier = 2.0
        } else if scaleMultiplier == -.infinity {
            safeMultiplier = 0.5
        } else {
            safeMultiplier = 1.0
        }

        let resolvedRadius = Self.clampRippleRadius(clamped.rippleRadius * safeMultiplier)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return EuclaseScoreRipplePlan(
                isVisible: true,
                style: .soft,
                durationSeconds: 0.0,
                rippleRadius: clamped.rippleRadius,
                opacity: clamped.opacity
            )
        }

        return EuclaseScoreRipplePlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            rippleRadius: resolvedRadius,
            opacity: clamped.opacity
        )
    }
}

public struct EuclaseScoreRipplePlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: EuclaseScoreRippleStyle
    public let durationSeconds: Double
    public let rippleRadius: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: EuclaseScoreRippleStyle,
        durationSeconds: Double,
        rippleRadius: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.rippleRadius = rippleRadius == 0.0 ? 0.0 : rippleRadius
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class EuclaseScoreRipplePreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.euclaseScoreRipplePreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = EuclaseScoreRipplePreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> EuclaseScoreRippleSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(EuclaseScoreRippleSettings.self, from: data) else {
            return EuclaseScoreRippleSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: EuclaseScoreRippleSettings) -> Result<Void, EuclaseScoreRippleError> {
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
