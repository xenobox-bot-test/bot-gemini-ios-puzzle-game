import Foundation

public enum AgateTurnBannerStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case strip
    case badge
    case ribbon
}

public enum AgateTurnBannerError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct AgateTurnBannerSettings: Codable, Sendable, Equatable {
    public static let defaultDisplaySeconds: Double = 1.2
    public static let minDisplaySeconds: Double = 0.4
    public static let maxDisplaySeconds: Double = 3.5

    public static let defaultSlideOffsetPoints: Double = 18.0
    public static let minSlideOffsetPoints: Double = 0.0
    public static let maxSlideOffsetPoints: Double = 48.0

    public static let defaultOpacity: Double = 0.9
    public static let minOpacity: Double = 0.25
    public static let maxOpacity: Double = 1.0

    public static let defaultTurnInterval: Int = 5
    public static let minAllowedTurnInterval: Int = 1
    public static let maxAllowedTurnInterval: Int = 25

    public var isEnabled: Bool
    public var style: AgateTurnBannerStyle
    public var displaySeconds: Double
    public var slideOffsetPoints: Double
    public var opacity: Double
    public var turnInterval: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: AgateTurnBannerStyle = .strip,
        displaySeconds: Double = Self.defaultDisplaySeconds,
        slideOffsetPoints: Double = Self.defaultSlideOffsetPoints,
        opacity: Double = Self.defaultOpacity,
        turnInterval: Int = Self.defaultTurnInterval,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.displaySeconds = Self.clampDisplaySeconds(displaySeconds)
        self.slideOffsetPoints = Self.clampSlideOffsetPoints(slideOffsetPoints)
        self.opacity = Self.clampOpacity(opacity)
        self.turnInterval = Self.clampTurnInterval(turnInterval)
        self.respectsReduceMotion = respectsReduceMotion
    }

    public static func clampDisplaySeconds(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxDisplaySeconds }
            if value == -.infinity { return minDisplaySeconds }
            return defaultDisplaySeconds
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minDisplaySeconds), maxDisplaySeconds)
    }

    public static func clampSlideOffsetPoints(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxSlideOffsetPoints }
            if value == -.infinity { return minSlideOffsetPoints }
            return defaultSlideOffsetPoints
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minSlideOffsetPoints), maxSlideOffsetPoints)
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

    public static func clampTurnInterval(_ value: Int) -> Int {
        min(max(value, minAllowedTurnInterval), maxAllowedTurnInterval)
    }

    public func normalized() -> AgateTurnBannerSettings {
        AgateTurnBannerSettings(
            isEnabled: isEnabled,
            style: style,
            displaySeconds: displaySeconds,
            slideOffsetPoints: slideOffsetPoints,
            opacity: opacity,
            turnInterval: turnInterval,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedBanner(
        turnNumber: Int,
        durationScale: Double,
        isReduceMotionEnabled: Bool
    ) -> AgateTurnBannerPlan {
        let clamped = normalized()
        guard clamped.isEnabled,
              clamped.style != .off,
              turnNumber > 0,
              turnNumber % clamped.turnInterval == 0 else {
            return AgateTurnBannerPlan(
                isVisible: false,
                style: .off,
                displaySeconds: 0.0,
                slideOffsetPoints: 0.0,
                opacity: 0.0
            )
        }

        let safeScale: Double
        if durationScale.isFinite {
            let bounded = min(max(durationScale, 0.5), 2.0)
            safeScale = bounded == 0.0 ? 0.5 : bounded
        } else if durationScale == .infinity {
            safeScale = 2.0
        } else {
            safeScale = 1.0
        }

        let resolvedDuration = Self.clampDisplaySeconds(clamped.displaySeconds * safeScale)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return AgateTurnBannerPlan(
                isVisible: true,
                style: .strip,
                displaySeconds: resolvedDuration,
                slideOffsetPoints: 0.0,
                opacity: clamped.opacity
            )
        }

        return AgateTurnBannerPlan(
            isVisible: true,
            style: clamped.style,
            displaySeconds: resolvedDuration,
            slideOffsetPoints: clamped.slideOffsetPoints,
            opacity: clamped.opacity
        )
    }
}

public struct AgateTurnBannerPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: AgateTurnBannerStyle
    public let displaySeconds: Double
    public let slideOffsetPoints: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: AgateTurnBannerStyle,
        displaySeconds: Double,
        slideOffsetPoints: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.displaySeconds = displaySeconds == 0.0 ? 0.0 : displaySeconds
        self.slideOffsetPoints = slideOffsetPoints == 0.0 ? 0.0 : slideOffsetPoints
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class AgateTurnBannerPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.agateTurnBannerPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = AgateTurnBannerPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> AgateTurnBannerSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(AgateTurnBannerSettings.self, from: data) else {
            return AgateTurnBannerSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: AgateTurnBannerSettings) -> Result<Void, AgateTurnBannerError> {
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
