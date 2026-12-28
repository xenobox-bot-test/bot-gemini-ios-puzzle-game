import Foundation

public enum StilbiteTileBounceStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case gentle
    case spring
    case crisp
}

public enum StilbiteTileBounceError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct StilbiteTileBounceSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.34
    public static let minDurationSeconds: Double = 0.08
    public static let maxDurationSeconds: Double = 1.4

    public static let defaultBounceHeightPoints: Double = 8.0
    public static let minBounceHeightPoints: Double = 0.0
    public static let maxBounceHeightPoints: Double = 28.0

    public static let defaultOpacity: Double = 0.88
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinTileTier: Int = 1
    public static let minAllowedTileTier: Int = 1
    public static let maxAllowedTileTier: Int = 12

    public var isEnabled: Bool
    public var style: StilbiteTileBounceStyle
    public var durationSeconds: Double
    public var bounceHeightPoints: Double
    public var opacity: Double
    public var minTileTier: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: StilbiteTileBounceStyle = .gentle,
        durationSeconds: Double = Self.defaultDurationSeconds,
        bounceHeightPoints: Double = Self.defaultBounceHeightPoints,
        opacity: Double = Self.defaultOpacity,
        minTileTier: Int = Self.defaultMinTileTier,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.bounceHeightPoints = Self.clampBounceHeightPoints(bounceHeightPoints)
        self.opacity = Self.clampOpacity(opacity)
        self.minTileTier = Self.clampMinTileTier(minTileTier)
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

    public static func clampBounceHeightPoints(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxBounceHeightPoints }
            if value == -.infinity { return minBounceHeightPoints }
            return defaultBounceHeightPoints
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minBounceHeightPoints), maxBounceHeightPoints)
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

    public static func clampMinTileTier(_ value: Int) -> Int {
        min(max(value, minAllowedTileTier), maxAllowedTileTier)
    }

    public func normalized() -> StilbiteTileBounceSettings {
        StilbiteTileBounceSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            bounceHeightPoints: bounceHeightPoints,
            opacity: opacity,
            minTileTier: minTileTier,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedBounce(
        tileTier: Int,
        heightScale: Double,
        isReduceMotionEnabled: Bool
    ) -> StilbiteTileBouncePlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, tileTier >= clamped.minTileTier else {
            return StilbiteTileBouncePlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                bounceHeightPoints: 0.0,
                opacity: 0.0
            )
        }

        let safeScale: Double
        if heightScale.isFinite {
            let bounded = min(max(heightScale, 0.5), 2.0)
            safeScale = bounded == 0.0 ? 0.5 : bounded
        } else if heightScale == .infinity {
            safeScale = 2.0
        } else {
            safeScale = 1.0
        }

        let resolvedHeight = Self.clampBounceHeightPoints(clamped.bounceHeightPoints * safeScale)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return StilbiteTileBouncePlan(
                isVisible: true,
                style: .gentle,
                durationSeconds: 0.0,
                bounceHeightPoints: 0.0,
                opacity: clamped.opacity
            )
        }

        return StilbiteTileBouncePlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            bounceHeightPoints: resolvedHeight,
            opacity: clamped.opacity
        )
    }
}

public struct StilbiteTileBouncePlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: StilbiteTileBounceStyle
    public let durationSeconds: Double
    public let bounceHeightPoints: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: StilbiteTileBounceStyle,
        durationSeconds: Double,
        bounceHeightPoints: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.bounceHeightPoints = bounceHeightPoints == 0.0 ? 0.0 : bounceHeightPoints
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class StilbiteTileBouncePreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.stilbiteTileBouncePreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = StilbiteTileBouncePreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> StilbiteTileBounceSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(StilbiteTileBounceSettings.self, from: data) else {
            return StilbiteTileBounceSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: StilbiteTileBounceSettings) -> Result<Void, StilbiteTileBounceError> {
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
