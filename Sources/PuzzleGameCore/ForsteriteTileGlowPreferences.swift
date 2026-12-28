import Foundation

public enum ForsteriteTileGlowStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case subtle
    case warm
    case radiant
}

public enum ForsteriteTileGlowError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct ForsteriteTileGlowSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.54
    public static let minDurationSeconds: Double = 0.1
    public static let maxDurationSeconds: Double = 2.5

    public static let defaultBlurRadius: Double = 8.0
    public static let minBlurRadius: Double = 1.0
    public static let maxBlurRadius: Double = 28.0

    public static let defaultOpacity: Double = 0.65
    public static let minOpacity: Double = 0.08
    public static let maxOpacity: Double = 1.0

    public static let defaultMinMatchedTiles: Int = 3
    public static let minAllowedMatchedTiles: Int = 2
    public static let maxAllowedMatchedTiles: Int = 24

    public var isEnabled: Bool
    public var style: ForsteriteTileGlowStyle
    public var durationSeconds: Double
    public var blurRadius: Double
    public var opacity: Double
    public var minMatchedTiles: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: ForsteriteTileGlowStyle = .subtle,
        durationSeconds: Double = Self.defaultDurationSeconds,
        blurRadius: Double = Self.defaultBlurRadius,
        opacity: Double = Self.defaultOpacity,
        minMatchedTiles: Int = Self.defaultMinMatchedTiles,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.blurRadius = Self.clampBlurRadius(blurRadius)
        self.opacity = Self.clampOpacity(opacity)
        self.minMatchedTiles = Self.clampMinMatchedTiles(minMatchedTiles)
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

    public static func clampBlurRadius(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxBlurRadius }
            if value == -.infinity { return minBlurRadius }
            return defaultBlurRadius
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minBlurRadius), maxBlurRadius)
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

    public static func clampMinMatchedTiles(_ value: Int) -> Int {
        min(max(value, minAllowedMatchedTiles), maxAllowedMatchedTiles)
    }

    public func normalized() -> ForsteriteTileGlowSettings {
        ForsteriteTileGlowSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            blurRadius: blurRadius,
            opacity: opacity,
            minMatchedTiles: minMatchedTiles,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedGlow(
        matchedTiles: Int,
        scaleMultiplier: Double,
        isReduceMotionEnabled: Bool
    ) -> ForsteriteTileGlowPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, matchedTiles >= clamped.minMatchedTiles else {
            return ForsteriteTileGlowPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                blurRadius: 0.0,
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

        let resolvedBlur = Self.clampBlurRadius(clamped.blurRadius * safeMultiplier)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return ForsteriteTileGlowPlan(
                isVisible: true,
                style: .subtle,
                durationSeconds: 0.0,
                blurRadius: clamped.blurRadius,
                opacity: clamped.opacity
            )
        }

        return ForsteriteTileGlowPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            blurRadius: resolvedBlur,
            opacity: clamped.opacity
        )
    }
}

public struct ForsteriteTileGlowPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: ForsteriteTileGlowStyle
    public let durationSeconds: Double
    public let blurRadius: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: ForsteriteTileGlowStyle,
        durationSeconds: Double,
        blurRadius: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.blurRadius = blurRadius == 0.0 ? 0.0 : blurRadius
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class ForsteriteTileGlowPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.forsteriteTileGlowPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = ForsteriteTileGlowPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> ForsteriteTileGlowSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(ForsteriteTileGlowSettings.self, from: data) else {
            return ForsteriteTileGlowSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: ForsteriteTileGlowSettings) -> Result<Void, ForsteriteTileGlowError> {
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
