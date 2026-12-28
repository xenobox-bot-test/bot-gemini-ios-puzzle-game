import Foundation

public enum AdamiteScoreRippleStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case delicate
    case ring
    case cascade
}

public enum AdamiteScoreRippleError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct AdamiteScoreRippleSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.48
    public static let minDurationSeconds: Double = 0.1
    public static let maxDurationSeconds: Double = 1.9

    public static let defaultRippleRadius: Double = 22.0
    public static let minRippleRadius: Double = 0.0
    public static let maxRippleRadius: Double = 80.0

    public static let defaultOpacity: Double = 0.76
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinScoreDelta: Int = 50
    public static let minAllowedScoreDelta: Int = 10
    public static let maxAllowedScoreDelta: Int = 1000

    public var isEnabled: Bool
    public var style: AdamiteScoreRippleStyle
    public var durationSeconds: Double
    public var rippleRadius: Double
    public var opacity: Double
    public var minScoreDelta: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: AdamiteScoreRippleStyle = .delicate,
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

    public func normalized() -> AdamiteScoreRippleSettings {
        AdamiteScoreRippleSettings(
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
        radiusScale: Double,
        isReduceMotionEnabled: Bool
    ) -> AdamiteScoreRipplePlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, scoreDelta >= clamped.minScoreDelta else {
            return AdamiteScoreRipplePlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                rippleRadius: 0.0,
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

        let resolvedRadius = Self.clampRippleRadius(clamped.rippleRadius * safeScale)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return AdamiteScoreRipplePlan(
                isVisible: true,
                style: .delicate,
                durationSeconds: 0.0,
                rippleRadius: 0.0,
                opacity: clamped.opacity
            )
        }

        return AdamiteScoreRipplePlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            rippleRadius: resolvedRadius,
            opacity: clamped.opacity
        )
    }
}

public struct AdamiteScoreRipplePlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: AdamiteScoreRippleStyle
    public let durationSeconds: Double
    public let rippleRadius: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: AdamiteScoreRippleStyle,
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

public final class AdamiteScoreRipplePreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.adamiteScoreRipplePreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = AdamiteScoreRipplePreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> AdamiteScoreRippleSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(AdamiteScoreRippleSettings.self, from: data) else {
            return AdamiteScoreRippleSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: AdamiteScoreRippleSettings) -> Result<Void, AdamiteScoreRippleError> {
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
