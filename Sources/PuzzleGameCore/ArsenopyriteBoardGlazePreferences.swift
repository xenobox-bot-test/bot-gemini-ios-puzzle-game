import Foundation

public enum ArsenopyriteBoardGlazeStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case soft
    case glaze
    case polished
}

public enum ArsenopyriteBoardGlazeError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct ArsenopyriteBoardGlazeSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.58
    public static let minDurationSeconds: Double = 0.12
    public static let maxDurationSeconds: Double = 2.6

    public static let defaultGlazeThickness: Double = 4.0
    public static let minGlazeThickness: Double = 0.6
    public static let maxGlazeThickness: Double = 18.0

    public static let defaultOpacity: Double = 0.78
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinComboCount: Int = 2
    public static let minAllowedComboCount: Int = 1
    public static let maxAllowedComboCount: Int = 20

    public var isEnabled: Bool
    public var style: ArsenopyriteBoardGlazeStyle
    public var durationSeconds: Double
    public var glazeThickness: Double
    public var opacity: Double
    public var minComboCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: ArsenopyriteBoardGlazeStyle = .soft,
        durationSeconds: Double = Self.defaultDurationSeconds,
        glazeThickness: Double = Self.defaultGlazeThickness,
        opacity: Double = Self.defaultOpacity,
        minComboCount: Int = Self.defaultMinComboCount,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.glazeThickness = Self.clampGlazeThickness(glazeThickness)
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

    public static func clampGlazeThickness(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxGlazeThickness }
            if value == -.infinity { return minGlazeThickness }
            return defaultGlazeThickness
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minGlazeThickness), maxGlazeThickness)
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

    public func normalized() -> ArsenopyriteBoardGlazeSettings {
        ArsenopyriteBoardGlazeSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            glazeThickness: glazeThickness,
            opacity: opacity,
            minComboCount: minComboCount,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedGlaze(
        comboCount: Int,
        scaleMultiplier: Double,
        isReduceMotionEnabled: Bool
    ) -> ArsenopyriteBoardGlazePlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, comboCount >= clamped.minComboCount else {
            return ArsenopyriteBoardGlazePlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                glazeThickness: 0.0,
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

        let resolvedThickness = Self.clampGlazeThickness(clamped.glazeThickness * safeMultiplier)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return ArsenopyriteBoardGlazePlan(
                isVisible: true,
                style: .soft,
                durationSeconds: 0.0,
                glazeThickness: clamped.glazeThickness,
                opacity: clamped.opacity
            )
        }

        return ArsenopyriteBoardGlazePlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            glazeThickness: resolvedThickness,
            opacity: clamped.opacity
        )
    }
}

public struct ArsenopyriteBoardGlazePlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: ArsenopyriteBoardGlazeStyle
    public let durationSeconds: Double
    public let glazeThickness: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: ArsenopyriteBoardGlazeStyle,
        durationSeconds: Double,
        glazeThickness: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.glazeThickness = glazeThickness == 0.0 ? 0.0 : glazeThickness
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class ArsenopyriteBoardGlazePreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.arsenopyriteBoardGlazePreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = ArsenopyriteBoardGlazePreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> ArsenopyriteBoardGlazeSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(ArsenopyriteBoardGlazeSettings.self, from: data) else {
            return ArsenopyriteBoardGlazeSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: ArsenopyriteBoardGlazeSettings) -> Result<Void, ArsenopyriteBoardGlazeError> {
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
