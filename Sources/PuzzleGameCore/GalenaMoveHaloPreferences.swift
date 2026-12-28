import Foundation

public enum GalenaMoveHaloStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case thin
    case ring
    case flare
}

public enum GalenaMoveHaloError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct GalenaMoveHaloSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.36
    public static let minDurationSeconds: Double = 0.08
    public static let maxDurationSeconds: Double = 1.6

    public static let defaultRadiusPoints: Double = 12.0
    public static let minRadiusPoints: Double = 0.0
    public static let maxRadiusPoints: Double = 40.0

    public static let defaultOpacity: Double = 0.74
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinMoveStreak: Int = 2
    public static let minAllowedMoveStreak: Int = 1
    public static let maxAllowedMoveStreak: Int = 10

    public var isEnabled: Bool
    public var style: GalenaMoveHaloStyle
    public var durationSeconds: Double
    public var radiusPoints: Double
    public var opacity: Double
    public var minMoveStreak: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: GalenaMoveHaloStyle = .thin,
        durationSeconds: Double = Self.defaultDurationSeconds,
        radiusPoints: Double = Self.defaultRadiusPoints,
        opacity: Double = Self.defaultOpacity,
        minMoveStreak: Int = Self.defaultMinMoveStreak,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.radiusPoints = Self.clampRadiusPoints(radiusPoints)
        self.opacity = Self.clampOpacity(opacity)
        self.minMoveStreak = Self.clampMinMoveStreak(minMoveStreak)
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

    public static func clampRadiusPoints(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxRadiusPoints }
            if value == -.infinity { return minRadiusPoints }
            return defaultRadiusPoints
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minRadiusPoints), maxRadiusPoints)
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

    public static func clampMinMoveStreak(_ value: Int) -> Int {
        min(max(value, minAllowedMoveStreak), maxAllowedMoveStreak)
    }

    public func normalized() -> GalenaMoveHaloSettings {
        GalenaMoveHaloSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            radiusPoints: radiusPoints,
            opacity: opacity,
            minMoveStreak: minMoveStreak,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedHalo(
        moveStreak: Int,
        radiusScale: Double,
        isReduceMotionEnabled: Bool
    ) -> GalenaMoveHaloPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, moveStreak >= clamped.minMoveStreak else {
            return GalenaMoveHaloPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                radiusPoints: 0.0,
                opacity: 0.0
            )
        }

        let safeScale: Double
        if radiusScale.isFinite {
            let bounded = min(max(radiusScale, 0.5), 2.0)
            safeScale = bounded == 0.0 ? 0.5 : bounded
        } else if radiusScale == .infinity {
            safeScale = 2.0
        } else {
            safeScale = 1.0
        }

        let resolvedRadius = Self.clampRadiusPoints(clamped.radiusPoints * safeScale)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return GalenaMoveHaloPlan(
                isVisible: true,
                style: .thin,
                durationSeconds: 0.0,
                radiusPoints: 0.0,
                opacity: clamped.opacity
            )
        }

        return GalenaMoveHaloPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            radiusPoints: resolvedRadius,
            opacity: clamped.opacity
        )
    }
}

public struct GalenaMoveHaloPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: GalenaMoveHaloStyle
    public let durationSeconds: Double
    public let radiusPoints: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: GalenaMoveHaloStyle,
        durationSeconds: Double,
        radiusPoints: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.radiusPoints = radiusPoints == 0.0 ? 0.0 : radiusPoints
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class GalenaMoveHaloPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.galenaMoveHaloPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = GalenaMoveHaloPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> GalenaMoveHaloSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(GalenaMoveHaloSettings.self, from: data) else {
            return GalenaMoveHaloSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: GalenaMoveHaloSettings) -> Result<Void, GalenaMoveHaloError> {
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
