import Foundation

public enum LinnaeiteScorePulseStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case gentle
    case vivid
    case beacon
}

public enum LinnaeiteScorePulseError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct LinnaeiteScorePulseSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.66
    public static let minDurationSeconds: Double = 0.14
    public static let maxDurationSeconds: Double = 3.0

    public static let defaultPulseWidth: Double = 2.8
    public static let minPulseWidth: Double = 0.5
    public static let maxPulseWidth: Double = 11.0

    public static let defaultOpacity: Double = 0.85
    public static let minOpacity: Double = 0.12
    public static let maxOpacity: Double = 1.0

    public static let defaultMinComboCount: Int = 3
    public static let minAllowedComboCount: Int = 1
    public static let maxAllowedComboCount: Int = 30

    public var isEnabled: Bool
    public var style: LinnaeiteScorePulseStyle
    public var durationSeconds: Double
    public var pulseWidth: Double
    public var opacity: Double
    public var minComboCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: LinnaeiteScorePulseStyle = .gentle,
        durationSeconds: Double = Self.defaultDurationSeconds,
        pulseWidth: Double = Self.defaultPulseWidth,
        opacity: Double = Self.defaultOpacity,
        minComboCount: Int = Self.defaultMinComboCount,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.pulseWidth = Self.clampPulseWidth(pulseWidth)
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

    public static func clampPulseWidth(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxPulseWidth }
            if value == -.infinity { return minPulseWidth }
            return defaultPulseWidth
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minPulseWidth), maxPulseWidth)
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

    public func normalized() -> LinnaeiteScorePulseSettings {
        LinnaeiteScorePulseSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            pulseWidth: pulseWidth,
            opacity: opacity,
            minComboCount: minComboCount,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedPulse(
        comboCount: Int,
        scaleMultiplier: Double,
        isReduceMotionEnabled: Bool
    ) -> LinnaeiteScorePulsePlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, comboCount >= clamped.minComboCount else {
            return LinnaeiteScorePulsePlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                pulseWidth: 0.0,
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

        let resolvedWidth = Self.clampPulseWidth(clamped.pulseWidth * safeMultiplier)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return LinnaeiteScorePulsePlan(
                isVisible: true,
                style: .gentle,
                durationSeconds: 0.0,
                pulseWidth: clamped.pulseWidth,
                opacity: clamped.opacity
            )
        }

        return LinnaeiteScorePulsePlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            pulseWidth: resolvedWidth,
            opacity: clamped.opacity
        )
    }
}

public struct LinnaeiteScorePulsePlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: LinnaeiteScorePulseStyle
    public let durationSeconds: Double
    public let pulseWidth: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: LinnaeiteScorePulseStyle,
        durationSeconds: Double,
        pulseWidth: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.pulseWidth = pulseWidth == 0.0 ? 0.0 : pulseWidth
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class LinnaeiteScorePulsePreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.linnaeiteScorePulsePreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = LinnaeiteScorePulsePreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> LinnaeiteScorePulseSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(LinnaeiteScorePulseSettings.self, from: data) else {
            return LinnaeiteScorePulseSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: LinnaeiteScorePulseSettings) -> Result<Void, LinnaeiteScorePulseError> {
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
