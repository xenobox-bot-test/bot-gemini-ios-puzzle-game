import Foundation

public enum TiemanniteTileGlazeStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case soft
    case gloss
    case vivid
}

public enum TiemanniteTileGlazeError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct TiemanniteTileGlazeSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.58
    public static let minDurationSeconds: Double = 0.12
    public static let maxDurationSeconds: Double = 2.8

    public static let defaultGlazeRadius: Double = 6.5
    public static let minGlazeRadius: Double = 1.0
    public static let maxGlazeRadius: Double = 24.0

    public static let defaultOpacity: Double = 0.84
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinComboCount: Int = 2
    public static let minAllowedComboCount: Int = 1
    public static let maxAllowedComboCount: Int = 20

    public var isEnabled: Bool
    public var style: TiemanniteTileGlazeStyle
    public var durationSeconds: Double
    public var glazeRadius: Double
    public var opacity: Double
    public var minComboCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: TiemanniteTileGlazeStyle = .soft,
        durationSeconds: Double = Self.defaultDurationSeconds,
        glazeRadius: Double = Self.defaultGlazeRadius,
        opacity: Double = Self.defaultOpacity,
        minComboCount: Int = Self.defaultMinComboCount,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.glazeRadius = Self.clampGlazeRadius(glazeRadius)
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

    public static func clampGlazeRadius(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxGlazeRadius }
            if value == -.infinity { return minGlazeRadius }
            return defaultGlazeRadius
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minGlazeRadius), maxGlazeRadius)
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

    public func normalized() -> TiemanniteTileGlazeSettings {
        TiemanniteTileGlazeSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            glazeRadius: glazeRadius,
            opacity: opacity,
            minComboCount: minComboCount,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedGlaze(
        comboCount: Int,
        scaleMultiplier: Double,
        isReduceMotionEnabled: Bool
    ) -> TiemanniteTileGlazePlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, comboCount >= clamped.minComboCount else {
            return TiemanniteTileGlazePlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                glazeRadius: 0.0,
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

        let resolvedRadius = Self.clampGlazeRadius(clamped.glazeRadius * safeMultiplier)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return TiemanniteTileGlazePlan(
                isVisible: true,
                style: .soft,
                durationSeconds: 0.0,
                glazeRadius: clamped.glazeRadius,
                opacity: clamped.opacity
            )
        }

        return TiemanniteTileGlazePlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            glazeRadius: resolvedRadius,
            opacity: clamped.opacity
        )
    }
}

public struct TiemanniteTileGlazePlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: TiemanniteTileGlazeStyle
    public let durationSeconds: Double
    public let glazeRadius: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: TiemanniteTileGlazeStyle,
        durationSeconds: Double,
        glazeRadius: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.glazeRadius = glazeRadius == 0.0 ? 0.0 : glazeRadius
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class TiemanniteTileGlazePreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.tiemanniteTileGlazePreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = TiemanniteTileGlazePreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> TiemanniteTileGlazeSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(TiemanniteTileGlazeSettings.self, from: data) else {
            return TiemanniteTileGlazeSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: TiemanniteTileGlazeSettings) -> Result<Void, TiemanniteTileGlazeError> {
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
