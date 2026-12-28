import Foundation

public enum ProustiteHintSparkStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case speck
    case glint
    case burst
}

public enum ProustiteHintSparkError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct ProustiteHintSparkSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.65
    public static let minDurationSeconds: Double = 0.14
    public static let maxDurationSeconds: Double = 2.8

    public static let defaultSparkRadius: Double = 2.5
    public static let minSparkRadius: Double = 0.5
    public static let maxSparkRadius: Double = 10.0

    public static let defaultOpacity: Double = 0.8
    public static let minOpacity: Double = 0.12
    public static let maxOpacity: Double = 1.0

    public static let defaultMinComboCount: Int = 2
    public static let minAllowedComboCount: Int = 1
    public static let maxAllowedComboCount: Int = 25

    public var isEnabled: Bool
    public var style: ProustiteHintSparkStyle
    public var durationSeconds: Double
    public var sparkRadius: Double
    public var opacity: Double
    public var minComboCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: ProustiteHintSparkStyle = .speck,
        durationSeconds: Double = Self.defaultDurationSeconds,
        sparkRadius: Double = Self.defaultSparkRadius,
        opacity: Double = Self.defaultOpacity,
        minComboCount: Int = Self.defaultMinComboCount,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.sparkRadius = Self.clampSparkRadius(sparkRadius)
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

    public static func clampSparkRadius(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxSparkRadius }
            if value == -.infinity { return minSparkRadius }
            return defaultSparkRadius
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minSparkRadius), maxSparkRadius)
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

    public func normalized() -> ProustiteHintSparkSettings {
        ProustiteHintSparkSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            sparkRadius: sparkRadius,
            opacity: opacity,
            minComboCount: minComboCount,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedSpark(
        comboCount: Int,
        scaleMultiplier: Double,
        isReduceMotionEnabled: Bool
    ) -> ProustiteHintSparkPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, comboCount >= clamped.minComboCount else {
            return ProustiteHintSparkPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                sparkRadius: 0.0,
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

        let resolvedWidth = Self.clampSparkRadius(clamped.sparkRadius * safeMultiplier)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return ProustiteHintSparkPlan(
                isVisible: true,
                style: .speck,
                durationSeconds: 0.0,
                sparkRadius: clamped.sparkRadius,
                opacity: clamped.opacity
            )
        }

        return ProustiteHintSparkPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            sparkRadius: resolvedWidth,
            opacity: clamped.opacity
        )
    }
}

public struct ProustiteHintSparkPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: ProustiteHintSparkStyle
    public let durationSeconds: Double
    public let sparkRadius: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: ProustiteHintSparkStyle,
        durationSeconds: Double,
        sparkRadius: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.sparkRadius = sparkRadius == 0.0 ? 0.0 : sparkRadius
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class ProustiteHintSparkPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.proustiteHintSparkPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = ProustiteHintSparkPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> ProustiteHintSparkSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(ProustiteHintSparkSettings.self, from: data) else {
            return ProustiteHintSparkSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: ProustiteHintSparkSettings) -> Result<Void, ProustiteHintSparkError> {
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
