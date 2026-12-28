import Foundation

public enum AlabanditeBoardPulseStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case calm
    case beat
    case surge
}

public enum AlabanditeBoardPulseError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct AlabanditeBoardPulseSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.66
    public static let minDurationSeconds: Double = 0.14
    public static let maxDurationSeconds: Double = 3.0

    public static let defaultPulseScale: Double = 1.08
    public static let minPulseScale: Double = 1.0
    public static let maxPulseScale: Double = 1.5

    public static let defaultOpacity: Double = 0.72
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinScoreDelta: Int = 55
    public static let minAllowedScoreDelta: Int = 10
    public static let maxAllowedScoreDelta: Int = 5000

    public var isEnabled: Bool
    public var style: AlabanditeBoardPulseStyle
    public var durationSeconds: Double
    public var pulseScale: Double
    public var opacity: Double
    public var minScoreDelta: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: AlabanditeBoardPulseStyle = .calm,
        durationSeconds: Double = Self.defaultDurationSeconds,
        pulseScale: Double = Self.defaultPulseScale,
        opacity: Double = Self.defaultOpacity,
        minScoreDelta: Int = Self.defaultMinScoreDelta,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.pulseScale = Self.clampPulseScale(pulseScale)
        self.opacity = Self.clampOpacity(opacity)
        self.minScoreDelta = Self.clampMinScoreDelta(minScoreDelta)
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

    public static func clampPulseScale(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxPulseScale }
            if value == -.infinity { return minPulseScale }
            return defaultPulseScale
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minPulseScale), maxPulseScale)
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

    public static func clampMinScoreDelta(_ value: Int) -> Int {
        min(max(value, minAllowedScoreDelta), maxAllowedScoreDelta)
    }

    public func normalized() -> AlabanditeBoardPulseSettings {
        AlabanditeBoardPulseSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            pulseScale: pulseScale,
            opacity: opacity,
            minScoreDelta: minScoreDelta,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedPulse(
        scoreDelta: Int,
        scaleMultiplier: Double,
        isReduceMotionEnabled: Bool
    ) -> AlabanditeBoardPulsePlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, scoreDelta >= clamped.minScoreDelta else {
            return AlabanditeBoardPulsePlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                pulseScale: 1.0,
                opacity: 0.0
            )
        }

        let safeMultiplier: Double
        if scaleMultiplier.isFinite {
            let normalizedMultiplier = scaleMultiplier == 0.0 ? 0.0 : scaleMultiplier
            safeMultiplier = min(max(normalizedMultiplier, 0.5), 2.0)
        } else if scaleMultiplier == .infinity {
            safeMultiplier = 2.0
        } else if scaleMultiplier == -.infinity {
            safeMultiplier = 0.5
        } else {
            safeMultiplier = 1.0
        }

        let resolvedScale = Self.clampPulseScale(clamped.pulseScale * safeMultiplier)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return AlabanditeBoardPulsePlan(
                isVisible: true,
                style: .calm,
                durationSeconds: 0.0,
                pulseScale: 1.0,
                opacity: clamped.opacity
            )
        }

        return AlabanditeBoardPulsePlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            pulseScale: resolvedScale,
            opacity: clamped.opacity
        )
    }
}

public struct AlabanditeBoardPulsePlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: AlabanditeBoardPulseStyle
    public let durationSeconds: Double
    public let pulseScale: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: AlabanditeBoardPulseStyle,
        durationSeconds: Double,
        pulseScale: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.pulseScale = pulseScale == 0.0 ? 0.0 : pulseScale
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class AlabanditeBoardPulsePreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.alabanditeBoardPulsePreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = AlabanditeBoardPulsePreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> AlabanditeBoardPulseSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(AlabanditeBoardPulseSettings.self, from: data) else {
            return AlabanditeBoardPulseSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: AlabanditeBoardPulseSettings) -> Result<Void, AlabanditeBoardPulseError> {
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
