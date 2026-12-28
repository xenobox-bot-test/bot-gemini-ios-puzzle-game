import Foundation

public enum UviteTileSparkStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case faint
    case glint
    case burst
}

public enum UviteTileSparkError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct UviteTileSparkSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.46
    public static let minDurationSeconds: Double = 0.1
    public static let maxDurationSeconds: Double = 2.2

    public static let defaultSparkRadius: Double = 10.0
    public static let minSparkRadius: Double = 2.0
    public static let maxSparkRadius: Double = 36.0

    public static let defaultOpacity: Double = 0.78
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinMatchedTiles: Int = 3
    public static let minAllowedMatchedTiles: Int = 2
    public static let maxAllowedMatchedTiles: Int = 24

    public var isEnabled: Bool
    public var style: UviteTileSparkStyle
    public var durationSeconds: Double
    public var sparkRadius: Double
    public var opacity: Double
    public var minMatchedTiles: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: UviteTileSparkStyle = .faint,
        durationSeconds: Double = Self.defaultDurationSeconds,
        sparkRadius: Double = Self.defaultSparkRadius,
        opacity: Double = Self.defaultOpacity,
        minMatchedTiles: Int = Self.defaultMinMatchedTiles,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.sparkRadius = Self.clampSparkRadius(sparkRadius)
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

    public static func clampSparkRadius(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxSparkRadius }
            if value == -.infinity { return minSparkRadius }
            return defaultSparkRadius
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minSparkRadius), maxSparkRadius)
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

    public func normalized() -> UviteTileSparkSettings {
        UviteTileSparkSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            sparkRadius: sparkRadius,
            opacity: opacity,
            minMatchedTiles: minMatchedTiles,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedSpark(
        matchedTiles: Int,
        scaleMultiplier: Double,
        isReduceMotionEnabled: Bool
    ) -> UviteTileSparkPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, matchedTiles >= clamped.minMatchedTiles else {
            return UviteTileSparkPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                sparkRadius: 0.0,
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

        let resolvedRadius = Self.clampSparkRadius(clamped.sparkRadius * safeMultiplier)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return UviteTileSparkPlan(
                isVisible: true,
                style: .faint,
                durationSeconds: 0.0,
                sparkRadius: clamped.sparkRadius,
                opacity: clamped.opacity
            )
        }

        return UviteTileSparkPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            sparkRadius: resolvedRadius,
            opacity: clamped.opacity
        )
    }
}

public struct UviteTileSparkPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: UviteTileSparkStyle
    public let durationSeconds: Double
    public let sparkRadius: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: UviteTileSparkStyle,
        durationSeconds: Double,
        sparkRadius: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.sparkRadius = sparkRadius == 0.0 ? 0.0 : sparkRadius
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class UviteTileSparkPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.uviteTileSparkPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = UviteTileSparkPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> UviteTileSparkSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(UviteTileSparkSettings.self, from: data) else {
            return UviteTileSparkSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: UviteTileSparkSettings) -> Result<Void, UviteTileSparkError> {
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
