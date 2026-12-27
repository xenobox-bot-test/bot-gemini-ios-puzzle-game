import Foundation

public enum BenitoiteStarBurstStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case radial
    case sparkle
    case nova
}

public enum BenitoiteStarBurstError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct BenitoiteStarBurstSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.65
    public static let minDurationSeconds: Double = 0.2
    public static let maxDurationSeconds: Double = 2.0

    public static let defaultRadiusPoints: Double = 32.0
    public static let minRadiusPoints: Double = 8.0
    public static let maxRadiusPoints: Double = 84.0

    public static let defaultOpacity: Double = 0.88
    public static let minOpacity: Double = 0.2
    public static let maxOpacity: Double = 1.0

    public static let defaultRayCount: Int = 8
    public static let minAllowedRayCount: Int = 4
    public static let maxAllowedRayCount: Int = 16

    public var isEnabled: Bool
    public var style: BenitoiteStarBurstStyle
    public var durationSeconds: Double
    public var radiusPoints: Double
    public var opacity: Double
    public var rayCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: BenitoiteStarBurstStyle = .radial,
        durationSeconds: Double = Self.defaultDurationSeconds,
        radiusPoints: Double = Self.defaultRadiusPoints,
        opacity: Double = Self.defaultOpacity,
        rayCount: Int = Self.defaultRayCount,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.radiusPoints = Self.clampRadiusPoints(radiusPoints)
        self.opacity = Self.clampOpacity(opacity)
        self.rayCount = Self.clampRayCount(rayCount)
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

    public static func clampRayCount(_ value: Int) -> Int {
        min(max(value, minAllowedRayCount), maxAllowedRayCount)
    }

    public func normalized() -> BenitoiteStarBurstSettings {
        BenitoiteStarBurstSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            radiusPoints: radiusPoints,
            opacity: opacity,
            rayCount: rayCount,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedBurst(
        burstScale: Double,
        isReduceMotionEnabled: Bool
    ) -> BenitoiteStarBurstPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off else {
            return BenitoiteStarBurstPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                radiusPoints: 0.0,
                opacity: 0.0,
                rayCount: 0
            )
        }

        let safeScale: Double
        if burstScale.isFinite {
            let bounded = min(max(burstScale, 0.5), 2.0)
            safeScale = bounded == 0.0 ? 0.5 : bounded
        } else if burstScale == .infinity {
            safeScale = 2.0
        } else {
            safeScale = 1.0
        }

        let resolvedRadius = Self.clampRadiusPoints(clamped.radiusPoints * safeScale)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return BenitoiteStarBurstPlan(
                isVisible: true,
                style: .sparkle,
                durationSeconds: 0.0,
                radiusPoints: 0.0,
                opacity: clamped.opacity,
                rayCount: Self.minAllowedRayCount
            )
        }

        return BenitoiteStarBurstPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            radiusPoints: resolvedRadius,
            opacity: clamped.opacity,
            rayCount: clamped.rayCount
        )
    }
}

public struct BenitoiteStarBurstPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: BenitoiteStarBurstStyle
    public let durationSeconds: Double
    public let radiusPoints: Double
    public let opacity: Double
    public let rayCount: Int

    public init(
        isVisible: Bool,
        style: BenitoiteStarBurstStyle,
        durationSeconds: Double,
        radiusPoints: Double,
        opacity: Double,
        rayCount: Int
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.radiusPoints = radiusPoints == 0.0 ? 0.0 : radiusPoints
        self.opacity = opacity == 0.0 ? 0.0 : opacity
        self.rayCount = max(rayCount, 0)
    }
}

public final class BenitoiteStarBurstPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.benitoiteStarBurstPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = BenitoiteStarBurstPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> BenitoiteStarBurstSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(BenitoiteStarBurstSettings.self, from: data) else {
            return BenitoiteStarBurstSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: BenitoiteStarBurstSettings) -> Result<Void, BenitoiteStarBurstError> {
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
