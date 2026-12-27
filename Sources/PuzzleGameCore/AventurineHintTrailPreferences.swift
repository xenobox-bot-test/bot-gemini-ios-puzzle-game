import Foundation

public enum AventurineHintTrailStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case dotted
    case ribbon
    case beam
}

public enum AventurineHintTrailError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct AventurineHintTrailSettings: Codable, Sendable, Equatable {
    public static let defaultDisplaySeconds: Double = 1.4
    public static let minDisplaySeconds: Double = 0.5
    public static let maxDisplaySeconds: Double = 4.0

    public static let defaultThicknessPoints: Double = 5.0
    public static let minThicknessPoints: Double = 2.0
    public static let maxThicknessPoints: Double = 14.0

    public static let defaultOpacity: Double = 0.88
    public static let minOpacity: Double = 0.25
    public static let maxOpacity: Double = 1.0

    public static let defaultIdleTriggerSeconds: Int = 8
    public static let minAllowedIdleTriggerSeconds: Int = 3
    public static let maxAllowedIdleTriggerSeconds: Int = 45

    public var isEnabled: Bool
    public var style: AventurineHintTrailStyle
    public var displaySeconds: Double
    public var thicknessPoints: Double
    public var opacity: Double
    public var idleTriggerSeconds: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: AventurineHintTrailStyle = .dotted,
        displaySeconds: Double = Self.defaultDisplaySeconds,
        thicknessPoints: Double = Self.defaultThicknessPoints,
        opacity: Double = Self.defaultOpacity,
        idleTriggerSeconds: Int = Self.defaultIdleTriggerSeconds,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.displaySeconds = Self.clampDisplaySeconds(displaySeconds)
        self.thicknessPoints = Self.clampThicknessPoints(thicknessPoints)
        self.opacity = Self.clampOpacity(opacity)
        self.idleTriggerSeconds = Self.clampIdleTriggerSeconds(idleTriggerSeconds)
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

    public static func clampThicknessPoints(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxThicknessPoints }
            if value == -.infinity { return minThicknessPoints }
            return defaultThicknessPoints
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minThicknessPoints), maxThicknessPoints)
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

    public static func clampIdleTriggerSeconds(_ value: Int) -> Int {
        min(max(value, minAllowedIdleTriggerSeconds), maxAllowedIdleTriggerSeconds)
    }

    public func normalized() -> AventurineHintTrailSettings {
        AventurineHintTrailSettings(
            isEnabled: isEnabled,
            style: style,
            displaySeconds: displaySeconds,
            thicknessPoints: thicknessPoints,
            opacity: opacity,
            idleTriggerSeconds: idleTriggerSeconds,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedTrail(
        idleSeconds: Int,
        durationScale: Double,
        isReduceMotionEnabled: Bool
    ) -> AventurineHintTrailPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, idleSeconds >= clamped.idleTriggerSeconds else {
            return AventurineHintTrailPlan(
                isVisible: false,
                style: .off,
                displaySeconds: 0.0,
                thicknessPoints: 0.0,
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
            return AventurineHintTrailPlan(
                isVisible: true,
                style: .dotted,
                displaySeconds: 0.0,
                thicknessPoints: clamped.thicknessPoints,
                opacity: clamped.opacity
            )
        }

        return AventurineHintTrailPlan(
            isVisible: true,
            style: clamped.style,
            displaySeconds: resolvedDuration,
            thicknessPoints: clamped.thicknessPoints,
            opacity: clamped.opacity
        )
    }
}

public struct AventurineHintTrailPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: AventurineHintTrailStyle
    public let displaySeconds: Double
    public let thicknessPoints: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: AventurineHintTrailStyle,
        displaySeconds: Double,
        thicknessPoints: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.displaySeconds = displaySeconds == 0.0 ? 0.0 : displaySeconds
        self.thicknessPoints = thicknessPoints == 0.0 ? 0.0 : thicknessPoints
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class AventurineHintTrailPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.aventurineHintTrailPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = AventurineHintTrailPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> AventurineHintTrailSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(AventurineHintTrailSettings.self, from: data) else {
            return AventurineHintTrailSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: AventurineHintTrailSettings) -> Result<Void, AventurineHintTrailError> {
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
