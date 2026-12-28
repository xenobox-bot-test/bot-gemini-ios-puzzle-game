import Foundation

public enum QuartziteComboArcStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case crescent
    case ribbon
    case prism
}

public enum QuartziteComboArcError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct QuartziteComboArcSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.56
    public static let minDurationSeconds: Double = 0.1
    public static let maxDurationSeconds: Double = 2.2

    public static let defaultSweepDegrees: Double = 90.0
    public static let minSweepDegrees: Double = 0.0
    public static let maxSweepDegrees: Double = 360.0

    public static let defaultOpacity: Double = 0.82
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinComboCount: Int = 3
    public static let minAllowedComboCount: Int = 1
    public static let maxAllowedComboCount: Int = 20

    public var isEnabled: Bool
    public var style: QuartziteComboArcStyle
    public var durationSeconds: Double
    public var sweepDegrees: Double
    public var opacity: Double
    public var minComboCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: QuartziteComboArcStyle = .crescent,
        durationSeconds: Double = Self.defaultDurationSeconds,
        sweepDegrees: Double = Self.defaultSweepDegrees,
        opacity: Double = Self.defaultOpacity,
        minComboCount: Int = Self.defaultMinComboCount,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.sweepDegrees = Self.clampSweepDegrees(sweepDegrees)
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

    public static func clampSweepDegrees(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxSweepDegrees }
            if value == -.infinity { return minSweepDegrees }
            return defaultSweepDegrees
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minSweepDegrees), maxSweepDegrees)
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

    public func normalized() -> QuartziteComboArcSettings {
        QuartziteComboArcSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            sweepDegrees: sweepDegrees,
            opacity: opacity,
            minComboCount: minComboCount,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedArc(
        comboCount: Int,
        sweepScale: Double,
        isReduceMotionEnabled: Bool
    ) -> QuartziteComboArcPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, comboCount >= clamped.minComboCount else {
            return QuartziteComboArcPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                sweepDegrees: 0.0,
                opacity: 0.0
            )
        }

        let safeScale: Double
        if sweepScale.isFinite {
            let bounded = min(max(sweepScale, 0.5), 2.0)
            safeScale = bounded == 0.0 ? 0.5 : bounded
        } else if sweepScale == .infinity {
            safeScale = 2.0
        } else {
            safeScale = 1.0
        }

        let resolvedSweep = Self.clampSweepDegrees(clamped.sweepDegrees * safeScale)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return QuartziteComboArcPlan(
                isVisible: true,
                style: .crescent,
                durationSeconds: 0.0,
                sweepDegrees: 0.0,
                opacity: clamped.opacity
            )
        }

        return QuartziteComboArcPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            sweepDegrees: resolvedSweep,
            opacity: clamped.opacity
        )
    }
}

public struct QuartziteComboArcPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: QuartziteComboArcStyle
    public let durationSeconds: Double
    public let sweepDegrees: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: QuartziteComboArcStyle,
        durationSeconds: Double,
        sweepDegrees: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.sweepDegrees = sweepDegrees == 0.0 ? 0.0 : sweepDegrees
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class QuartziteComboArcPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.quartziteComboArcPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = QuartziteComboArcPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> QuartziteComboArcSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(QuartziteComboArcSettings.self, from: data) else {
            return QuartziteComboArcSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: QuartziteComboArcSettings) -> Result<Void, QuartziteComboArcError> {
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
