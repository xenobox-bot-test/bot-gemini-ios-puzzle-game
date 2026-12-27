import Foundation

public enum SardonyxTurnTickStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case bar
    case dot
    case pulse
}

public enum SardonyxTurnTickError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct SardonyxTurnTickSettings: Codable, Sendable, Equatable {
    public static let defaultTickDurationSeconds: Double = 0.25
    public static let minTickDurationSeconds: Double = 0.08
    public static let maxTickDurationSeconds: Double = 0.8

    public static let defaultSizePoints: Double = 8.0
    public static let minSizePoints: Double = 4.0
    public static let maxSizePoints: Double = 20.0

    public static let defaultOpacity: Double = 0.85
    public static let minOpacity: Double = 0.2
    public static let maxOpacity: Double = 1.0

    public static let defaultWarningThresholdSeconds: Int = 5
    public static let minAllowedWarningThresholdSeconds: Int = 1
    public static let maxAllowedWarningThresholdSeconds: Int = 30

    public var isEnabled: Bool
    public var style: SardonyxTurnTickStyle
    public var tickDurationSeconds: Double
    public var sizePoints: Double
    public var opacity: Double
    public var warningThresholdSeconds: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: SardonyxTurnTickStyle = .bar,
        tickDurationSeconds: Double = Self.defaultTickDurationSeconds,
        sizePoints: Double = Self.defaultSizePoints,
        opacity: Double = Self.defaultOpacity,
        warningThresholdSeconds: Int = Self.defaultWarningThresholdSeconds,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.tickDurationSeconds = Self.clampTickDurationSeconds(tickDurationSeconds)
        self.sizePoints = Self.clampSizePoints(sizePoints)
        self.opacity = Self.clampOpacity(opacity)
        self.warningThresholdSeconds = Self.clampWarningThresholdSeconds(warningThresholdSeconds)
        self.respectsReduceMotion = respectsReduceMotion
    }

    public static func clampTickDurationSeconds(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxTickDurationSeconds }
            if value == -.infinity { return minTickDurationSeconds }
            return defaultTickDurationSeconds
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minTickDurationSeconds), maxTickDurationSeconds)
    }

    public static func clampSizePoints(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxSizePoints }
            if value == -.infinity { return minSizePoints }
            return defaultSizePoints
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minSizePoints), maxSizePoints)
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

    public static func clampWarningThresholdSeconds(_ value: Int) -> Int {
        min(max(value, minAllowedWarningThresholdSeconds), maxAllowedWarningThresholdSeconds)
    }

    public func normalized() -> SardonyxTurnTickSettings {
        SardonyxTurnTickSettings(
            isEnabled: isEnabled,
            style: style,
            tickDurationSeconds: tickDurationSeconds,
            sizePoints: sizePoints,
            opacity: opacity,
            warningThresholdSeconds: warningThresholdSeconds,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedTick(
        remainingSeconds: Int,
        urgencyScale: Double,
        isReduceMotionEnabled: Bool
    ) -> SardonyxTurnTickPlan {
        let clamped = normalized()
        guard clamped.isEnabled,
              clamped.style != .off,
              remainingSeconds > 0,
              remainingSeconds <= clamped.warningThresholdSeconds else {
            return SardonyxTurnTickPlan(
                isVisible: false,
                style: .off,
                tickDurationSeconds: 0.0,
                sizePoints: 0.0,
                opacity: 0.0
            )
        }

        let safeScale: Double
        if urgencyScale.isFinite {
            let bounded = min(max(urgencyScale, 0.5), 2.0)
            safeScale = bounded == 0.0 ? 0.5 : bounded
        } else if urgencyScale == .infinity {
            safeScale = 2.0
        } else {
            safeScale = 1.0
        }

        let resolvedDuration = Self.clampTickDurationSeconds(clamped.tickDurationSeconds * safeScale)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return SardonyxTurnTickPlan(
                isVisible: true,
                style: .bar,
                tickDurationSeconds: 0.0,
                sizePoints: clamped.sizePoints,
                opacity: clamped.opacity
            )
        }

        return SardonyxTurnTickPlan(
            isVisible: true,
            style: clamped.style,
            tickDurationSeconds: resolvedDuration,
            sizePoints: clamped.sizePoints,
            opacity: clamped.opacity
        )
    }
}

public struct SardonyxTurnTickPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: SardonyxTurnTickStyle
    public let tickDurationSeconds: Double
    public let sizePoints: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: SardonyxTurnTickStyle,
        tickDurationSeconds: Double,
        sizePoints: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.tickDurationSeconds = tickDurationSeconds == 0.0 ? 0.0 : tickDurationSeconds
        self.sizePoints = sizePoints == 0.0 ? 0.0 : sizePoints
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class SardonyxTurnTickPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.sardonyxTurnTickPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = SardonyxTurnTickPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> SardonyxTurnTickSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(SardonyxTurnTickSettings.self, from: data) else {
            return SardonyxTurnTickSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: SardonyxTurnTickSettings) -> Result<Void, SardonyxTurnTickError> {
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
