import Foundation

public enum JadeiteLevelBannerStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case slide
    case crest
    case shimmer
}

public enum JadeiteLevelBannerError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct JadeiteLevelBannerSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 1.4
    public static let minDurationSeconds: Double = 0.3
    public static let maxDurationSeconds: Double = 4.0

    public static let defaultElevationPoints: Double = 16.0
    public static let minElevationPoints: Double = 0.0
    public static let maxElevationPoints: Double = 48.0

    public static let defaultOpacity: Double = 0.92
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinLevelNumber: Int = 1
    public static let minAllowedLevelNumber: Int = 1
    public static let maxAllowedLevelNumber: Int = 100

    public var isEnabled: Bool
    public var style: JadeiteLevelBannerStyle
    public var durationSeconds: Double
    public var elevationPoints: Double
    public var opacity: Double
    public var minLevelNumber: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: JadeiteLevelBannerStyle = .slide,
        durationSeconds: Double = Self.defaultDurationSeconds,
        elevationPoints: Double = Self.defaultElevationPoints,
        opacity: Double = Self.defaultOpacity,
        minLevelNumber: Int = Self.defaultMinLevelNumber,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.elevationPoints = Self.clampElevationPoints(elevationPoints)
        self.opacity = Self.clampOpacity(opacity)
        self.minLevelNumber = Self.clampMinLevelNumber(minLevelNumber)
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

    public static func clampElevationPoints(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxElevationPoints }
            if value == -.infinity { return minElevationPoints }
            return defaultElevationPoints
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minElevationPoints), maxElevationPoints)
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

    public static func clampMinLevelNumber(_ value: Int) -> Int {
        min(max(value, minAllowedLevelNumber), maxAllowedLevelNumber)
    }

    public func normalized() -> JadeiteLevelBannerSettings {
        JadeiteLevelBannerSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            elevationPoints: elevationPoints,
            opacity: opacity,
            minLevelNumber: minLevelNumber,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedBanner(
        levelNumber: Int,
        elevationScale: Double,
        isReduceMotionEnabled: Bool
    ) -> JadeiteLevelBannerPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, levelNumber >= clamped.minLevelNumber else {
            return JadeiteLevelBannerPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                elevationPoints: 0.0,
                opacity: 0.0
            )
        }

        let safeScale: Double
        if elevationScale.isFinite {
            let bounded = min(max(elevationScale, 0.5), 2.0)
            safeScale = bounded == 0.0 ? 0.5 : bounded
        } else if elevationScale == .infinity {
            safeScale = 2.0
        } else {
            safeScale = 1.0
        }

        let resolvedElevation = Self.clampElevationPoints(clamped.elevationPoints * safeScale)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return JadeiteLevelBannerPlan(
                isVisible: true,
                style: .slide,
                durationSeconds: 0.0,
                elevationPoints: 0.0,
                opacity: clamped.opacity
            )
        }

        return JadeiteLevelBannerPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            elevationPoints: resolvedElevation,
            opacity: clamped.opacity
        )
    }
}

public struct JadeiteLevelBannerPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: JadeiteLevelBannerStyle
    public let durationSeconds: Double
    public let elevationPoints: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: JadeiteLevelBannerStyle,
        durationSeconds: Double,
        elevationPoints: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.elevationPoints = elevationPoints == 0.0 ? 0.0 : elevationPoints
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class JadeiteLevelBannerPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.jadeiteLevelBannerPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = JadeiteLevelBannerPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> JadeiteLevelBannerSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(JadeiteLevelBannerSettings.self, from: data) else {
            return JadeiteLevelBannerSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: JadeiteLevelBannerSettings) -> Result<Void, JadeiteLevelBannerError> {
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
