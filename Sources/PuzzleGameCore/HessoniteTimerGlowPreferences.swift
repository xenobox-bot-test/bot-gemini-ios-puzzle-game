import Foundation

public enum HessoniteTimerGlowStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case ember
    case amber
    case beacon
}

public enum HessoniteTimerGlowError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct HessoniteTimerGlowSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.6
    public static let minDurationSeconds: Double = 0.15
    public static let maxDurationSeconds: Double = 2.4

    public static let defaultIntensity: Double = 0.65
    public static let minIntensity: Double = 0.0
    public static let maxIntensity: Double = 1.0

    public static let defaultOpacity: Double = 0.8
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultTriggerRemainingSeconds: Int = 15
    public static let minAllowedRemainingSeconds: Int = 3
    public static let maxAllowedRemainingSeconds: Int = 60

    public var isEnabled: Bool
    public var style: HessoniteTimerGlowStyle
    public var durationSeconds: Double
    public var intensity: Double
    public var opacity: Double
    public var triggerRemainingSeconds: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: HessoniteTimerGlowStyle = .ember,
        durationSeconds: Double = Self.defaultDurationSeconds,
        intensity: Double = Self.defaultIntensity,
        opacity: Double = Self.defaultOpacity,
        triggerRemainingSeconds: Int = Self.defaultTriggerRemainingSeconds,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.intensity = Self.clampIntensity(intensity)
        self.opacity = Self.clampOpacity(opacity)
        self.triggerRemainingSeconds = Self.clampTriggerRemainingSeconds(triggerRemainingSeconds)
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

    public static func clampIntensity(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxIntensity }
            if value == -.infinity { return minIntensity }
            return defaultIntensity
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minIntensity), maxIntensity)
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

    public static func clampTriggerRemainingSeconds(_ value: Int) -> Int {
        min(max(value, minAllowedRemainingSeconds), maxAllowedRemainingSeconds)
    }

    public func normalized() -> HessoniteTimerGlowSettings {
        HessoniteTimerGlowSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            intensity: intensity,
            opacity: opacity,
            triggerRemainingSeconds: triggerRemainingSeconds,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedGlow(
        remainingSeconds: Int,
        intensityScale: Double,
        isReduceMotionEnabled: Bool
    ) -> HessoniteTimerGlowPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, remainingSeconds >= 0, remainingSeconds <= clamped.triggerRemainingSeconds else {
            return HessoniteTimerGlowPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                intensity: 0.0,
                opacity: 0.0
            )
        }

        let safeScale: Double
        if intensityScale.isFinite {
            let bounded = min(max(intensityScale, 0.5), 2.0)
            safeScale = bounded == 0.0 ? 0.5 : bounded
        } else if intensityScale == .infinity {
            safeScale = 2.0
        } else {
            safeScale = 1.0
        }

        let resolvedIntensity = Self.clampIntensity(clamped.intensity * safeScale)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return HessoniteTimerGlowPlan(
                isVisible: true,
                style: .ember,
                durationSeconds: 0.0,
                intensity: 0.0,
                opacity: clamped.opacity
            )
        }

        return HessoniteTimerGlowPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            intensity: resolvedIntensity,
            opacity: clamped.opacity
        )
    }
}

public struct HessoniteTimerGlowPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: HessoniteTimerGlowStyle
    public let durationSeconds: Double
    public let intensity: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: HessoniteTimerGlowStyle,
        durationSeconds: Double,
        intensity: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.intensity = intensity == 0.0 ? 0.0 : intensity
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class HessoniteTimerGlowPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.hessoniteTimerGlowPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = HessoniteTimerGlowPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> HessoniteTimerGlowSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(HessoniteTimerGlowSettings.self, from: data) else {
            return HessoniteTimerGlowSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: HessoniteTimerGlowSettings) -> Result<Void, HessoniteTimerGlowError> {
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
