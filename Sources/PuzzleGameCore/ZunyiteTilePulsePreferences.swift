import Foundation

public enum ZunyiteTilePulseStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case steady
    case halo
    case surge
}

public enum ZunyiteTilePulseError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct ZunyiteTilePulseSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.36
    public static let minDurationSeconds: Double = 0.08
    public static let maxDurationSeconds: Double = 1.6

    public static let defaultScaleBoost: Double = 1.1
    public static let minScaleBoost: Double = 1.0
    public static let maxScaleBoost: Double = 1.5

    public static let defaultOpacity: Double = 0.86
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinTileTier: Int = 1
    public static let minAllowedTileTier: Int = 1
    public static let maxAllowedTileTier: Int = 12

    public var isEnabled: Bool
    public var style: ZunyiteTilePulseStyle
    public var durationSeconds: Double
    public var scaleBoost: Double
    public var opacity: Double
    public var minTileTier: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: ZunyiteTilePulseStyle = .steady,
        durationSeconds: Double = Self.defaultDurationSeconds,
        scaleBoost: Double = Self.defaultScaleBoost,
        opacity: Double = Self.defaultOpacity,
        minTileTier: Int = Self.defaultMinTileTier,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.scaleBoost = Self.clampScaleBoost(scaleBoost)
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

    public static func clampMinTileTier(_ value: Int) -> Int {
        min(max(value, minAllowedTileTier), maxAllowedTileTier)
    }

    public func normalized() -> ZunyiteTilePulseSettings {
        ZunyiteTilePulseSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            scaleBoost: scaleBoost,
            opacity: opacity,
            minTileTier: minTileTier,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedPulse(
        tileTier: Int,
        pulseMultiplier: Double,
        isReduceMotionEnabled: Bool
    ) -> ZunyiteTilePulsePlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, tileTier >= clamped.minTileTier else {
            return ZunyiteTilePulsePlan(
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
            return ZunyiteTilePulsePlan(
                isVisible: true,
                style: .steady,
                durationSeconds: 0.0,
                scaleBoost: 1.0,
                opacity: clamped.opacity
            )
        }

        return ZunyiteTilePulsePlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            scaleBoost: resolvedScale,
            opacity: clamped.opacity
        )
    }
}

public struct ZunyiteTilePulsePlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: ZunyiteTilePulseStyle
    public let durationSeconds: Double
    public let scaleBoost: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: ZunyiteTilePulseStyle,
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

public final class ZunyiteTilePulsePreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.zunyiteTilePulsePreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = ZunyiteTilePulsePreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> ZunyiteTilePulseSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(ZunyiteTilePulseSettings.self, from: data) else {
            return ZunyiteTilePulseSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: ZunyiteTilePulseSettings) -> Result<Void, ZunyiteTilePulseError> {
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
