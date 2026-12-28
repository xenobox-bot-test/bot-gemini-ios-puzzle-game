import Foundation

public enum VesuvianiteBonusRingStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case thin
    case ring
    case double
}

public enum VesuvianiteBonusRingError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct VesuvianiteBonusRingSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.5
    public static let minDurationSeconds: Double = 0.1
    public static let maxDurationSeconds: Double = 2.2

    public static let defaultRingRadius: Double = 22.0
    public static let minRingRadius: Double = 4.0
    public static let maxRingRadius: Double = 64.0

    public static let defaultOpacity: Double = 0.78
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinBonusTier: Int = 1
    public static let minAllowedBonusTier: Int = 1
    public static let maxAllowedBonusTier: Int = 10

    public var isEnabled: Bool
    public var style: VesuvianiteBonusRingStyle
    public var durationSeconds: Double
    public var ringRadius: Double
    public var opacity: Double
    public var minBonusTier: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: VesuvianiteBonusRingStyle = .thin,
        durationSeconds: Double = Self.defaultDurationSeconds,
        ringRadius: Double = Self.defaultRingRadius,
        opacity: Double = Self.defaultOpacity,
        minBonusTier: Int = Self.defaultMinBonusTier,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.ringRadius = Self.clampRingRadius(ringRadius)
        self.opacity = Self.clampOpacity(opacity)
        self.minBonusTier = Self.clampMinBonusTier(minBonusTier)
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

    public static func clampRingRadius(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxRingRadius }
            if value == -.infinity { return minRingRadius }
            return defaultRingRadius
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minRingRadius), maxRingRadius)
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

    public static func clampMinBonusTier(_ value: Int) -> Int {
        min(max(value, minAllowedBonusTier), maxAllowedBonusTier)
    }

    public func normalized() -> VesuvianiteBonusRingSettings {
        VesuvianiteBonusRingSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            ringRadius: ringRadius,
            opacity: opacity,
            minBonusTier: minBonusTier,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedRing(
        bonusTier: Int,
        radiusScale: Double,
        isReduceMotionEnabled: Bool
    ) -> VesuvianiteBonusRingPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, bonusTier >= clamped.minBonusTier else {
            return VesuvianiteBonusRingPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                ringRadius: 0.0,
                opacity: 0.0
            )
        }

        let safeScale: Double
        if radiusScale.isFinite {
            let normalizedScale = radiusScale == 0.0 ? 0.0 : radiusScale
            safeScale = min(max(normalizedScale, 0.5), 2.0)
        } else if radiusScale == .infinity {
            safeScale = 2.0
        } else if radiusScale == -.infinity {
            safeScale = 0.5
        } else {
            safeScale = 1.0
        }

        let resolvedRadius = Self.clampRingRadius(clamped.ringRadius * safeScale)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return VesuvianiteBonusRingPlan(
                isVisible: true,
                style: .thin,
                durationSeconds: 0.0,
                ringRadius: clamped.ringRadius,
                opacity: clamped.opacity
            )
        }

        return VesuvianiteBonusRingPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            ringRadius: resolvedRadius,
            opacity: clamped.opacity
        )
    }
}

public struct VesuvianiteBonusRingPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: VesuvianiteBonusRingStyle
    public let durationSeconds: Double
    public let ringRadius: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: VesuvianiteBonusRingStyle,
        durationSeconds: Double,
        ringRadius: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.ringRadius = ringRadius == 0.0 ? 0.0 : ringRadius
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class VesuvianiteBonusRingPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.vesuvianiteBonusRingPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = VesuvianiteBonusRingPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> VesuvianiteBonusRingSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(VesuvianiteBonusRingSettings.self, from: data) else {
            return VesuvianiteBonusRingSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: VesuvianiteBonusRingSettings) -> Result<Void, VesuvianiteBonusRingError> {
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
