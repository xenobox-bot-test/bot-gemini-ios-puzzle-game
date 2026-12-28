import Foundation

public enum CorundumLevelBadgeStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case staticBadge
    case shine
    case pulse
}

public enum CorundumLevelBadgeError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct CorundumLevelBadgeSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.65
    public static let minDurationSeconds: Double = 0.1
    public static let maxDurationSeconds: Double = 3.0

    public static let defaultBadgeScale: Double = 1.15
    public static let minBadgeScale: Double = 1.0
    public static let maxBadgeScale: Double = 1.8

    public static let defaultOpacity: Double = 0.92
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinLevelStep: Int = 1
    public static let minAllowedLevelStep: Int = 1
    public static let maxAllowedLevelStep: Int = 50

    public var isEnabled: Bool
    public var style: CorundumLevelBadgeStyle
    public var durationSeconds: Double
    public var badgeScale: Double
    public var opacity: Double
    public var minLevelStep: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: CorundumLevelBadgeStyle = .staticBadge,
        durationSeconds: Double = Self.defaultDurationSeconds,
        badgeScale: Double = Self.defaultBadgeScale,
        opacity: Double = Self.defaultOpacity,
        minLevelStep: Int = Self.defaultMinLevelStep,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.badgeScale = Self.clampBadgeScale(badgeScale)
        self.opacity = Self.clampOpacity(opacity)
        self.minLevelStep = Self.clampMinLevelStep(minLevelStep)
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

    public static func clampBadgeScale(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxBadgeScale }
            if value == -.infinity { return minBadgeScale }
            return defaultBadgeScale
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minBadgeScale), maxBadgeScale)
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

    public static func clampMinLevelStep(_ value: Int) -> Int {
        min(max(value, minAllowedLevelStep), maxAllowedLevelStep)
    }

    public func normalized() -> CorundumLevelBadgeSettings {
        CorundumLevelBadgeSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            badgeScale: badgeScale,
            opacity: opacity,
            minLevelStep: minLevelStep,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedBadge(
        levelStep: Int,
        scaleMultiplier: Double,
        isReduceMotionEnabled: Bool
    ) -> CorundumLevelBadgePlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, levelStep >= clamped.minLevelStep else {
            return CorundumLevelBadgePlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                badgeScale: 1.0,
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

        let resolvedScale = Self.clampBadgeScale(clamped.badgeScale * safeMultiplier)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return CorundumLevelBadgePlan(
                isVisible: true,
                style: .staticBadge,
                durationSeconds: 0.0,
                badgeScale: 1.0,
                opacity: clamped.opacity
            )
        }

        return CorundumLevelBadgePlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            badgeScale: resolvedScale,
            opacity: clamped.opacity
        )
    }
}

public struct CorundumLevelBadgePlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: CorundumLevelBadgeStyle
    public let durationSeconds: Double
    public let badgeScale: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: CorundumLevelBadgeStyle,
        durationSeconds: Double,
        badgeScale: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.badgeScale = badgeScale == 0.0 ? 0.0 : badgeScale
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class CorundumLevelBadgePreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.corundumLevelBadgePreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = CorundumLevelBadgePreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> CorundumLevelBadgeSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(CorundumLevelBadgeSettings.self, from: data) else {
            return CorundumLevelBadgeSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: CorundumLevelBadgeSettings) -> Result<Void, CorundumLevelBadgeError> {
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
