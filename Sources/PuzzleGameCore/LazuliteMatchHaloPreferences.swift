import Foundation

public enum LazuliteMatchHaloStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case subtle
    case ring
    case corona
}

public enum LazuliteMatchHaloError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct LazuliteMatchHaloSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.6
    public static let minDurationSeconds: Double = 0.12
    public static let maxDurationSeconds: Double = 2.8

    public static let defaultHaloRadius: Double = 16.0
    public static let minHaloRadius: Double = 4.0
    public static let maxHaloRadius: Double = 56.0

    public static let defaultOpacity: Double = 0.74
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinMatchedTiles: Int = 3
    public static let minAllowedMatchedTiles: Int = 2
    public static let maxAllowedMatchedTiles: Int = 24

    public var isEnabled: Bool
    public var style: LazuliteMatchHaloStyle
    public var durationSeconds: Double
    public var haloRadius: Double
    public var opacity: Double
    public var minMatchedTiles: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: LazuliteMatchHaloStyle = .subtle,
        durationSeconds: Double = Self.defaultDurationSeconds,
        haloRadius: Double = Self.defaultHaloRadius,
        opacity: Double = Self.defaultOpacity,
        minMatchedTiles: Int = Self.defaultMinMatchedTiles,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.haloRadius = Self.clampHaloRadius(haloRadius)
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

    public static func clampHaloRadius(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxHaloRadius }
            if value == -.infinity { return minHaloRadius }
            return defaultHaloRadius
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minHaloRadius), maxHaloRadius)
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

    public func normalized() -> LazuliteMatchHaloSettings {
        LazuliteMatchHaloSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            haloRadius: haloRadius,
            opacity: opacity,
            minMatchedTiles: minMatchedTiles,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedHalo(
        matchedTiles: Int,
        scaleMultiplier: Double,
        isReduceMotionEnabled: Bool
    ) -> LazuliteMatchHaloPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, matchedTiles >= clamped.minMatchedTiles else {
            return LazuliteMatchHaloPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                haloRadius: 0.0,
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

        let resolvedRadius = Self.clampHaloRadius(clamped.haloRadius * safeMultiplier)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return LazuliteMatchHaloPlan(
                isVisible: true,
                style: .subtle,
                durationSeconds: 0.0,
                haloRadius: clamped.haloRadius,
                opacity: clamped.opacity
            )
        }

        return LazuliteMatchHaloPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            haloRadius: resolvedRadius,
            opacity: clamped.opacity
        )
    }
}

public struct LazuliteMatchHaloPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: LazuliteMatchHaloStyle
    public let durationSeconds: Double
    public let haloRadius: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: LazuliteMatchHaloStyle,
        durationSeconds: Double,
        haloRadius: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.haloRadius = haloRadius == 0.0 ? 0.0 : haloRadius
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class LazuliteMatchHaloPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.lazuliteMatchHaloPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = LazuliteMatchHaloPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> LazuliteMatchHaloSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(LazuliteMatchHaloSettings.self, from: data) else {
            return LazuliteMatchHaloSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: LazuliteMatchHaloSettings) -> Result<Void, LazuliteMatchHaloError> {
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
