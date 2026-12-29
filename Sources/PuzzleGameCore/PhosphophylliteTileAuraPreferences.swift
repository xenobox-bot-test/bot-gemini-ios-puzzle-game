import Foundation

public enum PhosphophylliteTileAuraStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case mild
    case aura
    case aqua
}

public enum PhosphophylliteTileAuraError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct PhosphophylliteTileAuraSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.51
    public static let minDurationSeconds: Double = 0.1
    public static let maxDurationSeconds: Double = 2.4

    public static let defaultAuraRadius: Double = 4.1
    public static let minAuraRadius: Double = 0.5
    public static let maxAuraRadius: Double = 17.0

    public static let defaultOpacity: Double = 0.85
    public static let minOpacity: Double = 0.16
    public static let maxOpacity: Double = 1.0

    public static let defaultMinComboCount: Int = 3
    public static let minAllowedComboCount: Int = 1
    public static let maxAllowedComboCount: Int = 21

    public var isEnabled: Bool
    public var style: PhosphophylliteTileAuraStyle
    public var durationSeconds: Double
    public var auraRadius: Double
    public var opacity: Double
    public var minComboCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: PhosphophylliteTileAuraStyle = .mild,
        durationSeconds: Double = Self.defaultDurationSeconds,
        auraRadius: Double = Self.defaultAuraRadius,
        opacity: Double = Self.defaultOpacity,
        minComboCount: Int = Self.defaultMinComboCount,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.auraRadius = Self.clampAuraRadius(auraRadius)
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

    public static func clampAuraRadius(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxAuraRadius }
            if value == -.infinity { return minAuraRadius }
            return defaultAuraRadius
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minAuraRadius), maxAuraRadius)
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

    public func normalized() -> PhosphophylliteTileAuraSettings {
        PhosphophylliteTileAuraSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            auraRadius: auraRadius,
            opacity: opacity,
            minComboCount: minComboCount,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedAura(
        comboCount: Int,
        scaleMultiplier: Double,
        isReduceMotionEnabled: Bool
    ) -> PhosphophylliteTileAuraPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, comboCount >= clamped.minComboCount else {
            return PhosphophylliteTileAuraPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                auraRadius: 0.0,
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

        let resolvedDimension = Self.clampAuraRadius(clamped.auraRadius * safeMultiplier)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return PhosphophylliteTileAuraPlan(
                isVisible: true,
                style: .mild,
                durationSeconds: 0.0,
                auraRadius: clamped.auraRadius,
                opacity: clamped.opacity
            )
        }

        return PhosphophylliteTileAuraPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            auraRadius: resolvedDimension,
            opacity: clamped.opacity
        )
    }
}

public struct PhosphophylliteTileAuraPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: PhosphophylliteTileAuraStyle
    public let durationSeconds: Double
    public let auraRadius: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: PhosphophylliteTileAuraStyle,
        durationSeconds: Double,
        auraRadius: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.auraRadius = auraRadius == 0.0 ? 0.0 : auraRadius
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class PhosphophylliteTileAuraPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.phosphophylliteTileAuraPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = PhosphophylliteTileAuraPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> PhosphophylliteTileAuraSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(PhosphophylliteTileAuraSettings.self, from: data) else {
            return PhosphophylliteTileAuraSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: PhosphophylliteTileAuraSettings) -> Result<Void, PhosphophylliteTileAuraError> {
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
