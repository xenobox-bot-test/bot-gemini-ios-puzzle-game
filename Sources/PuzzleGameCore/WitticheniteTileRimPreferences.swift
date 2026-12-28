import Foundation

public enum WitticheniteTileRimStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case subtle
    case crisp
    case bold
}

public enum WitticheniteTileRimError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct WitticheniteTileRimSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.54
    public static let minDurationSeconds: Double = 0.1
    public static let maxDurationSeconds: Double = 2.5

    public static let defaultRimThickness: Double = 3.5
    public static let minRimThickness: Double = 0.5
    public static let maxRimThickness: Double = 14.0

    public static let defaultOpacity: Double = 0.85
    public static let minOpacity: Double = 0.14
    public static let maxOpacity: Double = 1.0

    public static let defaultMinComboCount: Int = 3
    public static let minAllowedComboCount: Int = 1
    public static let maxAllowedComboCount: Int = 22

    public var isEnabled: Bool
    public var style: WitticheniteTileRimStyle
    public var durationSeconds: Double
    public var rimThickness: Double
    public var opacity: Double
    public var minComboCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: WitticheniteTileRimStyle = .subtle,
        durationSeconds: Double = Self.defaultDurationSeconds,
        rimThickness: Double = Self.defaultRimThickness,
        opacity: Double = Self.defaultOpacity,
        minComboCount: Int = Self.defaultMinComboCount,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.rimThickness = Self.clampRimThickness(rimThickness)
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

    public static func clampRimThickness(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxRimThickness }
            if value == -.infinity { return minRimThickness }
            return defaultRimThickness
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minRimThickness), maxRimThickness)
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

    public func normalized() -> WitticheniteTileRimSettings {
        WitticheniteTileRimSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            rimThickness: rimThickness,
            opacity: opacity,
            minComboCount: minComboCount,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedRim(
        comboCount: Int,
        scaleMultiplier: Double,
        isReduceMotionEnabled: Bool
    ) -> WitticheniteTileRimPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, comboCount >= clamped.minComboCount else {
            return WitticheniteTileRimPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                rimThickness: 0.0,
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

        let resolvedThickness = Self.clampRimThickness(clamped.rimThickness * safeMultiplier)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return WitticheniteTileRimPlan(
                isVisible: true,
                style: .subtle,
                durationSeconds: 0.0,
                rimThickness: clamped.rimThickness,
                opacity: clamped.opacity
            )
        }

        return WitticheniteTileRimPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            rimThickness: resolvedThickness,
            opacity: clamped.opacity
        )
    }
}

public struct WitticheniteTileRimPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: WitticheniteTileRimStyle
    public let durationSeconds: Double
    public let rimThickness: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: WitticheniteTileRimStyle,
        durationSeconds: Double,
        rimThickness: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.rimThickness = rimThickness == 0.0 ? 0.0 : rimThickness
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class WitticheniteTileRimPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.witticheniteTileRimPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = WitticheniteTileRimPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> WitticheniteTileRimSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(WitticheniteTileRimSettings.self, from: data) else {
            return WitticheniteTileRimSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: WitticheniteTileRimSettings) -> Result<Void, WitticheniteTileRimError> {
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
