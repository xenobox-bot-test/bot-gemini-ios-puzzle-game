import Foundation

public enum TourmalineScoreWaveStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case ripple
    case prism
    case surge
}

public enum TourmalineScoreWaveError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct TourmalineScoreWaveSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.68
    public static let minDurationSeconds: Double = 0.14
    public static let maxDurationSeconds: Double = 2.6

    public static let defaultAmplitudePoints: Double = 10.0
    public static let minAmplitudePoints: Double = 0.0
    public static let maxAmplitudePoints: Double = 36.0

    public static let defaultOpacity: Double = 0.85
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinScoreDelta: Int = 50
    public static let minAllowedScoreDelta: Int = 10
    public static let maxAllowedScoreDelta: Int = 2000

    public var isEnabled: Bool
    public var style: TourmalineScoreWaveStyle
    public var durationSeconds: Double
    public var amplitudePoints: Double
    public var opacity: Double
    public var minScoreDelta: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: TourmalineScoreWaveStyle = .ripple,
        durationSeconds: Double = Self.defaultDurationSeconds,
        amplitudePoints: Double = Self.defaultAmplitudePoints,
        opacity: Double = Self.defaultOpacity,
        minScoreDelta: Int = Self.defaultMinScoreDelta,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.amplitudePoints = Self.clampAmplitudePoints(amplitudePoints)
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

    public static func clampAmplitudePoints(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxAmplitudePoints }
            if value == -.infinity { return minAmplitudePoints }
            return defaultAmplitudePoints
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minAmplitudePoints), maxAmplitudePoints)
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

    public func normalized() -> TourmalineScoreWaveSettings {
        TourmalineScoreWaveSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            amplitudePoints: amplitudePoints,
            opacity: opacity,
            minScoreDelta: minScoreDelta,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedWave(
        scoreDelta: Int,
        amplitudeScale: Double,
        isReduceMotionEnabled: Bool
    ) -> TourmalineScoreWavePlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, scoreDelta >= clamped.minScoreDelta else {
            return TourmalineScoreWavePlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                amplitudePoints: 0.0,
                opacity: 0.0
            )
        }

        let safeScale: Double
        if amplitudeScale.isFinite {
            let bounded = min(max(amplitudeScale, 0.5), 2.0)
            safeScale = bounded == 0.0 ? 0.5 : bounded
        } else if amplitudeScale == .infinity {
            safeScale = 2.0
        } else {
            safeScale = 1.0
        }

        let resolvedAmplitude = Self.clampAmplitudePoints(clamped.amplitudePoints * safeScale)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return TourmalineScoreWavePlan(
                isVisible: true,
                style: .ripple,
                durationSeconds: 0.0,
                amplitudePoints: 0.0,
                opacity: clamped.opacity
            )
        }

        return TourmalineScoreWavePlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            amplitudePoints: resolvedAmplitude,
            opacity: clamped.opacity
        )
    }
}

public struct TourmalineScoreWavePlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: TourmalineScoreWaveStyle
    public let durationSeconds: Double
    public let amplitudePoints: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: TourmalineScoreWaveStyle,
        durationSeconds: Double,
        amplitudePoints: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.amplitudePoints = amplitudePoints == 0.0 ? 0.0 : amplitudePoints
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class TourmalineScoreWavePreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.tourmalineScoreWavePreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = TourmalineScoreWavePreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> TourmalineScoreWaveSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(TourmalineScoreWaveSettings.self, from: data) else {
            return TourmalineScoreWaveSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: TourmalineScoreWaveSettings) -> Result<Void, TourmalineScoreWaveError> {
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
