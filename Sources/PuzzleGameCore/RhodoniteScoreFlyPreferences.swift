import Foundation

public enum RhodoniteScoreFlyStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case floatUp
    case popAndRise
    case drift
}

public enum RhodoniteScoreFlyError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct RhodoniteScoreFlySettings: Codable, Sendable, Equatable {
    public static let defaultTravelPoints: Double = 36.0
    public static let minTravelPoints: Double = 8.0
    public static let maxTravelPoints: Double = 96.0

    public static let defaultDurationMs: Double = 540.0
    public static let minDurationMs: Double = 180.0
    public static let maxDurationMs: Double = 1200.0

    public static let defaultFontScale: Double = 1.0
    public static let minFontScale: Double = 0.75
    public static let maxFontScale: Double = 1.8

    public static let defaultMinScoreToShow: Int = 10
    public static let minAllowedScoreToShow: Int = 1
    public static let maxAllowedScoreToShow: Int = 500

    public var isEnabled: Bool
    public var style: RhodoniteScoreFlyStyle
    public var travelPoints: Double
    public var durationMs: Double
    public var fontScale: Double
    public var minScoreToShow: Int
    public var respectsReduceMotion: Bool
    public var emphasizesHighScore: Bool

    public init(
        isEnabled: Bool = true,
        style: RhodoniteScoreFlyStyle = .floatUp,
        travelPoints: Double = Self.defaultTravelPoints,
        durationMs: Double = Self.defaultDurationMs,
        fontScale: Double = Self.defaultFontScale,
        minScoreToShow: Int = Self.defaultMinScoreToShow,
        respectsReduceMotion: Bool = true,
        emphasizesHighScore: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.travelPoints = Self.clampTravelPoints(travelPoints)
        self.durationMs = Self.clampDurationMs(durationMs)
        self.fontScale = Self.clampFontScale(fontScale)
        self.minScoreToShow = Self.clampMinScoreToShow(minScoreToShow)
        self.respectsReduceMotion = respectsReduceMotion
        self.emphasizesHighScore = emphasizesHighScore
    }

    public static func clampTravelPoints(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxTravelPoints }
            if value == -.infinity { return minTravelPoints }
            return defaultTravelPoints
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minTravelPoints), maxTravelPoints)
    }

    public static func clampDurationMs(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxDurationMs }
            if value == -.infinity { return minDurationMs }
            return defaultDurationMs
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minDurationMs), maxDurationMs)
    }

    public static func clampFontScale(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxFontScale }
            if value == -.infinity { return minFontScale }
            return defaultFontScale
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minFontScale), maxFontScale)
    }

    public static func clampMinScoreToShow(_ value: Int) -> Int {
        min(max(value, minAllowedScoreToShow), maxAllowedScoreToShow)
    }

    public func normalized() -> RhodoniteScoreFlySettings {
        RhodoniteScoreFlySettings(
            isEnabled: isEnabled,
            style: style,
            travelPoints: travelPoints,
            durationMs: durationMs,
            fontScale: fontScale,
            minScoreToShow: minScoreToShow,
            respectsReduceMotion: respectsReduceMotion,
            emphasizesHighScore: emphasizesHighScore
        )
    }

    public func resolvedFlyPlan(
        scoreDelta: Int,
        emphasisMultiplier: Double,
        isReduceMotionEnabled: Bool
    ) -> RhodoniteScoreFlyPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, scoreDelta >= clamped.minScoreToShow else {
            return RhodoniteScoreFlyPlan(
                isVisible: false,
                style: .off,
                travelPoints: 0.0,
                durationMs: 0.0,
                fontScale: 0.0
            )
        }

        let safeMultiplier: Double
        if !clamped.emphasizesHighScore {
            safeMultiplier = 1.0
        } else if emphasisMultiplier.isFinite {
            let positive = min(max(emphasisMultiplier, 0.8), 1.6)
            safeMultiplier = positive == 0.0 ? 1.0 : positive
        } else if emphasisMultiplier == .infinity {
            safeMultiplier = 1.6
        } else {
            safeMultiplier = 1.0
        }

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return RhodoniteScoreFlyPlan(
                isVisible: true,
                style: .floatUp,
                travelPoints: Self.minTravelPoints,
                durationMs: min(clamped.durationMs, 360.0),
                fontScale: Self.clampFontScale(clamped.fontScale)
            )
        }

        let scoreBoost = scoreDelta >= 100 ? 1.15 : 1.0
        let resolvedTravel = Self.clampTravelPoints(clamped.travelPoints * safeMultiplier)
        let resolvedScale = Self.clampFontScale(clamped.fontScale * safeMultiplier * scoreBoost)

        return RhodoniteScoreFlyPlan(
            isVisible: true,
            style: clamped.style,
            travelPoints: resolvedTravel,
            durationMs: clamped.durationMs,
            fontScale: resolvedScale
        )
    }
}

public struct RhodoniteScoreFlyPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: RhodoniteScoreFlyStyle
    public let travelPoints: Double
    public let durationMs: Double
    public let fontScale: Double

    public init(
        isVisible: Bool,
        style: RhodoniteScoreFlyStyle,
        travelPoints: Double,
        durationMs: Double,
        fontScale: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.travelPoints = travelPoints == 0.0 ? 0.0 : travelPoints
        self.durationMs = durationMs == 0.0 ? 0.0 : durationMs
        self.fontScale = fontScale == 0.0 ? 0.0 : fontScale
    }
}

public final class RhodoniteScoreFlyPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.rhodoniteScoreFlyPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = RhodoniteScoreFlyPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> RhodoniteScoreFlySettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(RhodoniteScoreFlySettings.self, from: data) else {
            return RhodoniteScoreFlySettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: RhodoniteScoreFlySettings) -> Result<Void, RhodoniteScoreFlyError> {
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
