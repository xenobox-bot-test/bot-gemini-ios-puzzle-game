import Foundation

public enum AnthophylliteBoardGlowStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case soft
    case glow
    case umber
}

public enum AnthophylliteBoardGlowError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct AnthophylliteBoardGlowSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.56
    public static let minDurationSeconds: Double = 0.1
    public static let maxDurationSeconds: Double = 2.6

    public static let defaultGlowSpread: Double = 4.6
    public static let minGlowSpread: Double = 0.6
    public static let maxGlowSpread: Double = 19.0

    public static let defaultOpacity: Double = 0.85
    public static let minOpacity: Double = 0.16
    public static let maxOpacity: Double = 1.0

    public static let defaultMinComboCount: Int = 2
    public static let minAllowedComboCount: Int = 1
    public static let maxAllowedComboCount: Int = 24

    public var isEnabled: Bool
    public var style: AnthophylliteBoardGlowStyle
    public var durationSeconds: Double
    public var glowSpread: Double
    public var opacity: Double
    public var minComboCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: AnthophylliteBoardGlowStyle = .soft,
        durationSeconds: Double = Self.defaultDurationSeconds,
        glowSpread: Double = Self.defaultGlowSpread,
        opacity: Double = Self.defaultOpacity,
        minComboCount: Int = Self.defaultMinComboCount,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.glowSpread = Self.clampGlowSpread(glowSpread)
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

    public static func clampGlowSpread(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxGlowSpread }
            if value == -.infinity { return minGlowSpread }
            return defaultGlowSpread
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minGlowSpread), maxGlowSpread)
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

    public func normalized() -> AnthophylliteBoardGlowSettings {
        AnthophylliteBoardGlowSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            glowSpread: glowSpread,
            opacity: opacity,
            minComboCount: minComboCount,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedGlow(
        comboCount: Int,
        scaleMultiplier: Double,
        isReduceMotionEnabled: Bool
    ) -> AnthophylliteBoardGlowPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, comboCount >= clamped.minComboCount else {
            return AnthophylliteBoardGlowPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                glowSpread: 0.0,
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

        let resolvedDimension = Self.clampGlowSpread(clamped.glowSpread * safeMultiplier)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return AnthophylliteBoardGlowPlan(
                isVisible: true,
                style: .soft,
                durationSeconds: 0.0,
                glowSpread: clamped.glowSpread,
                opacity: clamped.opacity
            )
        }

        return AnthophylliteBoardGlowPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            glowSpread: resolvedDimension,
            opacity: clamped.opacity
        )
    }
}

public struct AnthophylliteBoardGlowPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: AnthophylliteBoardGlowStyle
    public let durationSeconds: Double
    public let glowSpread: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: AnthophylliteBoardGlowStyle,
        durationSeconds: Double,
        glowSpread: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.glowSpread = glowSpread == 0.0 ? 0.0 : glowSpread
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class AnthophylliteBoardGlowPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.anthophylliteBoardGlowPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = AnthophylliteBoardGlowPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> AnthophylliteBoardGlowSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(AnthophylliteBoardGlowSettings.self, from: data) else {
            return AnthophylliteBoardGlowSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: AnthophylliteBoardGlowSettings) -> Result<Void, AnthophylliteBoardGlowError> {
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
