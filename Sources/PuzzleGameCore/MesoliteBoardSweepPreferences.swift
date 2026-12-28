import Foundation

public enum MesoliteBoardSweepStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case soft
    case diagonal
    case prism
}

public enum MesoliteBoardSweepError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct MesoliteBoardSweepSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.62
    public static let minDurationSeconds: Double = 0.14
    public static let maxDurationSeconds: Double = 2.4

    public static let defaultBandWidthPoints: Double = 36.0
    public static let minBandWidthPoints: Double = 0.0
    public static let maxBandWidthPoints: Double = 120.0

    public static let defaultOpacity: Double = 0.68
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinComboCount: Int = 2
    public static let minAllowedComboCount: Int = 1
    public static let maxAllowedComboCount: Int = 20

    public var isEnabled: Bool
    public var style: MesoliteBoardSweepStyle
    public var durationSeconds: Double
    public var bandWidthPoints: Double
    public var opacity: Double
    public var minComboCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: MesoliteBoardSweepStyle = .soft,
        durationSeconds: Double = Self.defaultDurationSeconds,
        bandWidthPoints: Double = Self.defaultBandWidthPoints,
        opacity: Double = Self.defaultOpacity,
        minComboCount: Int = Self.defaultMinComboCount,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.bandWidthPoints = Self.clampBandWidthPoints(bandWidthPoints)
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

    public static func clampBandWidthPoints(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxBandWidthPoints }
            if value == -.infinity { return minBandWidthPoints }
            return defaultBandWidthPoints
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minBandWidthPoints), maxBandWidthPoints)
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

    public func normalized() -> MesoliteBoardSweepSettings {
        MesoliteBoardSweepSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            bandWidthPoints: bandWidthPoints,
            opacity: opacity,
            minComboCount: minComboCount,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedSweep(
        comboCount: Int,
        widthScale: Double,
        isReduceMotionEnabled: Bool
    ) -> MesoliteBoardSweepPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, comboCount >= clamped.minComboCount else {
            return MesoliteBoardSweepPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                bandWidthPoints: 0.0,
                opacity: 0.0
            )
        }

        let safeScale: Double
        if widthScale.isFinite {
            let bounded = min(max(widthScale, 0.5), 2.0)
            safeScale = bounded == 0.0 ? 0.5 : bounded
        } else if widthScale == .infinity {
            safeScale = 2.0
        } else {
            safeScale = 1.0
        }

        let resolvedWidth = Self.clampBandWidthPoints(clamped.bandWidthPoints * safeScale)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return MesoliteBoardSweepPlan(
                isVisible: true,
                style: .soft,
                durationSeconds: 0.0,
                bandWidthPoints: 0.0,
                opacity: clamped.opacity
            )
        }

        return MesoliteBoardSweepPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            bandWidthPoints: resolvedWidth,
            opacity: clamped.opacity
        )
    }
}

public struct MesoliteBoardSweepPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: MesoliteBoardSweepStyle
    public let durationSeconds: Double
    public let bandWidthPoints: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: MesoliteBoardSweepStyle,
        durationSeconds: Double,
        bandWidthPoints: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.bandWidthPoints = bandWidthPoints == 0.0 ? 0.0 : bandWidthPoints
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class MesoliteBoardSweepPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.mesoliteBoardSweepPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = MesoliteBoardSweepPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> MesoliteBoardSweepSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(MesoliteBoardSweepSettings.self, from: data) else {
            return MesoliteBoardSweepSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: MesoliteBoardSweepSettings) -> Result<Void, MesoliteBoardSweepError> {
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
