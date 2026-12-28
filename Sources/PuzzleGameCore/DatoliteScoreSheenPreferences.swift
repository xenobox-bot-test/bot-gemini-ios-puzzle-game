import Foundation

public enum DatoliteScoreSheenStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case matte
    case sheen
    case pearl
}

public enum DatoliteScoreSheenError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct DatoliteScoreSheenSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.52
    public static let minDurationSeconds: Double = 0.1
    public static let maxDurationSeconds: Double = 2.4

    public static let defaultSheenSpread: Double = 4.2
    public static let minSheenSpread: Double = 0.5
    public static let maxSheenSpread: Double = 17.0

    public static let defaultOpacity: Double = 0.80
    public static let minOpacity: Double = 0.14
    public static let maxOpacity: Double = 1.0

    public static let defaultMinComboCount: Int = 2
    public static let minAllowedComboCount: Int = 1
    public static let maxAllowedComboCount: Int = 24

    public var isEnabled: Bool
    public var style: DatoliteScoreSheenStyle
    public var durationSeconds: Double
    public var sheenSpread: Double
    public var opacity: Double
    public var minComboCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: DatoliteScoreSheenStyle = .matte,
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

    public func normalized() -> DatoliteScoreSheenSettings {
        DatoliteScoreSheenSettings(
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
    ) -> DatoliteScoreSheenPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, comboCount >= clamped.minComboCount else {
            return DatoliteScoreSheenPlan(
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

        let resolvedDimension = Self.clampSheenSpread(clamped.sheenSpread * safeMultiplier)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return DatoliteScoreSheenPlan(
                isVisible: true,
                style: .matte,
                durationSeconds: 0.0,
                sheenSpread: clamped.sheenSpread,
                opacity: clamped.opacity
            )
        }

        return DatoliteScoreSheenPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            sheenSpread: resolvedDimension,
            opacity: clamped.opacity
        )
    }
}

public struct DatoliteScoreSheenPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: DatoliteScoreSheenStyle
    public let durationSeconds: Double
    public let sheenSpread: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: DatoliteScoreSheenStyle,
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

public final class DatoliteScoreSheenPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.datoliteScoreSheenPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = DatoliteScoreSheenPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> DatoliteScoreSheenSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(DatoliteScoreSheenSettings.self, from: data) else {
            return DatoliteScoreSheenSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: DatoliteScoreSheenSettings) -> Result<Void, DatoliteScoreSheenError> {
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
