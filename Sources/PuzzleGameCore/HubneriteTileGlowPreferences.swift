import Foundation

public enum HubneriteTileGlowStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case soft
    case glow
    case bronze
}

public enum HubneriteTileGlowError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct HubneriteTileGlowSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.48
    public static let minDurationSeconds: Double = 0.1
    public static let maxDurationSeconds: Double = 2.2

    public static let defaultGlowDepth: Double = 3.8
    public static let minGlowDepth: Double = 0.5
    public static let maxGlowDepth: Double = 16.0

    public static let defaultOpacity: Double = 0.78
    public static let minOpacity: Double = 0.12
    public static let maxOpacity: Double = 1.0

    public static let defaultMinComboCount: Int = 2
    public static let minAllowedComboCount: Int = 1
    public static let maxAllowedComboCount: Int = 24

    public var isEnabled: Bool
    public var style: HubneriteTileGlowStyle
    public var durationSeconds: Double
    public var glowDepth: Double
    public var opacity: Double
    public var minComboCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: HubneriteTileGlowStyle = .soft,
        durationSeconds: Double = Self.defaultDurationSeconds,
        glowDepth: Double = Self.defaultGlowDepth,
        opacity: Double = Self.defaultOpacity,
        minComboCount: Int = Self.defaultMinComboCount,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.glowDepth = Self.clampGlowDepth(glowDepth)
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

    public static func clampGlowDepth(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxGlowDepth }
            if value == -.infinity { return minGlowDepth }
            return defaultGlowDepth
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minGlowDepth), maxGlowDepth)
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

    public func normalized() -> HubneriteTileGlowSettings {
        HubneriteTileGlowSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            glowDepth: glowDepth,
            opacity: opacity,
            minComboCount: minComboCount,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedGlow(
        comboCount: Int,
        scaleMultiplier: Double,
        isReduceMotionEnabled: Bool
    ) -> HubneriteTileGlowPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, comboCount >= clamped.minComboCount else {
            return HubneriteTileGlowPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                glowDepth: 0.0,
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

        let resolvedDimension = Self.clampGlowDepth(clamped.glowDepth * safeMultiplier)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return HubneriteTileGlowPlan(
                isVisible: true,
                style: .soft,
                durationSeconds: 0.0,
                glowDepth: clamped.glowDepth,
                opacity: clamped.opacity
            )
        }

        return HubneriteTileGlowPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            glowDepth: resolvedDimension,
            opacity: clamped.opacity
        )
    }
}

public struct HubneriteTileGlowPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: HubneriteTileGlowStyle
    public let durationSeconds: Double
    public let glowDepth: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: HubneriteTileGlowStyle,
        durationSeconds: Double,
        glowDepth: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.glowDepth = glowDepth == 0.0 ? 0.0 : glowDepth
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class HubneriteTileGlowPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.hubneriteTileGlowPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = HubneriteTileGlowPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> HubneriteTileGlowSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(HubneriteTileGlowSettings.self, from: data) else {
            return HubneriteTileGlowSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: HubneriteTileGlowSettings) -> Result<Void, HubneriteTileGlowError> {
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
