import Foundation

public enum BloodstoneScorePopStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case crisp
    case elastic
    case floatUp
}

public enum BloodstoneScorePopError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct BloodstoneScorePopSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.55
    public static let minDurationSeconds: Double = 0.15
    public static let maxDurationSeconds: Double = 1.8

    public static let defaultScalePeak: Double = 1.22
    public static let minScalePeak: Double = 1.0
    public static let maxScalePeak: Double = 1.6

    public static let defaultOpacity: Double = 0.94
    public static let minOpacity: Double = 0.3
    public static let maxOpacity: Double = 1.0

    public static let defaultMinScoreGain: Int = 20
    public static let minAllowedScoreGain: Int = 1
    public static let maxAllowedScoreGain: Int = 2000

    public var isEnabled: Bool
    public var style: BloodstoneScorePopStyle
    public var durationSeconds: Double
    public var scalePeak: Double
    public var opacity: Double
    public var minScoreGain: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: BloodstoneScorePopStyle = .crisp,
        durationSeconds: Double = Self.defaultDurationSeconds,
        scalePeak: Double = Self.defaultScalePeak,
        opacity: Double = Self.defaultOpacity,
        minScoreGain: Int = Self.defaultMinScoreGain,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.scalePeak = Self.clampScalePeak(scalePeak)
        self.opacity = Self.clampOpacity(opacity)
        self.minScoreGain = Self.clampMinScoreGain(minScoreGain)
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

    public static func clampScalePeak(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxScalePeak }
            if value == -.infinity { return minScalePeak }
            return defaultScalePeak
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minScalePeak), maxScalePeak)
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

    public static func clampMinScoreGain(_ value: Int) -> Int {
        min(max(value, minAllowedScoreGain), maxAllowedScoreGain)
    }

    public func normalized() -> BloodstoneScorePopSettings {
        BloodstoneScorePopSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            scalePeak: scalePeak,
            opacity: opacity,
            minScoreGain: minScoreGain,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedPop(
        scoreGain: Int,
        durationScale: Double,
        isReduceMotionEnabled: Bool
    ) -> BloodstoneScorePopPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, scoreGain >= clamped.minScoreGain else {
            return BloodstoneScorePopPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                scalePeak: 1.0,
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
            return BloodstoneScorePopPlan(
                isVisible: true,
                style: .crisp,
                durationSeconds: 0.0,
                scalePeak: 1.0,
                opacity: clamped.opacity
            )
        }

        return BloodstoneScorePopPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: resolvedDuration,
            scalePeak: clamped.scalePeak,
            opacity: clamped.opacity
        )
    }
}

public struct BloodstoneScorePopPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: BloodstoneScorePopStyle
    public let durationSeconds: Double
    public let scalePeak: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: BloodstoneScorePopStyle,
        durationSeconds: Double,
        scalePeak: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.scalePeak = scalePeak == 0.0 ? 0.0 : scalePeak
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class BloodstoneScorePopPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.bloodstoneScorePopPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = BloodstoneScorePopPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> BloodstoneScorePopSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(BloodstoneScorePopSettings.self, from: data) else {
            return BloodstoneScorePopSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: BloodstoneScorePopSettings) -> Result<Void, BloodstoneScorePopError> {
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
