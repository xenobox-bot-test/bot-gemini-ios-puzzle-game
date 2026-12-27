import Foundation

public enum SunstoneGoalPulseStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case badge
    case progressBar
    case shimmer
}

public enum SunstoneGoalPulseError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct SunstoneGoalPulseSettings: Codable, Sendable, Equatable {
    public static let defaultTriggerRatio: Double = 0.8
    public static let minTriggerRatio: Double = 0.5
    public static let maxTriggerRatio: Double = 0.99

    public static let defaultDurationMs: Double = 600.0
    public static let minDurationMs: Double = 200.0
    public static let maxDurationMs: Double = 1500.0

    public static let defaultBrightnessBoost: Double = 0.25
    public static let minBrightnessBoost: Double = 0.05
    public static let maxBrightnessBoost: Double = 0.6

    public var isEnabled: Bool
    public var style: SunstoneGoalPulseStyle
    public var triggerRatio: Double
    public var durationMs: Double
    public var brightnessBoost: Double
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: SunstoneGoalPulseStyle = .progressBar,
        triggerRatio: Double = Self.defaultTriggerRatio,
        durationMs: Double = Self.defaultDurationMs,
        brightnessBoost: Double = Self.defaultBrightnessBoost,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.triggerRatio = Self.clampTriggerRatio(triggerRatio)
        self.durationMs = Self.clampDurationMs(durationMs)
        self.brightnessBoost = Self.clampBrightnessBoost(brightnessBoost)
        self.respectsReduceMotion = respectsReduceMotion
    }

    public static func clampTriggerRatio(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxTriggerRatio }
            if value == -.infinity { return minTriggerRatio }
            return defaultTriggerRatio
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minTriggerRatio), maxTriggerRatio)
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

    public static func clampBrightnessBoost(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxBrightnessBoost }
            if value == -.infinity { return minBrightnessBoost }
            return defaultBrightnessBoost
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minBrightnessBoost), maxBrightnessBoost)
    }

    public func normalized() -> SunstoneGoalPulseSettings {
        SunstoneGoalPulseSettings(
            isEnabled: isEnabled,
            style: style,
            triggerRatio: triggerRatio,
            durationMs: durationMs,
            brightnessBoost: brightnessBoost,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedGoalPulse(
        progressRatio: Double,
        isReduceMotionEnabled: Bool
    ) -> SunstoneGoalPulsePlan {
        let clamped = normalized()
        let safeProgress: Double
        if progressRatio.isFinite {
            let bounded = min(max(progressRatio, 0.0), 1.0)
            safeProgress = bounded == 0.0 ? 0.0 : bounded
        } else if progressRatio == .infinity {
            safeProgress = 1.0
        } else {
            safeProgress = 0.0
        }

        guard clamped.isEnabled, clamped.style != .off, safeProgress >= clamped.triggerRatio else {
            return SunstoneGoalPulsePlan(
                isActive: false,
                style: .off,
                durationMs: 0.0,
                brightnessBoost: 0.0,
                isStatic: true
            )
        }

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return SunstoneGoalPulsePlan(
                isActive: true,
                style: .badge,
                durationMs: 0.0,
                brightnessBoost: min(clamped.brightnessBoost, 0.2),
                isStatic: true
            )
        }

        let span = max(1.0 - clamped.triggerRatio, 0.01)
        let urgency = min(max((safeProgress - clamped.triggerRatio) / span, 0.0), 1.0)
        return SunstoneGoalPulsePlan(
            isActive: true,
            style: clamped.style,
            durationMs: Self.clampDurationMs(clamped.durationMs * (1.0 - urgency * 0.25)),
            brightnessBoost: Self.clampBrightnessBoost(clamped.brightnessBoost * (0.8 + urgency * 0.4)),
            isStatic: false
        )
    }
}

public struct SunstoneGoalPulsePlan: Sendable, Equatable {
    public let isActive: Bool
    public let style: SunstoneGoalPulseStyle
    public let durationMs: Double
    public let brightnessBoost: Double
    public let isStatic: Bool

    public init(
        isActive: Bool,
        style: SunstoneGoalPulseStyle,
        durationMs: Double,
        brightnessBoost: Double,
        isStatic: Bool
    ) {
        self.isActive = isActive
        self.style = style
        self.durationMs = durationMs == 0.0 ? 0.0 : durationMs
        self.brightnessBoost = brightnessBoost == 0.0 ? 0.0 : brightnessBoost
        self.isStatic = isStatic
    }
}

public final class SunstoneGoalPulsePreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.sunstoneGoalPulsePreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = SunstoneGoalPulsePreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> SunstoneGoalPulseSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(SunstoneGoalPulseSettings.self, from: data) else {
            return SunstoneGoalPulseSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: SunstoneGoalPulseSettings) -> Result<Void, SunstoneGoalPulseError> {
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
