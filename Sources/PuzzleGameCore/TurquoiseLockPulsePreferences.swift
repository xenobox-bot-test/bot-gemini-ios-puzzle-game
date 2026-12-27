import Foundation

public enum TurquoiseLockPulseStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case ring
    case border
    case chimeGlow
}

public enum TurquoiseLockPulseError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct TurquoiseLockPulseSettings: Codable, Sendable, Equatable {
    public static let defaultDurationMs: Double = 220.0
    public static let minDurationMs: Double = 80.0
    public static let maxDurationMs: Double = 520.0

    public static let defaultScaleMultiplier: Double = 1.12
    public static let minScaleMultiplier: Double = 1.0
    public static let maxScaleMultiplier: Double = 1.35

    public static let defaultStrokeWidthPoints: Double = 2.5
    public static let minStrokeWidthPoints: Double = 0.5
    public static let maxStrokeWidthPoints: Double = 8.0

    public static let defaultRepeatCount: Int = 1
    public static let minRepeatCount: Int = 1
    public static let maxRepeatCount: Int = 3

    public var isEnabled: Bool
    public var style: TurquoiseLockPulseStyle
    public var durationMs: Double
    public var scaleMultiplier: Double
    public var strokeWidthPoints: Double
    public var repeatCount: Int
    public var respectsReduceMotion: Bool
    public var triggersSubtleHaptic: Bool

    public init(
        isEnabled: Bool = true,
        style: TurquoiseLockPulseStyle = .ring,
        durationMs: Double = Self.defaultDurationMs,
        scaleMultiplier: Double = Self.defaultScaleMultiplier,
        strokeWidthPoints: Double = Self.defaultStrokeWidthPoints,
        repeatCount: Int = Self.defaultRepeatCount,
        respectsReduceMotion: Bool = true,
        triggersSubtleHaptic: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationMs = Self.clampDurationMs(durationMs)
        self.scaleMultiplier = Self.clampScaleMultiplier(scaleMultiplier)
        self.strokeWidthPoints = Self.clampStrokeWidthPoints(strokeWidthPoints)
        self.repeatCount = Self.clampRepeatCount(repeatCount)
        self.respectsReduceMotion = respectsReduceMotion
        self.triggersSubtleHaptic = triggersSubtleHaptic
    }

    public static func clampDurationMs(_ value: Double) -> Double {
        let fallback = defaultDurationMs
        guard value.isFinite else {
            if value == .infinity { return maxDurationMs }
            if value == -.infinity { return minDurationMs }
            return fallback
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minDurationMs), maxDurationMs)
    }

    public static func clampScaleMultiplier(_ value: Double) -> Double {
        let fallback = defaultScaleMultiplier
        guard value.isFinite else {
            if value == .infinity { return maxScaleMultiplier }
            if value == -.infinity { return minScaleMultiplier }
            return fallback
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minScaleMultiplier), maxScaleMultiplier)
    }

    public static func clampStrokeWidthPoints(_ value: Double) -> Double {
        let fallback = defaultStrokeWidthPoints
        guard value.isFinite else {
            if value == .infinity { return maxStrokeWidthPoints }
            if value == -.infinity { return minStrokeWidthPoints }
            return fallback
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minStrokeWidthPoints), maxStrokeWidthPoints)
    }

    public static func clampRepeatCount(_ value: Int) -> Int {
        min(max(value, minRepeatCount), maxRepeatCount)
    }

    public func normalized() -> TurquoiseLockPulseSettings {
        TurquoiseLockPulseSettings(
            isEnabled: isEnabled,
            style: style,
            durationMs: durationMs,
            scaleMultiplier: scaleMultiplier,
            strokeWidthPoints: strokeWidthPoints,
            repeatCount: repeatCount,
            respectsReduceMotion: respectsReduceMotion,
            triggersSubtleHaptic: triggersSubtleHaptic
        )
    }

    public func resolvedPulse(
        lockedTileCount: Int,
        deviceScale: Double,
        isReduceMotionEnabled: Bool
    ) -> TurquoiseLockPulsePlan {
        let clamped = normalized()
        let normalizedScale: Double
        if deviceScale.isFinite {
            let positive = max(deviceScale, 1.0)
            normalizedScale = min(positive == 0.0 ? 1.0 : positive, 4.0)
        } else if deviceScale == .infinity {
            normalizedScale = 4.0
        } else {
            normalizedScale = 1.0
        }

        guard clamped.isEnabled, clamped.style != .off, lockedTileCount > 0 else {
            return TurquoiseLockPulsePlan(
                isVisible: false,
                style: .off,
                durationMs: 0.0,
                scaleMultiplier: 1.0,
                strokeWidthPoints: 0.0,
                repeatCount: 0,
                triggersSubtleHaptic: false
            )
        }

        let snappedStroke = ((clamped.strokeWidthPoints * normalizedScale).rounded()) / normalizedScale
        let safeStroke = Self.clampStrokeWidthPoints(snappedStroke == 0.0 ? 0.0 : snappedStroke)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return TurquoiseLockPulsePlan(
                isVisible: true,
                style: .border,
                durationMs: min(clamped.durationMs, 150.0),
                scaleMultiplier: 1.0,
                strokeWidthPoints: safeStroke,
                repeatCount: 1,
                triggersSubtleHaptic: clamped.triggersSubtleHaptic
            )
        }

        let groupFactor = min(1.0 + Double(min(lockedTileCount - 1, 6)) * 0.05, 1.3)
        let scaledDuration = Self.clampDurationMs(clamped.durationMs * groupFactor)

        return TurquoiseLockPulsePlan(
            isVisible: true,
            style: clamped.style,
            durationMs: scaledDuration,
            scaleMultiplier: clamped.scaleMultiplier,
            strokeWidthPoints: safeStroke,
            repeatCount: clamped.repeatCount,
            triggersSubtleHaptic: clamped.triggersSubtleHaptic
        )
    }
}

public struct TurquoiseLockPulsePlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: TurquoiseLockPulseStyle
    public let durationMs: Double
    public let scaleMultiplier: Double
    public let strokeWidthPoints: Double
    public let repeatCount: Int
    public let triggersSubtleHaptic: Bool

    public init(
        isVisible: Bool,
        style: TurquoiseLockPulseStyle,
        durationMs: Double,
        scaleMultiplier: Double,
        strokeWidthPoints: Double,
        repeatCount: Int,
        triggersSubtleHaptic: Bool
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationMs = durationMs == 0.0 ? 0.0 : durationMs
        self.scaleMultiplier = scaleMultiplier == 0.0 ? 0.0 : scaleMultiplier
        self.strokeWidthPoints = strokeWidthPoints == 0.0 ? 0.0 : strokeWidthPoints
        self.repeatCount = repeatCount
        self.triggersSubtleHaptic = triggersSubtleHaptic
    }
}

public final class TurquoiseLockPulsePreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.turquoiseLockPulsePreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = TurquoiseLockPulsePreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> TurquoiseLockPulseSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(TurquoiseLockPulseSettings.self, from: data) else {
            return TurquoiseLockPulseSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: TurquoiseLockPulseSettings) -> Result<Void, TurquoiseLockPulseError> {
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
