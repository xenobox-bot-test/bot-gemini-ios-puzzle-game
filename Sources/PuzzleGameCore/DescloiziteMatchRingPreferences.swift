import Foundation

public enum DescloiziteMatchRingStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case thin
    case double
    case burst
}

public enum DescloiziteMatchRingError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct DescloiziteMatchRingSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.58
    public static let minDurationSeconds: Double = 0.12
    public static let maxDurationSeconds: Double = 2.6

    public static let defaultRingRadius: Double = 14.0
    public static let minRingRadius: Double = 3.0
    public static let maxRingRadius: Double = 52.0

    public static let defaultOpacity: Double = 0.78
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinMatchedTiles: Int = 3
    public static let minAllowedMatchedTiles: Int = 2
    public static let maxAllowedMatchedTiles: Int = 24

    public var isEnabled: Bool
    public var style: DescloiziteMatchRingStyle
    public var durationSeconds: Double
    public var ringRadius: Double
    public var opacity: Double
    public var minMatchedTiles: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: DescloiziteMatchRingStyle = .thin,
        durationSeconds: Double = Self.defaultDurationSeconds,
        ringRadius: Double = Self.defaultRingRadius,
        opacity: Double = Self.defaultOpacity,
        minMatchedTiles: Int = Self.defaultMinMatchedTiles,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.ringRadius = Self.clampRingRadius(ringRadius)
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

    public static func clampRingRadius(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxRingRadius }
            if value == -.infinity { return minRingRadius }
            return defaultRingRadius
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minRingRadius), maxRingRadius)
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

    public func normalized() -> DescloiziteMatchRingSettings {
        DescloiziteMatchRingSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            ringRadius: ringRadius,
            opacity: opacity,
            minMatchedTiles: minMatchedTiles,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedRing(
        matchedTiles: Int,
        scaleMultiplier: Double,
        isReduceMotionEnabled: Bool
    ) -> DescloiziteMatchRingPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, matchedTiles >= clamped.minMatchedTiles else {
            return DescloiziteMatchRingPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                ringRadius: 0.0,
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

        let resolvedRadius = Self.clampRingRadius(clamped.ringRadius * safeMultiplier)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return DescloiziteMatchRingPlan(
                isVisible: true,
                style: .thin,
                durationSeconds: 0.0,
                ringRadius: clamped.ringRadius,
                opacity: clamped.opacity
            )
        }

        return DescloiziteMatchRingPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            ringRadius: resolvedRadius,
            opacity: clamped.opacity
        )
    }
}

public struct DescloiziteMatchRingPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: DescloiziteMatchRingStyle
    public let durationSeconds: Double
    public let ringRadius: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: DescloiziteMatchRingStyle,
        durationSeconds: Double,
        ringRadius: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.ringRadius = ringRadius == 0.0 ? 0.0 : ringRadius
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class DescloiziteMatchRingPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.descloiziteMatchRingPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = DescloiziteMatchRingPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> DescloiziteMatchRingSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(DescloiziteMatchRingSettings.self, from: data) else {
            return DescloiziteMatchRingSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: DescloiziteMatchRingSettings) -> Result<Void, DescloiziteMatchRingError> {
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
