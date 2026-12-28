import Foundation

public enum UlexiteComboGlintStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case soft
    case fiber
    case sheen
}

public enum UlexiteComboGlintError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct UlexiteComboGlintSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.5
    public static let minDurationSeconds: Double = 0.12
    public static let maxDurationSeconds: Double = 2.0

    public static let defaultStreakLengthPoints: Double = 24.0
    public static let minStreakLengthPoints: Double = 0.0
    public static let maxStreakLengthPoints: Double = 80.0

    public static let defaultOpacity: Double = 0.74
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinComboCount: Int = 2
    public static let minAllowedComboCount: Int = 1
    public static let maxAllowedComboCount: Int = 20

    public var isEnabled: Bool
    public var style: UlexiteComboGlintStyle
    public var durationSeconds: Double
    public var streakLengthPoints: Double
    public var opacity: Double
    public var minComboCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: UlexiteComboGlintStyle = .soft,
        durationSeconds: Double = Self.defaultDurationSeconds,
        streakLengthPoints: Double = Self.defaultStreakLengthPoints,
        opacity: Double = Self.defaultOpacity,
        minComboCount: Int = Self.defaultMinComboCount,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.streakLengthPoints = Self.clampStreakLengthPoints(streakLengthPoints)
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

    public static func clampStreakLengthPoints(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxStreakLengthPoints }
            if value == -.infinity { return minStreakLengthPoints }
            return defaultStreakLengthPoints
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minStreakLengthPoints), maxStreakLengthPoints)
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

    public func normalized() -> UlexiteComboGlintSettings {
        UlexiteComboGlintSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            streakLengthPoints: streakLengthPoints,
            opacity: opacity,
            minComboCount: minComboCount,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedGlint(
        comboCount: Int,
        lengthScale: Double,
        isReduceMotionEnabled: Bool
    ) -> UlexiteComboGlintPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, comboCount >= clamped.minComboCount else {
            return UlexiteComboGlintPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                streakLengthPoints: 0.0,
                opacity: 0.0
            )
        }

        let safeScale: Double
        if lengthScale.isFinite {
            let bounded = min(max(lengthScale, 0.5), 2.0)
            safeScale = bounded == 0.0 ? 0.5 : bounded
        } else if lengthScale == .infinity {
            safeScale = 2.0
        } else {
            safeScale = 1.0
        }

        let resolvedLength = Self.clampStreakLengthPoints(clamped.streakLengthPoints * safeScale)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return UlexiteComboGlintPlan(
                isVisible: true,
                style: .soft,
                durationSeconds: 0.0,
                streakLengthPoints: 0.0,
                opacity: clamped.opacity
            )
        }

        return UlexiteComboGlintPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            streakLengthPoints: resolvedLength,
            opacity: clamped.opacity
        )
    }
}

public struct UlexiteComboGlintPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: UlexiteComboGlintStyle
    public let durationSeconds: Double
    public let streakLengthPoints: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: UlexiteComboGlintStyle,
        durationSeconds: Double,
        streakLengthPoints: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.streakLengthPoints = streakLengthPoints == 0.0 ? 0.0 : streakLengthPoints
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class UlexiteComboGlintPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.ulexiteComboGlintPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = UlexiteComboGlintPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> UlexiteComboGlintSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(UlexiteComboGlintSettings.self, from: data) else {
            return UlexiteComboGlintSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: UlexiteComboGlintSettings) -> Result<Void, UlexiteComboGlintError> {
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
