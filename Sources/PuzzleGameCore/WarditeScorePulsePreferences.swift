import Foundation

public enum WarditeScorePulseStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case steady
    case doubleBeat
    case crisp
}

public enum WarditeScorePulseError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct WarditeScorePulseSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.42
    public static let minDurationSeconds: Double = 0.1
    public static let maxDurationSeconds: Double = 1.6

    public static let defaultScaleBoost: Double = 1.12
    public static let minScaleBoost: Double = 1.0
    public static let maxScaleBoost: Double = 1.5

    public static let defaultOpacity: Double = 0.84
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinScoreDelta: Int = 50
    public static let minAllowedScoreDelta: Int = 10
    public static let maxAllowedScoreDelta: Int = 1000

    public var isEnabled: Bool
    public var style: WarditeScorePulseStyle
    public var durationSeconds: Double
    public var scaleBoost: Double
    public var opacity: Double
    public var minScoreDelta: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: WarditeScorePulseStyle = .steady,
        durationSeconds: Double = Self.defaultDurationSeconds,
        scaleBoost: Double = Self.defaultScaleBoost,
        opacity: Double = Self.defaultOpacity,
        minScoreDelta: Int = Self.defaultMinScoreDelta,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.scaleBoost = Self.clampScaleBoost(scaleBoost)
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

    public static func clampScaleBoost(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxScaleBoost }
            if value == -.infinity { return minScaleBoost }
            return defaultScaleBoost
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minScaleBoost), maxScaleBoost)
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

    public func normalized() -> WarditeScorePulseSettings {
        WarditeScorePulseSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            scaleBoost: scaleBoost,
            opacity: opacity,
            minScoreDelta: minScoreDelta,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedPulse(
        scoreDelta: Int,
        pulseMultiplier: Double,
        isReduceMotionEnabled: Bool
    ) -> WarditeScorePulsePlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, scoreDelta >= clamped.minScoreDelta else {
            return WarditeScorePulsePlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                scaleBoost: 1.0,
                opacity: 0.0
            )
        }

        let safeMultiplier: Double
        if pulseMultiplier.isFinite {
            let bounded = min(max(pulseMultiplier, 0.5), 2.0)
            safeMultiplier = bounded == 0.0 ? 0.5 : bounded
        } else if pulseMultiplier == .infinity {
            safeMultiplier = 2.0
        } else {
            safeMultiplier = 1.0
        }

        let delta = clamped.scaleBoost - 1.0
        let resolvedScale = Self.clampScaleBoost(1.0 + (delta * safeMultiplier))

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return WarditeScorePulsePlan(
                isVisible: true,
                style: .steady,
                durationSeconds: 0.0,
                scaleBoost: 1.0,
                opacity: clamped.opacity
            )
        }

        return WarditeScorePulsePlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            scaleBoost: resolvedScale,
            opacity: clamped.opacity
        )
    }
}

public struct WarditeScorePulsePlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: WarditeScorePulseStyle
    public let durationSeconds: Double
    public let scaleBoost: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: WarditeScorePulseStyle,
        durationSeconds: Double,
        scaleBoost: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.scaleBoost = scaleBoost == 0.0 ? 0.0 : scaleBoost
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class WarditeScorePulsePreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.warditeScorePulsePreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = WarditeScorePulsePreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> WarditeScorePulseSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(WarditeScorePulseSettings.self, from: data) else {
            return WarditeScorePulseSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: WarditeScorePulseSettings) -> Result<Void, WarditeScorePulseError> {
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
