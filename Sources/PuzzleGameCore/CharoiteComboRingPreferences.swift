import Foundation

public enum CharoiteComboRingStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case thin
    case radiant
    case doubleBand
}

public enum CharoiteComboRingError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct CharoiteComboRingSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.6
    public static let minDurationSeconds: Double = 0.18
    public static let maxDurationSeconds: Double = 2.0

    public static let defaultStrokePoints: Double = 3.5
    public static let minStrokePoints: Double = 1.0
    public static let maxStrokePoints: Double = 12.0

    public static let defaultOpacity: Double = 0.82
    public static let minOpacity: Double = 0.2
    public static let maxOpacity: Double = 1.0

    public static let defaultMinComboCount: Int = 2
    public static let minAllowedComboCount: Int = 1
    public static let maxAllowedComboCount: Int = 20

    public var isEnabled: Bool
    public var style: CharoiteComboRingStyle
    public var durationSeconds: Double
    public var strokePoints: Double
    public var opacity: Double
    public var minComboCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: CharoiteComboRingStyle = .thin,
        durationSeconds: Double = Self.defaultDurationSeconds,
        strokePoints: Double = Self.defaultStrokePoints,
        opacity: Double = Self.defaultOpacity,
        minComboCount: Int = Self.defaultMinComboCount,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.strokePoints = Self.clampStrokePoints(strokePoints)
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

    public static func clampStrokePoints(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxStrokePoints }
            if value == -.infinity { return minStrokePoints }
            return defaultStrokePoints
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minStrokePoints), maxStrokePoints)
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

    public func normalized() -> CharoiteComboRingSettings {
        CharoiteComboRingSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            strokePoints: strokePoints,
            opacity: opacity,
            minComboCount: minComboCount,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedRing(
        comboCount: Int,
        durationScale: Double,
        isReduceMotionEnabled: Bool
    ) -> CharoiteComboRingPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, comboCount >= clamped.minComboCount else {
            return CharoiteComboRingPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                strokePoints: 0.0,
                opacity: 0.0
            )
        }

        let safeScale: Double
        if durationScale.isFinite {
            let bounded = min(max(durationScale, 0.5), 2.0)
            safeScale = bounded == 0.0 ? 0.5 : bounded
        } else if durationScale == .infinity {
            safeScale = 2.0
        } else {
            safeScale = 1.0
        }

        let resolvedDuration = Self.clampDurationSeconds(clamped.durationSeconds * safeScale)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return CharoiteComboRingPlan(
                isVisible: true,
                style: .thin,
                durationSeconds: 0.0,
                strokePoints: clamped.strokePoints,
                opacity: clamped.opacity
            )
        }

        return CharoiteComboRingPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: resolvedDuration,
            strokePoints: clamped.strokePoints,
            opacity: clamped.opacity
        )
    }
}

public struct CharoiteComboRingPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: CharoiteComboRingStyle
    public let durationSeconds: Double
    public let strokePoints: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: CharoiteComboRingStyle,
        durationSeconds: Double,
        strokePoints: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.strokePoints = strokePoints == 0.0 ? 0.0 : strokePoints
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class CharoiteComboRingPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.charoiteComboRingPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = CharoiteComboRingPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> CharoiteComboRingSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(CharoiteComboRingSettings.self, from: data) else {
            return CharoiteComboRingSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: CharoiteComboRingSettings) -> Result<Void, CharoiteComboRingError> {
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
