import Foundation

public enum HedenbergiteBoardSheenStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case matte
    case sheen
    case olive
}

public enum HedenbergiteBoardSheenError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct HedenbergiteBoardSheenSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.46
    public static let minDurationSeconds: Double = 0.1
    public static let maxDurationSeconds: Double = 2.1

    public static let defaultSheenRadius: Double = 3.6
    public static let minSheenRadius: Double = 0.4
    public static let maxSheenRadius: Double = 15.0

    public static let defaultOpacity: Double = 0.76
    public static let minOpacity: Double = 0.12
    public static let maxOpacity: Double = 1.0

    public static let defaultMinComboCount: Int = 2
    public static let minAllowedComboCount: Int = 1
    public static let maxAllowedComboCount: Int = 24

    public var isEnabled: Bool
    public var style: HedenbergiteBoardSheenStyle
    public var durationSeconds: Double
    public var sheenRadius: Double
    public var opacity: Double
    public var minComboCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: HedenbergiteBoardSheenStyle = .matte,
        durationSeconds: Double = Self.defaultDurationSeconds,
        sheenRadius: Double = Self.defaultSheenRadius,
        opacity: Double = Self.defaultOpacity,
        minComboCount: Int = Self.defaultMinComboCount,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.sheenRadius = Self.clampSheenRadius(sheenRadius)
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

    public static func clampSheenRadius(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxSheenRadius }
            if value == -.infinity { return minSheenRadius }
            return defaultSheenRadius
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minSheenRadius), maxSheenRadius)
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

    public func normalized() -> HedenbergiteBoardSheenSettings {
        HedenbergiteBoardSheenSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            sheenRadius: sheenRadius,
            opacity: opacity,
            minComboCount: minComboCount,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedSheen(
        comboCount: Int,
        scaleMultiplier: Double,
        isReduceMotionEnabled: Bool
    ) -> HedenbergiteBoardSheenPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, comboCount >= clamped.minComboCount else {
            return HedenbergiteBoardSheenPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                sheenRadius: 0.0,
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

        let resolvedDimension = Self.clampSheenRadius(clamped.sheenRadius * safeMultiplier)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return HedenbergiteBoardSheenPlan(
                isVisible: true,
                style: .matte,
                durationSeconds: 0.0,
                sheenRadius: clamped.sheenRadius,
                opacity: clamped.opacity
            )
        }

        return HedenbergiteBoardSheenPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            sheenRadius: resolvedDimension,
            opacity: clamped.opacity
        )
    }
}

public struct HedenbergiteBoardSheenPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: HedenbergiteBoardSheenStyle
    public let durationSeconds: Double
    public let sheenRadius: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: HedenbergiteBoardSheenStyle,
        durationSeconds: Double,
        sheenRadius: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.sheenRadius = sheenRadius == 0.0 ? 0.0 : sheenRadius
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class HedenbergiteBoardSheenPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.hedenbergiteBoardSheenPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = HedenbergiteBoardSheenPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> HedenbergiteBoardSheenSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(HedenbergiteBoardSheenSettings.self, from: data) else {
            return HedenbergiteBoardSheenSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: HedenbergiteBoardSheenSettings) -> Result<Void, HedenbergiteBoardSheenError> {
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
