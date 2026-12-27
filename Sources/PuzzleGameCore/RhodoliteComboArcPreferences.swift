import Foundation

public enum RhodoliteComboArcStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case thin
    case glow
    case segmented
}

public enum RhodoliteComboArcError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct RhodoliteComboArcSettings: Codable, Sendable, Equatable {
    public static let defaultSweepAngleDegrees: Double = 240.0
    public static let minSweepAngleDegrees: Double = 60.0
    public static let maxSweepAngleDegrees: Double = 360.0

    public static let defaultStrokeWidthPoints: Double = 4.0
    public static let minStrokeWidthPoints: Double = 1.0
    public static let maxStrokeWidthPoints: Double = 12.0

    public static let defaultFadeDurationSeconds: Double = 0.7
    public static let minFadeDurationSeconds: Double = 0.2
    public static let maxFadeDurationSeconds: Double = 2.5

    public static let defaultMinComboStep: Int = 2
    public static let minAllowedComboStep: Int = 1
    public static let maxAllowedComboStep: Int = 20

    public var isEnabled: Bool
    public var style: RhodoliteComboArcStyle
    public var sweepAngleDegrees: Double
    public var strokeWidthPoints: Double
    public var fadeDurationSeconds: Double
    public var minComboStep: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: RhodoliteComboArcStyle = .thin,
        sweepAngleDegrees: Double = Self.defaultSweepAngleDegrees,
        strokeWidthPoints: Double = Self.defaultStrokeWidthPoints,
        fadeDurationSeconds: Double = Self.defaultFadeDurationSeconds,
        minComboStep: Int = Self.defaultMinComboStep,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.sweepAngleDegrees = Self.clampSweepAngleDegrees(sweepAngleDegrees)
        self.strokeWidthPoints = Self.clampStrokeWidthPoints(strokeWidthPoints)
        self.fadeDurationSeconds = Self.clampFadeDurationSeconds(fadeDurationSeconds)
        self.minComboStep = Self.clampMinComboStep(minComboStep)
        self.respectsReduceMotion = respectsReduceMotion
    }

    public static func clampSweepAngleDegrees(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxSweepAngleDegrees }
            if value == -.infinity { return minSweepAngleDegrees }
            return defaultSweepAngleDegrees
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minSweepAngleDegrees), maxSweepAngleDegrees)
    }

    public static func clampStrokeWidthPoints(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxStrokeWidthPoints }
            if value == -.infinity { return minStrokeWidthPoints }
            return defaultStrokeWidthPoints
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minStrokeWidthPoints), maxStrokeWidthPoints)
    }

    public static func clampFadeDurationSeconds(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxFadeDurationSeconds }
            if value == -.infinity { return minFadeDurationSeconds }
            return defaultFadeDurationSeconds
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minFadeDurationSeconds), maxFadeDurationSeconds)
    }

    public static func clampMinComboStep(_ value: Int) -> Int {
        min(max(value, minAllowedComboStep), maxAllowedComboStep)
    }

    public func normalized() -> RhodoliteComboArcSettings {
        RhodoliteComboArcSettings(
            isEnabled: isEnabled,
            style: style,
            sweepAngleDegrees: sweepAngleDegrees,
            strokeWidthPoints: strokeWidthPoints,
            fadeDurationSeconds: fadeDurationSeconds,
            minComboStep: minComboStep,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedArc(
        comboStep: Int,
        progress: Double,
        isReduceMotionEnabled: Bool
    ) -> RhodoliteComboArcPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, comboStep >= clamped.minComboStep else {
            return RhodoliteComboArcPlan(
                isVisible: false,
                style: .off,
                activeAngleDegrees: 0.0,
                strokeWidthPoints: 0.0,
                fadeDurationSeconds: 0.0
            )
        }

        let safeProgress: Double
        if progress.isFinite {
            let bounded = min(max(progress, 0.0), 1.0)
            safeProgress = bounded == 0.0 ? 0.0 : bounded
        } else if progress == .infinity {
            safeProgress = 1.0
        } else if progress == -.infinity {
            safeProgress = 0.0
        } else {
            safeProgress = 0.0
        }

        let angle = clamped.sweepAngleDegrees * safeProgress

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return RhodoliteComboArcPlan(
                isVisible: true,
                style: .thin,
                activeAngleDegrees: angle,
                strokeWidthPoints: clamped.strokeWidthPoints,
                fadeDurationSeconds: 0.0
            )
        }

        return RhodoliteComboArcPlan(
            isVisible: true,
            style: clamped.style,
            activeAngleDegrees: angle,
            strokeWidthPoints: clamped.strokeWidthPoints,
            fadeDurationSeconds: clamped.fadeDurationSeconds
        )
    }
}

public struct RhodoliteComboArcPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: RhodoliteComboArcStyle
    public let activeAngleDegrees: Double
    public let strokeWidthPoints: Double
    public let fadeDurationSeconds: Double

    public init(
        isVisible: Bool,
        style: RhodoliteComboArcStyle,
        activeAngleDegrees: Double,
        strokeWidthPoints: Double,
        fadeDurationSeconds: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.activeAngleDegrees = activeAngleDegrees == 0.0 ? 0.0 : activeAngleDegrees
        self.strokeWidthPoints = strokeWidthPoints == 0.0 ? 0.0 : strokeWidthPoints
        self.fadeDurationSeconds = fadeDurationSeconds == 0.0 ? 0.0 : fadeDurationSeconds
    }
}

public final class RhodoliteComboArcPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.rhodoliteComboArcPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = RhodoliteComboArcPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> RhodoliteComboArcSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(RhodoliteComboArcSettings.self, from: data) else {
            return RhodoliteComboArcSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: RhodoliteComboArcSettings) -> Result<Void, RhodoliteComboArcError> {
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
