import Foundation

public enum MorganiteHintBeaconStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case halo
    case dot
    case gentlePulse
}

public enum MorganiteHintBeaconError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct MorganiteHintBeaconSettings: Codable, Sendable, Equatable {
    public static let defaultDelaySeconds: Double = 6.0
    public static let minDelaySeconds: Double = 1.0
    public static let maxDelaySeconds: Double = 30.0

    public static let defaultPulseIntervalMs: Double = 1200.0
    public static let minPulseIntervalMs: Double = 400.0
    public static let maxPulseIntervalMs: Double = 3000.0

    public static let defaultHaloRadiusPoints: Double = 22.0
    public static let minHaloRadiusPoints: Double = 6.0
    public static let maxHaloRadiusPoints: Double = 48.0

    public static let defaultOpacity: Double = 0.6
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public var isEnabled: Bool
    public var style: MorganiteHintBeaconStyle
    public var delaySeconds: Double
    public var pulseIntervalMs: Double
    public var haloRadiusPoints: Double
    public var opacity: Double
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: MorganiteHintBeaconStyle = .halo,
        delaySeconds: Double = Self.defaultDelaySeconds,
        pulseIntervalMs: Double = Self.defaultPulseIntervalMs,
        haloRadiusPoints: Double = Self.defaultHaloRadiusPoints,
        opacity: Double = Self.defaultOpacity,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.delaySeconds = Self.clampDelaySeconds(delaySeconds)
        self.pulseIntervalMs = Self.clampPulseIntervalMs(pulseIntervalMs)
        self.haloRadiusPoints = Self.clampHaloRadiusPoints(haloRadiusPoints)
        self.opacity = Self.clampOpacity(opacity)
        self.respectsReduceMotion = respectsReduceMotion
    }

    public static func clampDelaySeconds(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxDelaySeconds }
            if value == -.infinity { return minDelaySeconds }
            return defaultDelaySeconds
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minDelaySeconds), maxDelaySeconds)
    }

    public static func clampPulseIntervalMs(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxPulseIntervalMs }
            if value == -.infinity { return minPulseIntervalMs }
            return defaultPulseIntervalMs
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minPulseIntervalMs), maxPulseIntervalMs)
    }

    public static func clampHaloRadiusPoints(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxHaloRadiusPoints }
            if value == -.infinity { return minHaloRadiusPoints }
            return defaultHaloRadiusPoints
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minHaloRadiusPoints), maxHaloRadiusPoints)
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

    public func normalized() -> MorganiteHintBeaconSettings {
        MorganiteHintBeaconSettings(
            isEnabled: isEnabled,
            style: style,
            delaySeconds: delaySeconds,
            pulseIntervalMs: pulseIntervalMs,
            haloRadiusPoints: haloRadiusPoints,
            opacity: opacity,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedBeacon(
        idleSeconds: Double,
        isReduceMotionEnabled: Bool
    ) -> MorganiteHintBeaconPlan {
        let clamped = normalized()
        let safeIdle: Double
        if idleSeconds.isFinite {
            let positive = max(idleSeconds, 0.0)
            safeIdle = positive == 0.0 ? 0.0 : positive
        } else if idleSeconds == .infinity {
            safeIdle = clamped.delaySeconds + 10.0
        } else {
            safeIdle = 0.0
        }

        guard clamped.isEnabled, clamped.style != .off, safeIdle >= clamped.delaySeconds else {
            return MorganiteHintBeaconPlan(
                isVisible: false,
                style: .off,
                pulseIntervalMs: 0.0,
                haloRadiusPoints: 0.0,
                opacity: 0.0,
                isStatic: true
            )
        }

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return MorganiteHintBeaconPlan(
                isVisible: true,
                style: .dot,
                pulseIntervalMs: 0.0,
                haloRadiusPoints: Self.minHaloRadiusPoints,
                opacity: min(clamped.opacity, 0.7),
                isStatic: true
            )
        }

        let ramp = min((safeIdle - clamped.delaySeconds) / 10.0, 1.0)
        return MorganiteHintBeaconPlan(
            isVisible: true,
            style: clamped.style,
            pulseIntervalMs: clamped.pulseIntervalMs,
            haloRadiusPoints: Self.clampHaloRadiusPoints(clamped.haloRadiusPoints * (0.85 + ramp * 0.25)),
            opacity: Self.clampOpacity(clamped.opacity * (0.7 + ramp * 0.3)),
            isStatic: false
        )
    }
}

public struct MorganiteHintBeaconPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: MorganiteHintBeaconStyle
    public let pulseIntervalMs: Double
    public let haloRadiusPoints: Double
    public let opacity: Double
    public let isStatic: Bool

    public init(
        isVisible: Bool,
        style: MorganiteHintBeaconStyle,
        pulseIntervalMs: Double,
        haloRadiusPoints: Double,
        opacity: Double,
        isStatic: Bool
    ) {
        self.isVisible = isVisible
        self.style = style
        self.pulseIntervalMs = pulseIntervalMs == 0.0 ? 0.0 : pulseIntervalMs
        self.haloRadiusPoints = haloRadiusPoints == 0.0 ? 0.0 : haloRadiusPoints
        self.opacity = opacity == 0.0 ? 0.0 : opacity
        self.isStatic = isStatic
    }
}

public final class MorganiteHintBeaconPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.morganiteHintBeaconPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = MorganiteHintBeaconPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> MorganiteHintBeaconSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(MorganiteHintBeaconSettings.self, from: data) else {
            return MorganiteHintBeaconSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: MorganiteHintBeaconSettings) -> Result<Void, MorganiteHintBeaconError> {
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
