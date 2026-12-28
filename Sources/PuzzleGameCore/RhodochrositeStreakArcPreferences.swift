import Foundation

public enum RhodochrositeStreakArcStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case thin
    case curve
    case ribbon
}

public enum RhodochrositeStreakArcError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct RhodochrositeStreakArcSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.66
    public static let minDurationSeconds: Double = 0.14
    public static let maxDurationSeconds: Double = 3.0

    public static let defaultArcHeight: Double = 18.0
    public static let minArcHeight: Double = 4.0
    public static let maxArcHeight: Double = 60.0

    public static let defaultOpacity: Double = 0.78
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinStreakCount: Int = 3
    public static let minAllowedStreakCount: Int = 1
    public static let maxAllowedStreakCount: Int = 40

    public var isEnabled: Bool
    public var style: RhodochrositeStreakArcStyle
    public var durationSeconds: Double
    public var arcHeight: Double
    public var opacity: Double
    public var minStreakCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: RhodochrositeStreakArcStyle = .thin,
        durationSeconds: Double = Self.defaultDurationSeconds,
        arcHeight: Double = Self.defaultArcHeight,
        opacity: Double = Self.defaultOpacity,
        minStreakCount: Int = Self.defaultMinStreakCount,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.arcHeight = Self.clampArcHeight(arcHeight)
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

    public static func clampArcHeight(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxArcHeight }
            if value == -.infinity { return minArcHeight }
            return defaultArcHeight
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minArcHeight), maxArcHeight)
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

    public func normalized() -> RhodochrositeStreakArcSettings {
        RhodochrositeStreakArcSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            arcHeight: arcHeight,
            opacity: opacity,
            minStreakCount: minStreakCount,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedArc(
        streakCount: Int,
        scaleMultiplier: Double,
        isReduceMotionEnabled: Bool
    ) -> RhodochrositeStreakArcPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, streakCount >= clamped.minStreakCount else {
            return RhodochrositeStreakArcPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                arcHeight: 0.0,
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

        let resolvedHeight = Self.clampArcHeight(clamped.arcHeight * safeMultiplier)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return RhodochrositeStreakArcPlan(
                isVisible: true,
                style: .thin,
                durationSeconds: 0.0,
                arcHeight: clamped.arcHeight,
                opacity: clamped.opacity
            )
        }

        return RhodochrositeStreakArcPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            arcHeight: resolvedHeight,
            opacity: clamped.opacity
        )
    }
}

public struct RhodochrositeStreakArcPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: RhodochrositeStreakArcStyle
    public let durationSeconds: Double
    public let arcHeight: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: RhodochrositeStreakArcStyle,
        durationSeconds: Double,
        arcHeight: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.arcHeight = arcHeight == 0.0 ? 0.0 : arcHeight
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class RhodochrositeStreakArcPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.rhodochrositeStreakArcPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = RhodochrositeStreakArcPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> RhodochrositeStreakArcSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(RhodochrositeStreakArcSettings.self, from: data) else {
            return RhodochrositeStreakArcSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: RhodochrositeStreakArcSettings) -> Result<Void, RhodochrositeStreakArcError> {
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
