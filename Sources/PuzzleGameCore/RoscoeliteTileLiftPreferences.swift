import Foundation

public enum RoscoeliteTileLiftStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case gentle
    case spring
    case pop
}

public enum RoscoeliteTileLiftError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct RoscoeliteTileLiftSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.42
    public static let minDurationSeconds: Double = 0.08
    public static let maxDurationSeconds: Double = 2.0

    public static let defaultLiftOffset: Double = 6.0
    public static let minLiftOffset: Double = 1.0
    public static let maxLiftOffset: Double = 24.0

    public static let defaultOpacity: Double = 0.84
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinMatchedTiles: Int = 3
    public static let minAllowedMatchedTiles: Int = 2
    public static let maxAllowedMatchedTiles: Int = 24

    public var isEnabled: Bool
    public var style: RoscoeliteTileLiftStyle
    public var durationSeconds: Double
    public var liftOffset: Double
    public var opacity: Double
    public var minMatchedTiles: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: RoscoeliteTileLiftStyle = .gentle,
        durationSeconds: Double = Self.defaultDurationSeconds,
        liftOffset: Double = Self.defaultLiftOffset,
        opacity: Double = Self.defaultOpacity,
        minMatchedTiles: Int = Self.defaultMinMatchedTiles,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.liftOffset = Self.clampLiftOffset(liftOffset)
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

    public static func clampLiftOffset(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxLiftOffset }
            if value == -.infinity { return minLiftOffset }
            return defaultLiftOffset
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minLiftOffset), maxLiftOffset)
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

    public func normalized() -> RoscoeliteTileLiftSettings {
        RoscoeliteTileLiftSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            liftOffset: liftOffset,
            opacity: opacity,
            minMatchedTiles: minMatchedTiles,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedLift(
        matchedTiles: Int,
        scaleMultiplier: Double,
        isReduceMotionEnabled: Bool
    ) -> RoscoeliteTileLiftPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, matchedTiles >= clamped.minMatchedTiles else {
            return RoscoeliteTileLiftPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                liftOffset: 0.0,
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

        let resolvedOffset = Self.clampLiftOffset(clamped.liftOffset * safeMultiplier)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return RoscoeliteTileLiftPlan(
                isVisible: true,
                style: .gentle,
                durationSeconds: 0.0,
                liftOffset: 0.0,
                opacity: clamped.opacity
            )
        }

        return RoscoeliteTileLiftPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            liftOffset: resolvedOffset,
            opacity: clamped.opacity
        )
    }
}

public struct RoscoeliteTileLiftPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: RoscoeliteTileLiftStyle
    public let durationSeconds: Double
    public let liftOffset: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: RoscoeliteTileLiftStyle,
        durationSeconds: Double,
        liftOffset: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.liftOffset = liftOffset == 0.0 ? 0.0 : liftOffset
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class RoscoeliteTileLiftPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.roscoeliteTileLiftPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = RoscoeliteTileLiftPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> RoscoeliteTileLiftSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(RoscoeliteTileLiftSettings.self, from: data) else {
            return RoscoeliteTileLiftSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: RoscoeliteTileLiftSettings) -> Result<Void, RoscoeliteTileLiftError> {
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
