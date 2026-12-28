import Foundation

public enum BabingtoniteComboRimStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case faint
    case rim
    case bright
}

public enum BabingtoniteComboRimError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct BabingtoniteComboRimSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.5
    public static let minDurationSeconds: Double = 0.1
    public static let maxDurationSeconds: Double = 2.4

    public static let defaultRimThickness: Double = 3.5
    public static let minRimThickness: Double = 0.5
    public static let maxRimThickness: Double = 16.0

    public static let defaultOpacity: Double = 0.78
    public static let minOpacity: Double = 0.14
    public static let maxOpacity: Double = 1.0

    public static let defaultMinComboCount: Int = 2
    public static let minAllowedComboCount: Int = 1
    public static let maxAllowedComboCount: Int = 24

    public var isEnabled: Bool
    public var style: BabingtoniteComboRimStyle
    public var durationSeconds: Double
    public var rimThickness: Double
    public var opacity: Double
    public var minComboCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: BabingtoniteComboRimStyle = .faint,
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

    public func normalized() -> BabingtoniteComboRimSettings {
        BabingtoniteComboRimSettings(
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
    ) -> BabingtoniteComboRimPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, comboCount >= clamped.minComboCount else {
            return BabingtoniteComboRimPlan(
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
            return BabingtoniteComboRimPlan(
                isVisible: true,
                style: .faint,
                durationSeconds: 0.0,
                rimThickness: clamped.rimThickness,
                opacity: clamped.opacity
            )
        }

        return BabingtoniteComboRimPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            rimThickness: resolvedThickness,
            opacity: clamped.opacity
        )
    }
}

public struct BabingtoniteComboRimPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: BabingtoniteComboRimStyle
    public let durationSeconds: Double
    public let rimThickness: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: BabingtoniteComboRimStyle,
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

public final class BabingtoniteComboRimPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.babingtoniteComboRimPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = BabingtoniteComboRimPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> BabingtoniteComboRimSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(BabingtoniteComboRimSettings.self, from: data) else {
            return BabingtoniteComboRimSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: BabingtoniteComboRimSettings) -> Result<Void, BabingtoniteComboRimError> {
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
