import Foundation

public enum FrankliniteStreakGlowStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case soft
    case bright
    case flare
}

public enum FrankliniteStreakGlowError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct FrankliniteStreakGlowSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.64
    public static let minDurationSeconds: Double = 0.12
    public static let maxDurationSeconds: Double = 3.0

    public static let defaultGlowRadius: Double = 12.0
    public static let minGlowRadius: Double = 2.0
    public static let maxGlowRadius: Double = 40.0

    public static let defaultOpacity: Double = 0.76
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinStreakCount: Int = 3
    public static let minAllowedStreakCount: Int = 1
    public static let maxAllowedStreakCount: Int = 40

    public var isEnabled: Bool
    public var style: FrankliniteStreakGlowStyle
    public var durationSeconds: Double
    public var glowRadius: Double
    public var opacity: Double
    public var minStreakCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: FrankliniteStreakGlowStyle = .soft,
        durationSeconds: Double = Self.defaultDurationSeconds,
        glowRadius: Double = Self.defaultGlowRadius,
        opacity: Double = Self.defaultOpacity,
        minStreakCount: Int = Self.defaultMinStreakCount,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.glowRadius = Self.clampGlowRadius(glowRadius)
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

    public static func clampGlowRadius(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxGlowRadius }
            if value == -.infinity { return minGlowRadius }
            return defaultGlowRadius
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minGlowRadius), maxGlowRadius)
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

    public func normalized() -> FrankliniteStreakGlowSettings {
        FrankliniteStreakGlowSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            glowRadius: glowRadius,
            opacity: opacity,
            minStreakCount: minStreakCount,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedGlow(
        streakCount: Int,
        scaleMultiplier: Double,
        isReduceMotionEnabled: Bool
    ) -> FrankliniteStreakGlowPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, streakCount >= clamped.minStreakCount else {
            return FrankliniteStreakGlowPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                glowRadius: 0.0,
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

        let resolvedRadius = Self.clampGlowRadius(clamped.glowRadius * safeMultiplier)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return FrankliniteStreakGlowPlan(
                isVisible: true,
                style: .soft,
                durationSeconds: 0.0,
                glowRadius: clamped.glowRadius,
                opacity: clamped.opacity
            )
        }

        return FrankliniteStreakGlowPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            glowRadius: resolvedRadius,
            opacity: clamped.opacity
        )
    }
}

public struct FrankliniteStreakGlowPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: FrankliniteStreakGlowStyle
    public let durationSeconds: Double
    public let glowRadius: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: FrankliniteStreakGlowStyle,
        durationSeconds: Double,
        glowRadius: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.glowRadius = glowRadius == 0.0 ? 0.0 : glowRadius
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class FrankliniteStreakGlowPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.frankliniteStreakGlowPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = FrankliniteStreakGlowPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> FrankliniteStreakGlowSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(FrankliniteStreakGlowSettings.self, from: data) else {
            return FrankliniteStreakGlowSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: FrankliniteStreakGlowSettings) -> Result<Void, FrankliniteStreakGlowError> {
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
