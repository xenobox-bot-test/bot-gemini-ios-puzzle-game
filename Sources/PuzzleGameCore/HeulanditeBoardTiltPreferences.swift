import Foundation

public enum HeulanditeBoardTiltStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case gentle
    case lean
    case dynamic
}

public enum HeulanditeBoardTiltError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct HeulanditeBoardTiltSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.48
    public static let minDurationSeconds: Double = 0.1
    public static let maxDurationSeconds: Double = 2.4

    public static let defaultTiltDegrees: Double = 4.0
    public static let minTiltDegrees: Double = 0.5
    public static let maxTiltDegrees: Double = 16.0

    public static let defaultOpacity: Double = 0.76
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinMoveCount: Int = 2
    public static let minAllowedMoveCount: Int = 1
    public static let maxAllowedMoveCount: Int = 50

    public var isEnabled: Bool
    public var style: HeulanditeBoardTiltStyle
    public var durationSeconds: Double
    public var tiltDegrees: Double
    public var opacity: Double
    public var minMoveCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: HeulanditeBoardTiltStyle = .gentle,
        durationSeconds: Double = Self.defaultDurationSeconds,
        tiltDegrees: Double = Self.defaultTiltDegrees,
        opacity: Double = Self.defaultOpacity,
        minMoveCount: Int = Self.defaultMinMoveCount,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.tiltDegrees = Self.clampTiltDegrees(tiltDegrees)
        self.opacity = Self.clampOpacity(opacity)
        self.minMoveCount = Self.clampMinMoveCount(minMoveCount)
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

    public static func clampTiltDegrees(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxTiltDegrees }
            if value == -.infinity { return minTiltDegrees }
            return defaultTiltDegrees
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minTiltDegrees), maxTiltDegrees)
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

    public static func clampMinMoveCount(_ value: Int) -> Int {
        min(max(value, minAllowedMoveCount), maxAllowedMoveCount)
    }

    public func normalized() -> HeulanditeBoardTiltSettings {
        HeulanditeBoardTiltSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            tiltDegrees: tiltDegrees,
            opacity: opacity,
            minMoveCount: minMoveCount,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedTilt(
        moveCount: Int,
        scaleMultiplier: Double,
        isReduceMotionEnabled: Bool
    ) -> HeulanditeBoardTiltPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, moveCount >= clamped.minMoveCount else {
            return HeulanditeBoardTiltPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                tiltDegrees: 0.0,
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

        let resolvedDegrees = Self.clampTiltDegrees(clamped.tiltDegrees * safeMultiplier)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return HeulanditeBoardTiltPlan(
                isVisible: true,
                style: .gentle,
                durationSeconds: 0.0,
                tiltDegrees: 0.0,
                opacity: clamped.opacity
            )
        }

        return HeulanditeBoardTiltPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            tiltDegrees: resolvedDegrees,
            opacity: clamped.opacity
        )
    }
}

public struct HeulanditeBoardTiltPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: HeulanditeBoardTiltStyle
    public let durationSeconds: Double
    public let tiltDegrees: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: HeulanditeBoardTiltStyle,
        durationSeconds: Double,
        tiltDegrees: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.tiltDegrees = tiltDegrees == 0.0 ? 0.0 : tiltDegrees
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class HeulanditeBoardTiltPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.heulanditeBoardTiltPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = HeulanditeBoardTiltPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> HeulanditeBoardTiltSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(HeulanditeBoardTiltSettings.self, from: data) else {
            return HeulanditeBoardTiltSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: HeulanditeBoardTiltSettings) -> Result<Void, HeulanditeBoardTiltError> {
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
