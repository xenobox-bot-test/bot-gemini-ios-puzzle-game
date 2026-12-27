import Foundation

public enum SpodumeneStreakGlowStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case rim
    case aura
    case burst
}

public enum SpodumeneStreakGlowError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct SpodumeneStreakGlowSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.8
    public static let minDurationSeconds: Double = 0.25
    public static let maxDurationSeconds: Double = 2.4

    public static let defaultBlurPoints: Double = 14.0
    public static let minBlurPoints: Double = 2.0
    public static let maxBlurPoints: Double = 40.0

    public static let defaultIntensity: Double = 0.6
    public static let minIntensity: Double = 0.1
    public static let maxIntensity: Double = 1.0

    public static let defaultMinStreakLength: Int = 3
    public static let minAllowedStreakLength: Int = 1
    public static let maxAllowedStreakLength: Int = 25

    public var isEnabled: Bool
    public var style: SpodumeneStreakGlowStyle
    public var durationSeconds: Double
    public var blurPoints: Double
    public var intensity: Double
    public var minStreakLength: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: SpodumeneStreakGlowStyle = .rim,
        durationSeconds: Double = Self.defaultDurationSeconds,
        blurPoints: Double = Self.defaultBlurPoints,
        intensity: Double = Self.defaultIntensity,
        minStreakLength: Int = Self.defaultMinStreakLength,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.blurPoints = Self.clampBlurPoints(blurPoints)
        self.intensity = Self.clampIntensity(intensity)
        self.minStreakLength = Self.clampMinStreakLength(minStreakLength)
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

    public static func clampBlurPoints(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxBlurPoints }
            if value == -.infinity { return minBlurPoints }
            return defaultBlurPoints
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minBlurPoints), maxBlurPoints)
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

    public static func clampMinStreakLength(_ value: Int) -> Int {
        min(max(value, minAllowedStreakLength), maxAllowedStreakLength)
    }

    public func normalized() -> SpodumeneStreakGlowSettings {
        SpodumeneStreakGlowSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            blurPoints: blurPoints,
            intensity: intensity,
            minStreakLength: minStreakLength,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedGlow(
        streakLength: Int,
        boostScale: Double,
        isReduceMotionEnabled: Bool
    ) -> SpodumeneStreakGlowPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, streakLength >= clamped.minStreakLength else {
            return SpodumeneStreakGlowPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                blurPoints: 0.0,
                intensity: 0.0
            )
        }

        let safeScale: Double
        if boostScale.isFinite {
            let bounded = min(max(boostScale, 0.5), 2.0)
            safeScale = bounded == 0.0 ? 0.5 : bounded
        } else if boostScale == .infinity {
            safeScale = 2.0
        } else {
            safeScale = 1.0
        }

        let resolvedBlur = Self.clampBlurPoints(clamped.blurPoints * safeScale)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return SpodumeneStreakGlowPlan(
                isVisible: true,
                style: .rim,
                durationSeconds: 0.0,
                blurPoints: clamped.blurPoints,
                intensity: clamped.intensity
            )
        }

        return SpodumeneStreakGlowPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            blurPoints: resolvedBlur,
            intensity: clamped.intensity
        )
    }
}

public struct SpodumeneStreakGlowPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: SpodumeneStreakGlowStyle
    public let durationSeconds: Double
    public let blurPoints: Double
    public let intensity: Double

    public init(
        isVisible: Bool,
        style: SpodumeneStreakGlowStyle,
        durationSeconds: Double,
        blurPoints: Double,
        intensity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.blurPoints = blurPoints == 0.0 ? 0.0 : blurPoints
        self.intensity = intensity == 0.0 ? 0.0 : intensity
    }
}

public final class SpodumeneStreakGlowPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.spodumeneStreakGlowPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = SpodumeneStreakGlowPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> SpodumeneStreakGlowSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(SpodumeneStreakGlowSettings.self, from: data) else {
            return SpodumeneStreakGlowSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: SpodumeneStreakGlowSettings) -> Result<Void, SpodumeneStreakGlowError> {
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
