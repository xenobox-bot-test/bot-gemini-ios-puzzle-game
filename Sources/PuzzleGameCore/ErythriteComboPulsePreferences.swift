import Foundation

public enum ErythriteComboPulseStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case gentle
    case pulse
    case rose
}

public enum ErythriteComboPulseError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct ErythriteComboPulseSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.54
    public static let minDurationSeconds: Double = 0.1
    public static let maxDurationSeconds: Double = 2.5

    public static let defaultPulseSpread: Double = 4.6
    public static let minPulseSpread: Double = 0.6
    public static let maxPulseSpread: Double = 19.0

    public static let defaultOpacity: Double = 0.82
    public static let minOpacity: Double = 0.15
    public static let maxOpacity: Double = 1.0

    public static let defaultMinComboCount: Int = 2
    public static let minAllowedComboCount: Int = 1
    public static let maxAllowedComboCount: Int = 24

    public var isEnabled: Bool
    public var style: ErythriteComboPulseStyle
    public var durationSeconds: Double
    public var pulseSpread: Double
    public var opacity: Double
    public var minComboCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: ErythriteComboPulseStyle = .gentle,
        durationSeconds: Double = Self.defaultDurationSeconds,
        pulseSpread: Double = Self.defaultPulseSpread,
        opacity: Double = Self.defaultOpacity,
        minComboCount: Int = Self.defaultMinComboCount,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.pulseSpread = Self.clampPulseSpread(pulseSpread)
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

    public static func clampPulseSpread(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxPulseSpread }
            if value == -.infinity { return minPulseSpread }
            return defaultPulseSpread
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minPulseSpread), maxPulseSpread)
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

    public func normalized() -> ErythriteComboPulseSettings {
        ErythriteComboPulseSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            pulseSpread: pulseSpread,
            opacity: opacity,
            minComboCount: minComboCount,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedPulse(
        comboCount: Int,
        scaleMultiplier: Double,
        isReduceMotionEnabled: Bool
    ) -> ErythriteComboPulsePlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, comboCount >= clamped.minComboCount else {
            return ErythriteComboPulsePlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                pulseSpread: 0.0,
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

        let resolvedDimension = Self.clampPulseSpread(clamped.pulseSpread * safeMultiplier)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return ErythriteComboPulsePlan(
                isVisible: true,
                style: .gentle,
                durationSeconds: 0.0,
                pulseSpread: clamped.pulseSpread,
                opacity: clamped.opacity
            )
        }

        return ErythriteComboPulsePlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            pulseSpread: resolvedDimension,
            opacity: clamped.opacity
        )
    }
}

public struct ErythriteComboPulsePlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: ErythriteComboPulseStyle
    public let durationSeconds: Double
    public let pulseSpread: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: ErythriteComboPulseStyle,
        durationSeconds: Double,
        pulseSpread: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.pulseSpread = pulseSpread == 0.0 ? 0.0 : pulseSpread
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class ErythriteComboPulsePreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.erythriteComboPulsePreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = ErythriteComboPulsePreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> ErythriteComboPulseSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(ErythriteComboPulseSettings.self, from: data) else {
            return ErythriteComboPulseSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: ErythriteComboPulseSettings) -> Result<Void, ErythriteComboPulseError> {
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
