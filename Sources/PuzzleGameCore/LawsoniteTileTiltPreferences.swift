import Foundation

public enum LawsoniteTileTiltStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case subtle
    case angled
    case dynamic
}

public enum LawsoniteTileTiltError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct LawsoniteTileTiltSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.26
    public static let minDurationSeconds: Double = 0.08
    public static let maxDurationSeconds: Double = 1.2

    public static let defaultMaxAngleDegrees: Double = 6.0
    public static let minMaxAngleDegrees: Double = 0.0
    public static let maxMaxAngleDegrees: Double = 24.0

    public static let defaultOpacity: Double = 0.9
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinTileTier: Int = 1
    public static let minAllowedTileTier: Int = 1
    public static let maxAllowedTileTier: Int = 12

    public var isEnabled: Bool
    public var style: LawsoniteTileTiltStyle
    public var durationSeconds: Double
    public var maxAngleDegrees: Double
    public var opacity: Double
    public var minTileTier: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: LawsoniteTileTiltStyle = .subtle,
        durationSeconds: Double = Self.defaultDurationSeconds,
        maxAngleDegrees: Double = Self.defaultMaxAngleDegrees,
        opacity: Double = Self.defaultOpacity,
        minTileTier: Int = Self.defaultMinTileTier,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.maxAngleDegrees = Self.clampMaxAngleDegrees(maxAngleDegrees)
        self.opacity = Self.clampOpacity(opacity)
        self.minTileTier = Self.clampMinTileTier(minTileTier)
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

    public static func clampMaxAngleDegrees(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxMaxAngleDegrees }
            if value == -.infinity { return minMaxAngleDegrees }
            return defaultMaxAngleDegrees
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minMaxAngleDegrees), maxMaxAngleDegrees)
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

    public static func clampMinTileTier(_ value: Int) -> Int {
        min(max(value, minAllowedTileTier), maxAllowedTileTier)
    }

    public func normalized() -> LawsoniteTileTiltSettings {
        LawsoniteTileTiltSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            maxAngleDegrees: maxAngleDegrees,
            opacity: opacity,
            minTileTier: minTileTier,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedTilt(
        tileTier: Int,
        angleScale: Double,
        isReduceMotionEnabled: Bool
    ) -> LawsoniteTileTiltPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, tileTier >= clamped.minTileTier else {
            return LawsoniteTileTiltPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                maxAngleDegrees: 0.0,
                opacity: 0.0
            )
        }

        let safeScale: Double
        if angleScale.isFinite {
            let bounded = min(max(angleScale, 0.5), 2.0)
            safeScale = bounded == 0.0 ? 0.5 : bounded
        } else if angleScale == .infinity {
            safeScale = 2.0
        } else {
            safeScale = 1.0
        }

        let resolvedAngle = Self.clampMaxAngleDegrees(clamped.maxAngleDegrees * safeScale)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return LawsoniteTileTiltPlan(
                isVisible: true,
                style: .subtle,
                durationSeconds: 0.0,
                maxAngleDegrees: 0.0,
                opacity: clamped.opacity
            )
        }

        return LawsoniteTileTiltPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            maxAngleDegrees: resolvedAngle,
            opacity: clamped.opacity
        )
    }
}

public struct LawsoniteTileTiltPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: LawsoniteTileTiltStyle
    public let durationSeconds: Double
    public let maxAngleDegrees: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: LawsoniteTileTiltStyle,
        durationSeconds: Double,
        maxAngleDegrees: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.maxAngleDegrees = maxAngleDegrees == 0.0 ? 0.0 : maxAngleDegrees
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class LawsoniteTileTiltPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.lawsoniteTileTiltPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = LawsoniteTileTiltPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> LawsoniteTileTiltSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(LawsoniteTileTiltSettings.self, from: data) else {
            return LawsoniteTileTiltSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: LawsoniteTileTiltSettings) -> Result<Void, LawsoniteTileTiltError> {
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
