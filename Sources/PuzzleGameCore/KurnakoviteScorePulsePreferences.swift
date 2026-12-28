import Foundation

public enum KurnakoviteScorePulseStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case tap
    case swell
    case beam
}

public enum KurnakoviteScorePulseError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct KurnakoviteScorePulseSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.44
    public static let minDurationSeconds: Double = 0.1
    public static let maxDurationSeconds: Double = 1.6

    public static let defaultScalePeak: Double = 1.18
    public static let minScalePeak: Double = 1.0
    public static let maxScalePeak: Double = 1.6

    public static let defaultOpacity: Double = 0.84
    public static let minOpacity: Double = 0.15
    public static let maxOpacity: Double = 1.0

    public static let defaultMinScoreGain: Int = 8
    public static let minAllowedScoreGain: Int = 2
    public static let maxAllowedScoreGain: Int = 4096

    public var isEnabled: Bool
    public var style: KurnakoviteScorePulseStyle
    public var durationSeconds: Double
    public var scalePeak: Double
    public var opacity: Double
    public var minScoreGain: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: KurnakoviteScorePulseStyle = .tap,
        durationSeconds: Double = Self.defaultDurationSeconds,
        scalePeak: Double = Self.defaultScalePeak,
        opacity: Double = Self.defaultOpacity,
        minScoreGain: Int = Self.defaultMinScoreGain,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.scalePeak = Self.clampScalePeak(scalePeak)
        self.opacity = Self.clampOpacity(opacity)
        self.minScoreGain = Self.clampMinScoreGain(minScoreGain)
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

    public static func clampScalePeak(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxScalePeak }
            if value == -.infinity { return minScalePeak }
            return defaultScalePeak
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minScalePeak), maxScalePeak)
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

    public static func clampMinScoreGain(_ value: Int) -> Int {
        min(max(value, minAllowedScoreGain), maxAllowedScoreGain)
    }

    public func normalized() -> KurnakoviteScorePulseSettings {
        KurnakoviteScorePulseSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            scalePeak: scalePeak,
            opacity: opacity,
            minScoreGain: minScoreGain,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedPulse(
        scoreGain: Int,
        scaleMultiplier: Double,
        isReduceMotionEnabled: Bool
    ) -> KurnakoviteScorePulsePlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, scoreGain >= clamped.minScoreGain else {
            return KurnakoviteScorePulsePlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                scalePeak: 1.0,
                opacity: 0.0
            )
        }

        let safeMultiplier: Double
        if scaleMultiplier.isFinite {
            let bounded = min(max(scaleMultiplier, 0.5), 1.5)
            safeMultiplier = bounded == 0.0 ? 0.5 : bounded
        } else if scaleMultiplier == .infinity {
            safeMultiplier = 1.5
        } else {
            safeMultiplier = 1.0
        }

        let resolvedScale = Self.clampScalePeak(1.0 + (clamped.scalePeak - 1.0) * safeMultiplier)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return KurnakoviteScorePulsePlan(
                isVisible: true,
                style: .tap,
                durationSeconds: 0.0,
                scalePeak: 1.0,
                opacity: clamped.opacity
            )
        }

        return KurnakoviteScorePulsePlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            scalePeak: resolvedScale,
            opacity: clamped.opacity
        )
    }
}

public struct KurnakoviteScorePulsePlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: KurnakoviteScorePulseStyle
    public let durationSeconds: Double
    public let scalePeak: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: KurnakoviteScorePulseStyle,
        durationSeconds: Double,
        scalePeak: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.scalePeak = scalePeak == 0.0 ? 0.0 : scalePeak
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class KurnakoviteScorePulsePreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.kurnakoviteScorePulsePreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = KurnakoviteScorePulsePreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> KurnakoviteScorePulseSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(KurnakoviteScorePulseSettings.self, from: data) else {
            return KurnakoviteScorePulseSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: KurnakoviteScorePulseSettings) -> Result<Void, KurnakoviteScorePulseError> {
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
