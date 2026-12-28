import Foundation

public enum WulfeniteScoreDriftStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case float
    case glide
    case rise
}

public enum WulfeniteScoreDriftError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct WulfeniteScoreDriftSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.62
    public static let minDurationSeconds: Double = 0.16
    public static let maxDurationSeconds: Double = 2.2

    public static let defaultDistancePoints: Double = 28.0
    public static let minDistancePoints: Double = 4.0
    public static let maxDistancePoints: Double = 72.0

    public static let defaultOpacity: Double = 0.84
    public static let minOpacity: Double = 0.15
    public static let maxOpacity: Double = 1.0

    public static let defaultMinScoreGain: Int = 8
    public static let minAllowedScoreGain: Int = 2
    public static let maxAllowedScoreGain: Int = 4096

    public var isEnabled: Bool
    public var style: WulfeniteScoreDriftStyle
    public var durationSeconds: Double
    public var distancePoints: Double
    public var opacity: Double
    public var minScoreGain: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: WulfeniteScoreDriftStyle = .float,
        durationSeconds: Double = Self.defaultDurationSeconds,
        distancePoints: Double = Self.defaultDistancePoints,
        opacity: Double = Self.defaultOpacity,
        minScoreGain: Int = Self.defaultMinScoreGain,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.distancePoints = Self.clampDistancePoints(distancePoints)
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

    public static func clampDistancePoints(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxDistancePoints }
            if value == -.infinity { return minDistancePoints }
            return defaultDistancePoints
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minDistancePoints), maxDistancePoints)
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

    public func normalized() -> WulfeniteScoreDriftSettings {
        WulfeniteScoreDriftSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            distancePoints: distancePoints,
            opacity: opacity,
            minScoreGain: minScoreGain,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedDrift(
        scoreGain: Int,
        distanceScale: Double,
        isReduceMotionEnabled: Bool
    ) -> WulfeniteScoreDriftPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, scoreGain >= clamped.minScoreGain else {
            return WulfeniteScoreDriftPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                distancePoints: 0.0,
                opacity: 0.0
            )
        }

        let safeScale: Double
        if distanceScale.isFinite {
            let bounded = min(max(distanceScale, 0.5), 2.0)
            safeScale = bounded == 0.0 ? 0.5 : bounded
        } else if distanceScale == .infinity {
            safeScale = 2.0
        } else {
            safeScale = 1.0
        }

        let resolvedDistance = Self.clampDistancePoints(clamped.distancePoints * safeScale)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return WulfeniteScoreDriftPlan(
                isVisible: true,
                style: .float,
                durationSeconds: 0.0,
                distancePoints: clamped.distancePoints,
                opacity: clamped.opacity
            )
        }

        return WulfeniteScoreDriftPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            distancePoints: resolvedDistance,
            opacity: clamped.opacity
        )
    }
}

public struct WulfeniteScoreDriftPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: WulfeniteScoreDriftStyle
    public let durationSeconds: Double
    public let distancePoints: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: WulfeniteScoreDriftStyle,
        durationSeconds: Double,
        distancePoints: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.distancePoints = distancePoints == 0.0 ? 0.0 : distancePoints
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class WulfeniteScoreDriftPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.wulfeniteScoreDriftPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = WulfeniteScoreDriftPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> WulfeniteScoreDriftSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(WulfeniteScoreDriftSettings.self, from: data) else {
            return WulfeniteScoreDriftSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: WulfeniteScoreDriftSettings) -> Result<Void, WulfeniteScoreDriftError> {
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
