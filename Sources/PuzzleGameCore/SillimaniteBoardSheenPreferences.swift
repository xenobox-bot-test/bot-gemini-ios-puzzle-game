import Foundation

public enum SillimaniteBoardSheenStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case matte
    case satin
    case gloss
}

public enum SillimaniteBoardSheenError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct SillimaniteBoardSheenSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.72
    public static let minDurationSeconds: Double = 0.15
    public static let maxDurationSeconds: Double = 3.2

    public static let defaultSheenSpread: Double = 22.0
    public static let minSheenSpread: Double = 4.0
    public static let maxSheenSpread: Double = 72.0

    public static let defaultOpacity: Double = 0.64
    public static let minOpacity: Double = 0.08
    public static let maxOpacity: Double = 1.0

    public static let defaultMinComboCount: Int = 2
    public static let minAllowedComboCount: Int = 1
    public static let maxAllowedComboCount: Int = 30

    public var isEnabled: Bool
    public var style: SillimaniteBoardSheenStyle
    public var durationSeconds: Double
    public var sheenSpread: Double
    public var opacity: Double
    public var minComboCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: SillimaniteBoardSheenStyle = .matte,
        durationSeconds: Double = Self.defaultDurationSeconds,
        sheenSpread: Double = Self.defaultSheenSpread,
        opacity: Double = Self.defaultOpacity,
        minComboCount: Int = Self.defaultMinComboCount,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.sheenSpread = Self.clampSheenSpread(sheenSpread)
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

    public static func clampSheenSpread(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxSheenSpread }
            if value == -.infinity { return minSheenSpread }
            return defaultSheenSpread
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minSheenSpread), maxSheenSpread)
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

    public func normalized() -> SillimaniteBoardSheenSettings {
        SillimaniteBoardSheenSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            sheenSpread: sheenSpread,
            opacity: opacity,
            minComboCount: minComboCount,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedSheen(
        comboCount: Int,
        scaleMultiplier: Double,
        isReduceMotionEnabled: Bool
    ) -> SillimaniteBoardSheenPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, comboCount >= clamped.minComboCount else {
            return SillimaniteBoardSheenPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                sheenSpread: 0.0,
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

        let resolvedSpread = Self.clampSheenSpread(clamped.sheenSpread * safeMultiplier)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return SillimaniteBoardSheenPlan(
                isVisible: true,
                style: .matte,
                durationSeconds: 0.0,
                sheenSpread: clamped.sheenSpread,
                opacity: clamped.opacity
            )
        }

        return SillimaniteBoardSheenPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            sheenSpread: resolvedSpread,
            opacity: clamped.opacity
        )
    }
}

public struct SillimaniteBoardSheenPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: SillimaniteBoardSheenStyle
    public let durationSeconds: Double
    public let sheenSpread: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: SillimaniteBoardSheenStyle,
        durationSeconds: Double,
        sheenSpread: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.sheenSpread = sheenSpread == 0.0 ? 0.0 : sheenSpread
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class SillimaniteBoardSheenPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.sillimaniteBoardSheenPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = SillimaniteBoardSheenPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> SillimaniteBoardSheenSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(SillimaniteBoardSheenSettings.self, from: data) else {
            return SillimaniteBoardSheenSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: SillimaniteBoardSheenSettings) -> Result<Void, SillimaniteBoardSheenError> {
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
