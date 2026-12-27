import Foundation

public enum MoonstoneIdleBreathStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case scale
    case glow
    case combined
}

public enum MoonstoneIdleBreathError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct MoonstoneIdleBreathSettings: Codable, Sendable, Equatable {
    public static let defaultCycleSeconds: Double = 2.8
    public static let minCycleSeconds: Double = 1.0
    public static let maxCycleSeconds: Double = 8.0

    public static let defaultAmplitude: Double = 0.04
    public static let minAmplitude: Double = 0.005
    public static let maxAmplitude: Double = 0.12

    public static let defaultIdleDelaySeconds: Double = 4.0
    public static let minIdleDelaySeconds: Double = 0.5
    public static let maxIdleDelaySeconds: Double = 20.0

    public var isEnabled: Bool
    public var style: MoonstoneIdleBreathStyle
    public var cycleSeconds: Double
    public var amplitude: Double
    public var idleDelaySeconds: Double
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: MoonstoneIdleBreathStyle = .scale,
        cycleSeconds: Double = Self.defaultCycleSeconds,
        amplitude: Double = Self.defaultAmplitude,
        idleDelaySeconds: Double = Self.defaultIdleDelaySeconds,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.cycleSeconds = Self.clampCycleSeconds(cycleSeconds)
        self.amplitude = Self.clampAmplitude(amplitude)
        self.idleDelaySeconds = Self.clampIdleDelaySeconds(idleDelaySeconds)
        self.respectsReduceMotion = respectsReduceMotion
    }

    public static func clampCycleSeconds(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxCycleSeconds }
            if value == -.infinity { return minCycleSeconds }
            return defaultCycleSeconds
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minCycleSeconds), maxCycleSeconds)
    }

    public static func clampAmplitude(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxAmplitude }
            if value == -.infinity { return minAmplitude }
            return defaultAmplitude
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minAmplitude), maxAmplitude)
    }

    public static func clampIdleDelaySeconds(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxIdleDelaySeconds }
            if value == -.infinity { return minIdleDelaySeconds }
            return defaultIdleDelaySeconds
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minIdleDelaySeconds), maxIdleDelaySeconds)
    }

    public func normalized() -> MoonstoneIdleBreathSettings {
        MoonstoneIdleBreathSettings(
            isEnabled: isEnabled,
            style: style,
            cycleSeconds: cycleSeconds,
            amplitude: amplitude,
            idleDelaySeconds: idleDelaySeconds,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedBreath(
        idleSeconds: Double,
        isReduceMotionEnabled: Bool
    ) -> MoonstoneIdleBreathPlan {
        let clamped = normalized()
        let safeIdle: Double
        if idleSeconds.isFinite {
            let positive = max(idleSeconds, 0.0)
            safeIdle = positive == 0.0 ? 0.0 : positive
        } else if idleSeconds == .infinity {
            safeIdle = clamped.idleDelaySeconds + 10.0
        } else {
            safeIdle = 0.0
        }

        guard clamped.isEnabled, clamped.style != .off, safeIdle >= clamped.idleDelaySeconds else {
            return MoonstoneIdleBreathPlan(
                isActive: false,
                style: .off,
                cycleSeconds: 0.0,
                amplitude: 0.0
            )
        }

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return MoonstoneIdleBreathPlan(
                isActive: false,
                style: .off,
                cycleSeconds: 0.0,
                amplitude: 0.0
            )
        }

        let ramp = min((safeIdle - clamped.idleDelaySeconds) / 6.0, 1.0)
        return MoonstoneIdleBreathPlan(
            isActive: true,
            style: clamped.style,
            cycleSeconds: clamped.cycleSeconds,
            amplitude: Self.clampAmplitude(clamped.amplitude * (0.5 + ramp * 0.5))
        )
    }
}

public struct MoonstoneIdleBreathPlan: Sendable, Equatable {
    public let isActive: Bool
    public let style: MoonstoneIdleBreathStyle
    public let cycleSeconds: Double
    public let amplitude: Double

    public init(
        isActive: Bool,
        style: MoonstoneIdleBreathStyle,
        cycleSeconds: Double,
        amplitude: Double
    ) {
        self.isActive = isActive
        self.style = style
        self.cycleSeconds = cycleSeconds == 0.0 ? 0.0 : cycleSeconds
        self.amplitude = amplitude == 0.0 ? 0.0 : amplitude
    }
}

public final class MoonstoneIdleBreathPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.moonstoneIdleBreathPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = MoonstoneIdleBreathPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> MoonstoneIdleBreathSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(MoonstoneIdleBreathSettings.self, from: data) else {
            return MoonstoneIdleBreathSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: MoonstoneIdleBreathSettings) -> Result<Void, MoonstoneIdleBreathError> {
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
