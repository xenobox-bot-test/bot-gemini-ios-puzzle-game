import Foundation

public enum SideriteMatchRingStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case thin
    case ring
    case ochre
}

public enum SideriteMatchRingError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct SideriteMatchRingSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.52
    public static let minDurationSeconds: Double = 0.1
    public static let maxDurationSeconds: Double = 2.4

    public static let defaultRingRadius: Double = 4.2
    public static let minRingRadius: Double = 0.5
    public static let maxRingRadius: Double = 17.0

    public static let defaultOpacity: Double = 0.83
    public static let minOpacity: Double = 0.15
    public static let maxOpacity: Double = 1.0

    public static let defaultMinComboCount: Int = 3
    public static let minAllowedComboCount: Int = 1
    public static let maxAllowedComboCount: Int = 22

    public var isEnabled: Bool
    public var style: SideriteMatchRingStyle
    public var durationSeconds: Double
    public var ringRadius: Double
    public var opacity: Double
    public var minComboCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: SideriteMatchRingStyle = .thin,
        durationSeconds: Double = Self.defaultDurationSeconds,
        ringRadius: Double = Self.defaultRingRadius,
        opacity: Double = Self.defaultOpacity,
        minComboCount: Int = Self.defaultMinComboCount,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.ringRadius = Self.clampRingRadius(ringRadius)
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

    public static func clampMinComboCount(_ value: Int) -> Int {
        min(max(value, minAllowedComboCount), maxAllowedComboCount)
    }

    public func normalized() -> SideriteMatchRingSettings {
        SideriteMatchRingSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            ringRadius: ringRadius,
            opacity: opacity,
            minComboCount: minComboCount,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedRing(
        comboCount: Int,
        scaleMultiplier: Double,
        isReduceMotionEnabled: Bool
    ) -> SideriteMatchRingPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, comboCount >= clamped.minComboCount else {
            return SideriteMatchRingPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                ringRadius: 0.0,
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

        let resolvedDimension = Self.clampRingRadius(clamped.ringRadius * safeMultiplier)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return SideriteMatchRingPlan(
                isVisible: true,
                style: .thin,
                durationSeconds: 0.0,
                ringRadius: clamped.ringRadius,
                opacity: clamped.opacity
            )
        }

        return SideriteMatchRingPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            ringRadius: resolvedDimension,
            opacity: clamped.opacity
        )
    }
}

public struct SideriteMatchRingPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: SideriteMatchRingStyle
    public let durationSeconds: Double
    public let ringRadius: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: SideriteMatchRingStyle,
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

public final class SideriteMatchRingPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.sideriteMatchRingPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = SideriteMatchRingPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> SideriteMatchRingSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(SideriteMatchRingSettings.self, from: data) else {
            return SideriteMatchRingSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: SideriteMatchRingSettings) -> Result<Void, SideriteMatchRingError> {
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
