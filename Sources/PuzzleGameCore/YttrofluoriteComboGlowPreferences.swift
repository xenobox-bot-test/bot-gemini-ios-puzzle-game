import Foundation

public enum YttrofluoriteComboGlowStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case soft
    case glow
    case radiant
}

public enum YttrofluoriteComboGlowError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct YttrofluoriteComboGlowSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.62
    public static let minDurationSeconds: Double = 0.12
    public static let maxDurationSeconds: Double = 2.9

    public static let defaultGlowSpread: Double = 7.0
    public static let minGlowSpread: Double = 1.2
    public static let maxGlowSpread: Double = 26.0

    public static let defaultOpacity: Double = 0.82
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinComboCount: Int = 2
    public static let minAllowedComboCount: Int = 1
    public static let maxAllowedComboCount: Int = 20

    public var isEnabled: Bool
    public var style: YttrofluoriteComboGlowStyle
    public var durationSeconds: Double
    public var glowSpread: Double
    public var opacity: Double
    public var minComboCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: YttrofluoriteComboGlowStyle = .soft,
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

    public func normalized() -> YttrofluoriteComboGlowSettings {
        YttrofluoriteComboGlowSettings(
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
    ) -> YttrofluoriteComboGlowPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, comboCount >= clamped.minComboCount else {
            return YttrofluoriteComboGlowPlan(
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

        let resolvedSpread = Self.clampGlowSpread(clamped.glowSpread * safeMultiplier)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return YttrofluoriteComboGlowPlan(
                isVisible: true,
                style: .soft,
                durationSeconds: 0.0,
                glowSpread: clamped.glowSpread,
                opacity: clamped.opacity
            )
        }

        return YttrofluoriteComboGlowPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            glowSpread: resolvedSpread,
            opacity: clamped.opacity
        )
    }
}

public struct YttrofluoriteComboGlowPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: YttrofluoriteComboGlowStyle
    public let durationSeconds: Double
    public let glowSpread: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: YttrofluoriteComboGlowStyle,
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

public final class YttrofluoriteComboGlowPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.yttrofluoriteComboGlowPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = YttrofluoriteComboGlowPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> YttrofluoriteComboGlowSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(YttrofluoriteComboGlowSettings.self, from: data) else {
            return YttrofluoriteComboGlowSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: YttrofluoriteComboGlowSettings) -> Result<Void, YttrofluoriteComboGlowError> {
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
