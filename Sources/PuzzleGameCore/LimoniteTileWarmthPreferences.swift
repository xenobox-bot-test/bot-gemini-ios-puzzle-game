import Foundation

public enum LimoniteTileWarmthStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case soft
    case amber
    case glow
}

public enum LimoniteTileWarmthError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct LimoniteTileWarmthSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.62
    public static let minDurationSeconds: Double = 0.1
    public static let maxDurationSeconds: Double = 2.8

    public static let defaultWarmthIntensity: Double = 0.55
    public static let minWarmthIntensity: Double = 0.05
    public static let maxWarmthIntensity: Double = 1.0

    public static let defaultOpacity: Double = 0.74
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinStreakCount: Int = 2
    public static let minAllowedStreakCount: Int = 1
    public static let maxAllowedStreakCount: Int = 25

    public var isEnabled: Bool
    public var style: LimoniteTileWarmthStyle
    public var durationSeconds: Double
    public var warmthIntensity: Double
    public var opacity: Double
    public var minStreakCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: LimoniteTileWarmthStyle = .soft,
        durationSeconds: Double = Self.defaultDurationSeconds,
        warmthIntensity: Double = Self.defaultWarmthIntensity,
        opacity: Double = Self.defaultOpacity,
        minStreakCount: Int = Self.defaultMinStreakCount,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.warmthIntensity = Self.clampWarmthIntensity(warmthIntensity)
        self.opacity = Self.clampOpacity(opacity)
        self.minStreakCount = Self.clampMinStreakCount(minStreakCount)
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

    public static func clampWarmthIntensity(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxWarmthIntensity }
            if value == -.infinity { return minWarmthIntensity }
            return defaultWarmthIntensity
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minWarmthIntensity), maxWarmthIntensity)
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

    public static func clampMinStreakCount(_ value: Int) -> Int {
        min(max(value, minAllowedStreakCount), maxAllowedStreakCount)
    }

    public func normalized() -> LimoniteTileWarmthSettings {
        LimoniteTileWarmthSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            warmthIntensity: warmthIntensity,
            opacity: opacity,
            minStreakCount: minStreakCount,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedWarmth(
        streakCount: Int,
        intensityScale: Double,
        isReduceMotionEnabled: Bool
    ) -> LimoniteTileWarmthPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, streakCount >= clamped.minStreakCount else {
            return LimoniteTileWarmthPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                warmthIntensity: 0.0,
                opacity: 0.0
            )
        }

        let safeScale: Double
        if intensityScale.isFinite {
            let normalizedScale = intensityScale == 0.0 ? 0.0 : intensityScale
            safeScale = min(max(normalizedScale, 0.5), 2.0)
        } else if intensityScale == .infinity {
            safeScale = 2.0
        } else if intensityScale == -.infinity {
            safeScale = 0.5
        } else {
            safeScale = 1.0
        }

        let resolvedIntensity = Self.clampWarmthIntensity(clamped.warmthIntensity * safeScale)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return LimoniteTileWarmthPlan(
                isVisible: true,
                style: .soft,
                durationSeconds: 0.0,
                warmthIntensity: clamped.warmthIntensity,
                opacity: clamped.opacity
            )
        }

        return LimoniteTileWarmthPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            warmthIntensity: resolvedIntensity,
            opacity: clamped.opacity
        )
    }
}

public struct LimoniteTileWarmthPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: LimoniteTileWarmthStyle
    public let durationSeconds: Double
    public let warmthIntensity: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: LimoniteTileWarmthStyle,
        durationSeconds: Double,
        warmthIntensity: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.warmthIntensity = warmthIntensity == 0.0 ? 0.0 : warmthIntensity
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class LimoniteTileWarmthPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.limoniteTileWarmthPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = LimoniteTileWarmthPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> LimoniteTileWarmthSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(LimoniteTileWarmthSettings.self, from: data) else {
            return LimoniteTileWarmthSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: LimoniteTileWarmthSettings) -> Result<Void, LimoniteTileWarmthError> {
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
