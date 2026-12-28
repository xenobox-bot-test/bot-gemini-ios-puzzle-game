import Foundation

public enum CalaveriteTileSparkStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case tiny
    case bright
    case flare
}

public enum CalaveriteTileSparkError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct CalaveriteTileSparkSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.66
    public static let minDurationSeconds: Double = 0.12
    public static let maxDurationSeconds: Double = 2.9

    public static let defaultSparkSpread: Double = 2.8
    public static let minSparkSpread: Double = 0.5
    public static let maxSparkSpread: Double = 11.5

    public static let defaultOpacity: Double = 0.85
    public static let minOpacity: Double = 0.15
    public static let maxOpacity: Double = 1.0

    public static let defaultMinComboCount: Int = 3
    public static let minAllowedComboCount: Int = 1
    public static let maxAllowedComboCount: Int = 30

    public var isEnabled: Bool
    public var style: CalaveriteTileSparkStyle
    public var durationSeconds: Double
    public var sparkSpread: Double
    public var opacity: Double
    public var minComboCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: CalaveriteTileSparkStyle = .tiny,
        durationSeconds: Double = Self.defaultDurationSeconds,
        sparkSpread: Double = Self.defaultSparkSpread,
        opacity: Double = Self.defaultOpacity,
        minComboCount: Int = Self.defaultMinComboCount,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.sparkSpread = Self.clampSparkSpread(sparkSpread)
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

    public static func clampSparkSpread(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxSparkSpread }
            if value == -.infinity { return minSparkSpread }
            return defaultSparkSpread
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minSparkSpread), maxSparkSpread)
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

    public func normalized() -> CalaveriteTileSparkSettings {
        CalaveriteTileSparkSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            sparkSpread: sparkSpread,
            opacity: opacity,
            minComboCount: minComboCount,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedSpark(
        comboCount: Int,
        scaleMultiplier: Double,
        isReduceMotionEnabled: Bool
    ) -> CalaveriteTileSparkPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, comboCount >= clamped.minComboCount else {
            return CalaveriteTileSparkPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                sparkSpread: 0.0,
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

        let resolvedWidth = Self.clampSparkSpread(clamped.sparkSpread * safeMultiplier)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return CalaveriteTileSparkPlan(
                isVisible: true,
                style: .tiny,
                durationSeconds: 0.0,
                sparkSpread: clamped.sparkSpread,
                opacity: clamped.opacity
            )
        }

        return CalaveriteTileSparkPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            sparkSpread: resolvedWidth,
            opacity: clamped.opacity
        )
    }
}

public struct CalaveriteTileSparkPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: CalaveriteTileSparkStyle
    public let durationSeconds: Double
    public let sparkSpread: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: CalaveriteTileSparkStyle,
        durationSeconds: Double,
        sparkSpread: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.sparkSpread = sparkSpread == 0.0 ? 0.0 : sparkSpread
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class CalaveriteTileSparkPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.calaveriteTileSparkPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = CalaveriteTileSparkPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> CalaveriteTileSparkSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(CalaveriteTileSparkSettings.self, from: data) else {
            return CalaveriteTileSparkSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: CalaveriteTileSparkSettings) -> Result<Void, CalaveriteTileSparkError> {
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
