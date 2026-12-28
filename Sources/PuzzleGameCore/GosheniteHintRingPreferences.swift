import Foundation

public enum GosheniteHintRingStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case thin
    case pulse
    case halo
}

public enum GosheniteHintRingError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct GosheniteHintRingSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.68
    public static let minDurationSeconds: Double = 0.18
    public static let maxDurationSeconds: Double = 2.4

    public static let defaultRadiusPoints: Double = 22.0
    public static let minRadiusPoints: Double = 6.0
    public static let maxRadiusPoints: Double = 60.0

    public static let defaultOpacity: Double = 0.74
    public static let minOpacity: Double = 0.15
    public static let maxOpacity: Double = 1.0

    public static let defaultIdleSecondsThreshold: Int = 5
    public static let minAllowedIdleSecondsThreshold: Int = 2
    public static let maxAllowedIdleSecondsThreshold: Int = 30

    public var isEnabled: Bool
    public var style: GosheniteHintRingStyle
    public var durationSeconds: Double
    public var radiusPoints: Double
    public var opacity: Double
    public var idleSecondsThreshold: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: GosheniteHintRingStyle = .thin,
        durationSeconds: Double = Self.defaultDurationSeconds,
        radiusPoints: Double = Self.defaultRadiusPoints,
        opacity: Double = Self.defaultOpacity,
        idleSecondsThreshold: Int = Self.defaultIdleSecondsThreshold,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.radiusPoints = Self.clampRadiusPoints(radiusPoints)
        self.opacity = Self.clampOpacity(opacity)
        self.idleSecondsThreshold = Self.clampIdleSecondsThreshold(idleSecondsThreshold)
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

    public static func clampIdleSecondsThreshold(_ value: Int) -> Int {
        min(max(value, minAllowedIdleSecondsThreshold), maxAllowedIdleSecondsThreshold)
    }

    public func normalized() -> GosheniteHintRingSettings {
        GosheniteHintRingSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            radiusPoints: radiusPoints,
            opacity: opacity,
            idleSecondsThreshold: idleSecondsThreshold,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedRing(
        idleSeconds: Int,
        radiusScale: Double,
        isReduceMotionEnabled: Bool
    ) -> GosheniteHintRingPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, idleSeconds >= clamped.idleSecondsThreshold else {
            return GosheniteHintRingPlan(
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
            return GosheniteHintRingPlan(
                isVisible: true,
                style: .thin,
                durationSeconds: 0.0,
                radiusPoints: clamped.radiusPoints,
                opacity: clamped.opacity
            )
        }

        return GosheniteHintRingPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            radiusPoints: resolvedRadius,
            opacity: clamped.opacity
        )
    }
}

public struct GosheniteHintRingPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: GosheniteHintRingStyle
    public let durationSeconds: Double
    public let radiusPoints: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: GosheniteHintRingStyle,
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

public final class GosheniteHintRingPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.gosheniteHintRingPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = GosheniteHintRingPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> GosheniteHintRingSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(GosheniteHintRingSettings.self, from: data) else {
            return GosheniteHintRingSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: GosheniteHintRingSettings) -> Result<Void, GosheniteHintRingError> {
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
