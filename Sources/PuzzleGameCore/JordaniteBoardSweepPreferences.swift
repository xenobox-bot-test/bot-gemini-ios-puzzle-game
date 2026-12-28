import Foundation

public enum JordaniteBoardSweepStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case gentle
    case steady
    case brisk
}

public enum JordaniteBoardSweepError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct JordaniteBoardSweepSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.66
    public static let minDurationSeconds: Double = 0.14
    public static let maxDurationSeconds: Double = 3.0

    public static let defaultSweepWidth: Double = 2.5
    public static let minSweepWidth: Double = 0.5
    public static let maxSweepWidth: Double = 10.5

    public static let defaultOpacity: Double = 0.79
    public static let minOpacity: Double = 0.12
    public static let maxOpacity: Double = 1.0

    public static let defaultMinComboCount: Int = 2
    public static let minAllowedComboCount: Int = 1
    public static let maxAllowedComboCount: Int = 25

    public var isEnabled: Bool
    public var style: JordaniteBoardSweepStyle
    public var durationSeconds: Double
    public var sweepWidth: Double
    public var opacity: Double
    public var minComboCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: JordaniteBoardSweepStyle = .gentle,
        durationSeconds: Double = Self.defaultDurationSeconds,
        sweepWidth: Double = Self.defaultSweepWidth,
        opacity: Double = Self.defaultOpacity,
        minComboCount: Int = Self.defaultMinComboCount,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.sweepWidth = Self.clampSweepWidth(sweepWidth)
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

    public static func clampSweepWidth(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxSweepWidth }
            if value == -.infinity { return minSweepWidth }
            return defaultSweepWidth
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minSweepWidth), maxSweepWidth)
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

    public func normalized() -> JordaniteBoardSweepSettings {
        JordaniteBoardSweepSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            sweepWidth: sweepWidth,
            opacity: opacity,
            minComboCount: minComboCount,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedSweep(
        comboCount: Int,
        scaleMultiplier: Double,
        isReduceMotionEnabled: Bool
    ) -> JordaniteBoardSweepPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, comboCount >= clamped.minComboCount else {
            return JordaniteBoardSweepPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                sweepWidth: 0.0,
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

        let resolvedWidth = Self.clampSweepWidth(clamped.sweepWidth * safeMultiplier)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return JordaniteBoardSweepPlan(
                isVisible: true,
                style: .gentle,
                durationSeconds: 0.0,
                sweepWidth: clamped.sweepWidth,
                opacity: clamped.opacity
            )
        }

        return JordaniteBoardSweepPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            sweepWidth: resolvedWidth,
            opacity: clamped.opacity
        )
    }
}

public struct JordaniteBoardSweepPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: JordaniteBoardSweepStyle
    public let durationSeconds: Double
    public let sweepWidth: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: JordaniteBoardSweepStyle,
        durationSeconds: Double,
        sweepWidth: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.sweepWidth = sweepWidth == 0.0 ? 0.0 : sweepWidth
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class JordaniteBoardSweepPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.jordaniteBoardSweepPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = JordaniteBoardSweepPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> JordaniteBoardSweepSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(JordaniteBoardSweepSettings.self, from: data) else {
            return JordaniteBoardSweepSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: JordaniteBoardSweepSettings) -> Result<Void, JordaniteBoardSweepError> {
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
