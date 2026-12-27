import Foundation

public enum ScapoliteScorePopStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case bump
    case spring
    case flare
}

public enum ScapoliteScorePopError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct ScapoliteScorePopSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.38
    public static let minDurationSeconds: Double = 0.08
    public static let maxDurationSeconds: Double = 1.4

    public static let defaultScalePeak: Double = 1.24
    public static let minScalePeak: Double = 1.0
    public static let maxScalePeak: Double = 1.8

    public static let defaultOpacity: Double = 0.88
    public static let minOpacity: Double = 0.2
    public static let maxOpacity: Double = 1.0

    public static let defaultMinScoreDelta: Int = 8
    public static let minAllowedScoreDelta: Int = 2
    public static let maxAllowedScoreDelta: Int = 4096

    public var isEnabled: Bool
    public var style: ScapoliteScorePopStyle
    public var durationSeconds: Double
    public var scalePeak: Double
    public var opacity: Double
    public var minScoreDelta: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: ScapoliteScorePopStyle = .bump,
        durationSeconds: Double = Self.defaultDurationSeconds,
        scalePeak: Double = Self.defaultScalePeak,
        opacity: Double = Self.defaultOpacity,
        minScoreDelta: Int = Self.defaultMinScoreDelta,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.scalePeak = Self.clampScalePeak(scalePeak)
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

    public static func clampMinScoreDelta(_ value: Int) -> Int {
        min(max(value, minAllowedScoreDelta), maxAllowedScoreDelta)
    }

    public func normalized() -> ScapoliteScorePopSettings {
        ScapoliteScorePopSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            scalePeak: scalePeak,
            opacity: opacity,
            minScoreDelta: minScoreDelta,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedPop(
        scoreDelta: Int,
        scaleMultiplier: Double,
        isReduceMotionEnabled: Bool
    ) -> ScapoliteScorePopPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, scoreDelta >= clamped.minScoreDelta else {
            return ScapoliteScorePopPlan(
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
            return ScapoliteScorePopPlan(
                isVisible: true,
                style: .bump,
                durationSeconds: 0.0,
                scalePeak: 1.0,
                opacity: clamped.opacity
            )
        }

        return ScapoliteScorePopPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            scalePeak: resolvedScale,
            opacity: clamped.opacity
        )
    }
}

public struct ScapoliteScorePopPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: ScapoliteScorePopStyle
    public let durationSeconds: Double
    public let scalePeak: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: ScapoliteScorePopStyle,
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

public final class ScapoliteScorePopPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.scapoliteScorePopPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = ScapoliteScorePopPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> ScapoliteScorePopSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(ScapoliteScorePopSettings.self, from: data) else {
            return ScapoliteScorePopSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: ScapoliteScorePopSettings) -> Result<Void, ScapoliteScorePopError> {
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
