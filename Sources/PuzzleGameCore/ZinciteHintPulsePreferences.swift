import Foundation

public enum ZinciteHintPulseStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case gentle
    case pulse
    case crimson
}

public enum ZinciteHintPulseError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct ZinciteHintPulseSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.54
    public static let minDurationSeconds: Double = 0.1
    public static let maxDurationSeconds: Double = 2.5

    public static let defaultPulseRadius: Double = 4.4
    public static let minPulseRadius: Double = 0.5
    public static let maxPulseRadius: Double = 18.0

    public static let defaultOpacity: Double = 0.87
    public static let minOpacity: Double = 0.18
    public static let maxOpacity: Double = 1.0

    public static let defaultMinComboCount: Int = 2
    public static let minAllowedComboCount: Int = 1
    public static let maxAllowedComboCount: Int = 20

    public var isEnabled: Bool
    public var style: ZinciteHintPulseStyle
    public var durationSeconds: Double
    public var pulseRadius: Double
    public var opacity: Double
    public var minComboCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: ZinciteHintPulseStyle = .gentle,
        durationSeconds: Double = Self.defaultDurationSeconds,
        pulseRadius: Double = Self.defaultPulseRadius,
        opacity: Double = Self.defaultOpacity,
        minComboCount: Int = Self.defaultMinComboCount,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.pulseRadius = Self.clampPulseRadius(pulseRadius)
        self.opacity = Self.clampOpacity(opacity)
        self.minComboCount = Self.clampMinComboCount(minComboCount)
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

    public static func clampPulseRadius(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxPulseRadius }
            if value == -.infinity { return minPulseRadius }
            return defaultPulseRadius
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minPulseRadius), maxPulseRadius)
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

    public static func clampMinComboCount(_ value: Int) -> Int {
        min(max(value, minAllowedComboCount), maxAllowedComboCount)
    }

    public func normalized() -> ZinciteHintPulseSettings {
        ZinciteHintPulseSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            pulseRadius: pulseRadius,
            opacity: opacity,
            minComboCount: minComboCount,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedPulse(
        comboCount: Int,
        scaleMultiplier: Double,
        isReduceMotionEnabled: Bool
    ) -> ZinciteHintPulsePlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, comboCount >= clamped.minComboCount else {
            return ZinciteHintPulsePlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                pulseRadius: 0.0,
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

        let resolvedDimension = Self.clampPulseRadius(clamped.pulseRadius * safeMultiplier)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return ZinciteHintPulsePlan(
                isVisible: true,
                style: .gentle,
                durationSeconds: 0.0,
                pulseRadius: clamped.pulseRadius,
                opacity: clamped.opacity
            )
        }

        return ZinciteHintPulsePlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            pulseRadius: resolvedDimension,
            opacity: clamped.opacity
        )
    }
}

public struct ZinciteHintPulsePlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: ZinciteHintPulseStyle
    public let durationSeconds: Double
    public let pulseRadius: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: ZinciteHintPulseStyle,
        durationSeconds: Double,
        pulseRadius: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.pulseRadius = pulseRadius == 0.0 ? 0.0 : pulseRadius
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class ZinciteHintPulsePreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.zinciteHintPulsePreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = ZinciteHintPulsePreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> ZinciteHintPulseSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(ZinciteHintPulseSettings.self, from: data) else {
            return ZinciteHintPulseSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: ZinciteHintPulseSettings) -> Result<Void, ZinciteHintPulseError> {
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
