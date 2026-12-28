import Foundation

public enum ZaratiteHintPulseStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case steady
    case echo
    case vivid
}

public enum ZaratiteHintPulseError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct ZaratiteHintPulseSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.6
    public static let minDurationSeconds: Double = 0.14
    public static let maxDurationSeconds: Double = 2.2

    public static let defaultAmplitudeScale: Double = 1.08
    public static let minAmplitudeScale: Double = 1.0
    public static let maxAmplitudeScale: Double = 1.5

    public static let defaultOpacity: Double = 0.74
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinIdleSeconds: Int = 4
    public static let minAllowedIdleSeconds: Int = 1
    public static let maxAllowedIdleSeconds: Int = 30

    public var isEnabled: Bool
    public var style: ZaratiteHintPulseStyle
    public var durationSeconds: Double
    public var amplitudeScale: Double
    public var opacity: Double
    public var minIdleSeconds: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: ZaratiteHintPulseStyle = .steady,
        durationSeconds: Double = Self.defaultDurationSeconds,
        amplitudeScale: Double = Self.defaultAmplitudeScale,
        opacity: Double = Self.defaultOpacity,
        minIdleSeconds: Int = Self.defaultMinIdleSeconds,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.amplitudeScale = Self.clampAmplitudeScale(amplitudeScale)
        self.opacity = Self.clampOpacity(opacity)
        self.minIdleSeconds = Self.clampMinIdleSeconds(minIdleSeconds)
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

    public static func clampAmplitudeScale(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxAmplitudeScale }
            if value == -.infinity { return minAmplitudeScale }
            return defaultAmplitudeScale
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minAmplitudeScale), maxAmplitudeScale)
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

    public static func clampMinIdleSeconds(_ value: Int) -> Int {
        min(max(value, minAllowedIdleSeconds), maxAllowedIdleSeconds)
    }

    public func normalized() -> ZaratiteHintPulseSettings {
        ZaratiteHintPulseSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            amplitudeScale: amplitudeScale,
            opacity: opacity,
            minIdleSeconds: minIdleSeconds,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedPulse(
        idleSeconds: Int,
        pulseBoost: Double,
        isReduceMotionEnabled: Bool
    ) -> ZaratiteHintPulsePlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, idleSeconds >= clamped.minIdleSeconds else {
            return ZaratiteHintPulsePlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                amplitudeScale: 1.0,
                opacity: 0.0
            )
        }

        let safeBoost: Double
        if pulseBoost.isFinite {
            let bounded = min(max(pulseBoost, 0.5), 2.0)
            safeBoost = bounded == 0.0 ? 0.5 : bounded
        } else if pulseBoost == .infinity {
            safeBoost = 2.0
        } else {
            safeBoost = 1.0
        }

        let delta = clamped.amplitudeScale - 1.0
        let resolvedAmplitude = Self.clampAmplitudeScale(1.0 + (delta * safeBoost))

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return ZaratiteHintPulsePlan(
                isVisible: true,
                style: .steady,
                durationSeconds: 0.0,
                amplitudeScale: 1.0,
                opacity: clamped.opacity
            )
        }

        return ZaratiteHintPulsePlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            amplitudeScale: resolvedAmplitude,
            opacity: clamped.opacity
        )
    }
}

public struct ZaratiteHintPulsePlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: ZaratiteHintPulseStyle
    public let durationSeconds: Double
    public let amplitudeScale: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: ZaratiteHintPulseStyle,
        durationSeconds: Double,
        amplitudeScale: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.amplitudeScale = amplitudeScale == 0.0 ? 0.0 : amplitudeScale
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class ZaratiteHintPulsePreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.zaratiteHintPulsePreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = ZaratiteHintPulsePreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> ZaratiteHintPulseSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(ZaratiteHintPulseSettings.self, from: data) else {
            return ZaratiteHintPulseSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: ZaratiteHintPulseSettings) -> Result<Void, ZaratiteHintPulseError> {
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
