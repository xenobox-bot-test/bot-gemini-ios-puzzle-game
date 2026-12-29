import Foundation

public enum ZeoliteMatchAuraStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case soft
    case aura
    case ivory
}

public enum ZeoliteMatchAuraError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct ZeoliteMatchAuraSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.56
    public static let minDurationSeconds: Double = 0.1
    public static let maxDurationSeconds: Double = 2.6

    public static let defaultAuraSpread: Double = 4.8
    public static let minAuraSpread: Double = 0.6
    public static let maxAuraSpread: Double = 19.0

    public static let defaultOpacity: Double = 0.83
    public static let minOpacity: Double = 0.15
    public static let maxOpacity: Double = 1.0

    public static let defaultMinComboCount: Int = 3
    public static let minAllowedComboCount: Int = 1
    public static let maxAllowedComboCount: Int = 22

    public var isEnabled: Bool
    public var style: ZeoliteMatchAuraStyle
    public var durationSeconds: Double
    public var auraSpread: Double
    public var opacity: Double
    public var minComboCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: ZeoliteMatchAuraStyle = .soft,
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

    public func normalized() -> ZeoliteMatchAuraSettings {
        ZeoliteMatchAuraSettings(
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
    ) -> ZeoliteMatchAuraPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, comboCount >= clamped.minComboCount else {
            return ZeoliteMatchAuraPlan(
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
            return ZeoliteMatchAuraPlan(
                isVisible: true,
                style: .soft,
                durationSeconds: 0.0,
                auraSpread: clamped.auraSpread,
                opacity: clamped.opacity
            )
        }

        return ZeoliteMatchAuraPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            auraSpread: resolvedDimension,
            opacity: clamped.opacity
        )
    }
}

public struct ZeoliteMatchAuraPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: ZeoliteMatchAuraStyle
    public let durationSeconds: Double
    public let auraSpread: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: ZeoliteMatchAuraStyle,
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

public final class ZeoliteMatchAuraPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.zeoliteMatchAuraPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = ZeoliteMatchAuraPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> ZeoliteMatchAuraSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(ZeoliteMatchAuraSettings.self, from: data) else {
            return ZeoliteMatchAuraSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: ZeoliteMatchAuraSettings) -> Result<Void, ZeoliteMatchAuraError> {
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
