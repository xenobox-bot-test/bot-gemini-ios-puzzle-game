import Foundation

public enum CryoliteMatchGlowStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case soft
    case glow
    case frost
}

public enum CryoliteMatchGlowError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct CryoliteMatchGlowSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.55
    public static let minDurationSeconds: Double = 0.1
    public static let maxDurationSeconds: Double = 2.6

    public static let defaultGlowRadius: Double = 4.4
    public static let minGlowRadius: Double = 0.6
    public static let maxGlowRadius: Double = 18.5

    public static let defaultOpacity: Double = 0.88
    public static let minOpacity: Double = 0.18
    public static let maxOpacity: Double = 1.0

    public static let defaultMinComboCount: Int = 3
    public static let minAllowedComboCount: Int = 1
    public static let maxAllowedComboCount: Int = 24

    public var isEnabled: Bool
    public var style: CryoliteMatchGlowStyle
    public var durationSeconds: Double
    public var glowRadius: Double
    public var opacity: Double
    public var minComboCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: CryoliteMatchGlowStyle = .soft,
        durationSeconds: Double = Self.defaultDurationSeconds,
        glowRadius: Double = Self.defaultGlowRadius,
        opacity: Double = Self.defaultOpacity,
        minComboCount: Int = Self.defaultMinComboCount,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.glowRadius = Self.clampGlowRadius(glowRadius)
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

    public static func clampMinComboCount(_ value: Int) -> Int {
        min(max(value, minAllowedComboCount), maxAllowedComboCount)
    }

    public func normalized() -> CryoliteMatchGlowSettings {
        CryoliteMatchGlowSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            glowRadius: glowRadius,
            opacity: opacity,
            minComboCount: minComboCount,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedGlow(
        comboCount: Int,
        scaleMultiplier: Double,
        isReduceMotionEnabled: Bool
    ) -> CryoliteMatchGlowPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, comboCount >= clamped.minComboCount else {
            return CryoliteMatchGlowPlan(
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

        let resolvedDimension = Self.clampGlowRadius(clamped.glowRadius * safeMultiplier)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return CryoliteMatchGlowPlan(
                isVisible: true,
                style: .soft,
                durationSeconds: 0.0,
                glowRadius: clamped.glowRadius,
                opacity: clamped.opacity
            )
        }

        return CryoliteMatchGlowPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            glowRadius: resolvedDimension,
            opacity: clamped.opacity
        )
    }
}

public struct CryoliteMatchGlowPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: CryoliteMatchGlowStyle
    public let durationSeconds: Double
    public let glowRadius: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: CryoliteMatchGlowStyle,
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

public final class CryoliteMatchGlowPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.cryoliteMatchGlowPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = CryoliteMatchGlowPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> CryoliteMatchGlowSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(CryoliteMatchGlowSettings.self, from: data) else {
            return CryoliteMatchGlowSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: CryoliteMatchGlowSettings) -> Result<Void, CryoliteMatchGlowError> {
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
