import Foundation

public enum AndalusiteScorePulseStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case bronze
    case flare
    case echo
}

public enum AndalusiteScorePulseError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct AndalusiteScorePulseSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.46
    public static let minDurationSeconds: Double = 0.1
    public static let maxDurationSeconds: Double = 2.0

    public static let defaultScaleBoost: Double = 0.18
    public static let minScaleBoost: Double = 0.0
    public static let maxScaleBoost: Double = 0.6

    public static let defaultOpacity: Double = 0.84
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinScoreGain: Int = 50
    public static let minAllowedScoreGain: Int = 10
    public static let maxAllowedScoreGain: Int = 5000

    public var isEnabled: Bool
    public var style: AndalusiteScorePulseStyle
    public var durationSeconds: Double
    public var scaleBoost: Double
    public var opacity: Double
    public var minScoreGain: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: AndalusiteScorePulseStyle = .bronze,
        durationSeconds: Double = Self.defaultDurationSeconds,
        scaleBoost: Double = Self.defaultScaleBoost,
        opacity: Double = Self.defaultOpacity,
        minScoreGain: Int = Self.defaultMinScoreGain,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.scaleBoost = Self.clampScaleBoost(scaleBoost)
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

    public static func clampMinScoreGain(_ value: Int) -> Int {
        min(max(value, minAllowedScoreGain), maxAllowedScoreGain)
    }

    public func normalized() -> AndalusiteScorePulseSettings {
        AndalusiteScorePulseSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            scaleBoost: scaleBoost,
            opacity: opacity,
            minScoreGain: minScoreGain,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedPulse(
        scoreGain: Int,
        boostScale: Double,
        isReduceMotionEnabled: Bool
    ) -> AndalusiteScorePulsePlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, scoreGain >= clamped.minScoreGain else {
            return AndalusiteScorePulsePlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                scaleBoost: 0.0,
                opacity: 0.0
            )
        }

        let safeScale: Double
        if boostScale.isFinite {
            let bounded = min(max(boostScale, 0.5), 2.0)
            safeScale = bounded == 0.0 ? 0.5 : bounded
        } else if boostScale == .infinity {
            safeScale = 2.0
        } else {
            safeScale = 1.0
        }

        let resolvedBoost = Self.clampScaleBoost(clamped.scaleBoost * safeScale)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return AndalusiteScorePulsePlan(
                isVisible: true,
                style: .bronze,
                durationSeconds: 0.0,
                scaleBoost: 0.0,
                opacity: clamped.opacity
            )
        }

        return AndalusiteScorePulsePlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            scaleBoost: resolvedBoost,
            opacity: clamped.opacity
        )
    }
}

public struct AndalusiteScorePulsePlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: AndalusiteScorePulseStyle
    public let durationSeconds: Double
    public let scaleBoost: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: AndalusiteScorePulseStyle,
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

public final class AndalusiteScorePulsePreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.andalusiteScorePulsePreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = AndalusiteScorePulsePreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> AndalusiteScorePulseSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(AndalusiteScorePulseSettings.self, from: data) else {
            return AndalusiteScorePulseSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: AndalusiteScorePulseSettings) -> Result<Void, AndalusiteScorePulseError> {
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
