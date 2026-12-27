import Foundation

public enum PyriteBonusBannerStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case pill
    case ribbon
    case toast
}

public enum PyriteBonusBannerError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct PyriteBonusBannerSettings: Codable, Sendable, Equatable {
    public static let defaultDisplayDurationSeconds: Double = 1.6
    public static let minDisplayDurationSeconds: Double = 0.6
    public static let maxDisplayDurationSeconds: Double = 5.0

    public static let defaultSlidePoints: Double = 24.0
    public static let minSlidePoints: Double = 0.0
    public static let maxSlidePoints: Double = 64.0

    public static let defaultOpacity: Double = 0.92
    public static let minOpacity: Double = 0.3
    public static let maxOpacity: Double = 1.0

    public static let defaultMinBonusPoints: Int = 50
    public static let minAllowedBonusPoints: Int = 10
    public static let maxAllowedBonusPoints: Int = 1000

    public var isEnabled: Bool
    public var style: PyriteBonusBannerStyle
    public var displayDurationSeconds: Double
    public var slidePoints: Double
    public var opacity: Double
    public var minBonusPoints: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: PyriteBonusBannerStyle = .pill,
        displayDurationSeconds: Double = Self.defaultDisplayDurationSeconds,
        slidePoints: Double = Self.defaultSlidePoints,
        opacity: Double = Self.defaultOpacity,
        minBonusPoints: Int = Self.defaultMinBonusPoints,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.displayDurationSeconds = Self.clampDisplayDurationSeconds(displayDurationSeconds)
        self.slidePoints = Self.clampSlidePoints(slidePoints)
        self.opacity = Self.clampOpacity(opacity)
        self.minBonusPoints = Self.clampMinBonusPoints(minBonusPoints)
        self.respectsReduceMotion = respectsReduceMotion
    }

    public static func clampDisplayDurationSeconds(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxDisplayDurationSeconds }
            if value == -.infinity { return minDisplayDurationSeconds }
            return defaultDisplayDurationSeconds
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minDisplayDurationSeconds), maxDisplayDurationSeconds)
    }

    public static func clampSlidePoints(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxSlidePoints }
            if value == -.infinity { return minSlidePoints }
            return defaultSlidePoints
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minSlidePoints), maxSlidePoints)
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

    public static func clampMinBonusPoints(_ value: Int) -> Int {
        min(max(value, minAllowedBonusPoints), maxAllowedBonusPoints)
    }

    public func normalized() -> PyriteBonusBannerSettings {
        PyriteBonusBannerSettings(
            isEnabled: isEnabled,
            style: style,
            displayDurationSeconds: displayDurationSeconds,
            slidePoints: slidePoints,
            opacity: opacity,
            minBonusPoints: minBonusPoints,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedBanner(
        bonusPoints: Int,
        durationScale: Double,
        isReduceMotionEnabled: Bool
    ) -> PyriteBonusBannerPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, bonusPoints >= clamped.minBonusPoints else {
            return PyriteBonusBannerPlan(
                isVisible: false,
                style: .off,
                displayDurationSeconds: 0.0,
                slidePoints: 0.0,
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

        let resolvedDuration = Self.clampDisplayDurationSeconds(clamped.displayDurationSeconds * safeScale)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return PyriteBonusBannerPlan(
                isVisible: true,
                style: .pill,
                displayDurationSeconds: resolvedDuration,
                slidePoints: 0.0,
                opacity: clamped.opacity
            )
        }

        return PyriteBonusBannerPlan(
            isVisible: true,
            style: clamped.style,
            displayDurationSeconds: resolvedDuration,
            slidePoints: clamped.slidePoints,
            opacity: clamped.opacity
        )
    }
}

public struct PyriteBonusBannerPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: PyriteBonusBannerStyle
    public let displayDurationSeconds: Double
    public let slidePoints: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: PyriteBonusBannerStyle,
        displayDurationSeconds: Double,
        slidePoints: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.displayDurationSeconds = displayDurationSeconds == 0.0 ? 0.0 : displayDurationSeconds
        self.slidePoints = slidePoints == 0.0 ? 0.0 : slidePoints
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class PyriteBonusBannerPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.pyriteBonusBannerPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = PyriteBonusBannerPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> PyriteBonusBannerSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(PyriteBonusBannerSettings.self, from: data) else {
            return PyriteBonusBannerSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: PyriteBonusBannerSettings) -> Result<Void, PyriteBonusBannerError> {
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
