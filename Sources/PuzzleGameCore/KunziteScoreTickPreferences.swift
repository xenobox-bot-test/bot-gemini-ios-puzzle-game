import Foundation

public enum KunziteScoreTickStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case instant
    case roll
    case stepBurst
    case odometer
}

public enum KunziteScoreTickError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct KunziteScoreTickSettings: Codable, Sendable, Equatable {
    public static let defaultStepIntervalMs: Double = 32.0
    public static let minStepIntervalMs: Double = 16.0
    public static let maxStepIntervalMs: Double = 120.0

    public static let defaultMaxDurationMs: Double = 480.0
    public static let minMaxDurationMs: Double = 100.0
    public static let maxAllowedDurationMs: Double = 1500.0

    public static let defaultEmphasisScale: Double = 1.15
    public static let minEmphasisScale: Double = 1.0
    public static let maxEmphasisScale: Double = 1.4

    public var isEnabled: Bool
    public var style: KunziteScoreTickStyle
    public var stepIntervalMs: Double
    public var maxDurationMs: Double
    public var emphasisScale: Double
    public var respectsReduceMotion: Bool
    public var triggersSoftTick: Bool

    public init(
        isEnabled: Bool = true,
        style: KunziteScoreTickStyle = .roll,
        stepIntervalMs: Double = Self.defaultStepIntervalMs,
        maxDurationMs: Double = Self.defaultMaxDurationMs,
        emphasisScale: Double = Self.defaultEmphasisScale,
        respectsReduceMotion: Bool = true,
        triggersSoftTick: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.stepIntervalMs = Self.clampStepIntervalMs(stepIntervalMs)
        self.maxDurationMs = Self.clampMaxDurationMs(maxDurationMs)
        self.emphasisScale = Self.clampEmphasisScale(emphasisScale)
        self.respectsReduceMotion = respectsReduceMotion
        self.triggersSoftTick = triggersSoftTick
    }

    public static func clampStepIntervalMs(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxStepIntervalMs }
            if value == -.infinity { return minStepIntervalMs }
            return defaultStepIntervalMs
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minStepIntervalMs), maxStepIntervalMs)
    }

    public static func clampMaxDurationMs(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxAllowedDurationMs }
            if value == -.infinity { return minMaxDurationMs }
            return defaultMaxDurationMs
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minMaxDurationMs), maxAllowedDurationMs)
    }

    public static func clampEmphasisScale(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxEmphasisScale }
            if value == -.infinity { return minEmphasisScale }
            return defaultEmphasisScale
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minEmphasisScale), maxEmphasisScale)
    }

    public func normalized() -> KunziteScoreTickSettings {
        KunziteScoreTickSettings(
            isEnabled: isEnabled,
            style: style,
            stepIntervalMs: stepIntervalMs,
            maxDurationMs: maxDurationMs,
            emphasisScale: emphasisScale,
            respectsReduceMotion: respectsReduceMotion,
            triggersSoftTick: triggersSoftTick
        )
    }

    public func resolvedTickPlan(
        scoreDelta: Int,
        tempoScale: Double,
        isReduceMotionEnabled: Bool
    ) -> KunziteScoreTickPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .instant, scoreDelta > 0 else {
            return KunziteScoreTickPlan(
                style: .instant,
                stepCount: 1,
                stepIntervalMs: 0.0,
                totalDurationMs: 0.0,
                emphasisScale: 1.0,
                triggersSoftTick: false
            )
        }

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return KunziteScoreTickPlan(
                style: .instant,
                stepCount: 1,
                stepIntervalMs: 0.0,
                totalDurationMs: 0.0,
                emphasisScale: 1.0,
                triggersSoftTick: clamped.triggersSoftTick
            )
        }

        let safeTempo: Double
        if tempoScale.isFinite {
            let bounded = min(max(tempoScale, 0.5), 2.0)
            safeTempo = bounded == 0.0 ? 0.5 : bounded
        } else if tempoScale == .infinity {
            safeTempo = 2.0
        } else {
            safeTempo = 1.0
        }

        let scaledInterval = Self.clampStepIntervalMs(clamped.stepIntervalMs / safeTempo)
        let maxSteps = max(Int((clamped.maxDurationMs / scaledInterval).rounded(.down)), 1)
        let idealSteps = min(max(scoreDelta / 5, 1), 20)
        let resolvedSteps = min(idealSteps, maxSteps)
        let totalDuration = Self.clampMaxDurationMs(Double(resolvedSteps) * scaledInterval)

        return KunziteScoreTickPlan(
            style: clamped.style,
            stepCount: resolvedSteps,
            stepIntervalMs: scaledInterval,
            totalDurationMs: totalDuration,
            emphasisScale: clamped.emphasisScale,
            triggersSoftTick: clamped.triggersSoftTick
        )
    }
}

public struct KunziteScoreTickPlan: Sendable, Equatable {
    public let style: KunziteScoreTickStyle
    public let stepCount: Int
    public let stepIntervalMs: Double
    public let totalDurationMs: Double
    public let emphasisScale: Double
    public let triggersSoftTick: Bool

    public init(
        style: KunziteScoreTickStyle,
        stepCount: Int,
        stepIntervalMs: Double,
        totalDurationMs: Double,
        emphasisScale: Double,
        triggersSoftTick: Bool
    ) {
        self.style = style
        self.stepCount = stepCount
        self.stepIntervalMs = stepIntervalMs == 0.0 ? 0.0 : stepIntervalMs
        self.totalDurationMs = totalDurationMs == 0.0 ? 0.0 : totalDurationMs
        self.emphasisScale = emphasisScale == 0.0 ? 0.0 : emphasisScale
        self.triggersSoftTick = triggersSoftTick
    }
}

public final class KunziteScoreTickPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.kunziteScoreTickPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = KunziteScoreTickPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> KunziteScoreTickSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(KunziteScoreTickSettings.self, from: data) else {
            return KunziteScoreTickSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: KunziteScoreTickSettings) -> Result<Void, KunziteScoreTickError> {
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
