import Foundation

public enum SerpentineBoardAuraStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case calm
    case aura
    case jade
}

public enum SerpentineBoardAuraError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct SerpentineBoardAuraSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.58
    public static let minDurationSeconds: Double = 0.1
    public static let maxDurationSeconds: Double = 2.6

    public static let defaultAuraSpread: Double = 4.8
    public static let minAuraSpread: Double = 0.6
    public static let maxAuraSpread: Double = 18.0

    public static let defaultOpacity: Double = 0.85
    public static let minOpacity: Double = 0.16
    public static let maxOpacity: Double = 1.0

    public static let defaultMinComboCount: Int = 2
    public static let minAllowedComboCount: Int = 1
    public static let maxAllowedComboCount: Int = 24

    public var isEnabled: Bool
    public var style: SerpentineBoardAuraStyle
    public var durationSeconds: Double
    public var auraSpread: Double
    public var opacity: Double
    public var minComboCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: SerpentineBoardAuraStyle = .calm,
        durationSeconds: Double = Self.defaultDurationSeconds,
        auraSpread: Double = Self.defaultAuraSpread,
        opacity: Double = Self.defaultOpacity,
        minComboCount: Int = Self.defaultMinComboCount,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.auraSpread = Self.clampAuraSpread(auraSpread)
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

    public static func clampAuraSpread(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxAuraSpread }
            if value == -.infinity { return minAuraSpread }
            return defaultAuraSpread
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minAuraSpread), maxAuraSpread)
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

    public func normalized() -> SerpentineBoardAuraSettings {
        SerpentineBoardAuraSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            auraSpread: auraSpread,
            opacity: opacity,
            minComboCount: minComboCount,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedAura(
        comboCount: Int,
        scaleMultiplier: Double,
        isReduceMotionEnabled: Bool
    ) -> SerpentineBoardAuraPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, comboCount >= clamped.minComboCount else {
            return SerpentineBoardAuraPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                auraSpread: 0.0,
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

        let resolvedDimension = Self.clampAuraSpread(clamped.auraSpread * safeMultiplier)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return SerpentineBoardAuraPlan(
                isVisible: true,
                style: .calm,
                durationSeconds: 0.0,
                auraSpread: clamped.auraSpread,
                opacity: clamped.opacity
            )
        }

        return SerpentineBoardAuraPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            auraSpread: resolvedDimension,
            opacity: clamped.opacity
        )
    }
}

public struct SerpentineBoardAuraPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: SerpentineBoardAuraStyle
    public let durationSeconds: Double
    public let auraSpread: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: SerpentineBoardAuraStyle,
        durationSeconds: Double,
        auraSpread: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.auraSpread = auraSpread == 0.0 ? 0.0 : auraSpread
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class SerpentineBoardAuraPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.serpentineBoardAuraPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = SerpentineBoardAuraPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> SerpentineBoardAuraSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(SerpentineBoardAuraSettings.self, from: data) else {
            return SerpentineBoardAuraSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: SerpentineBoardAuraSettings) -> Result<Void, SerpentineBoardAuraError> {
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
