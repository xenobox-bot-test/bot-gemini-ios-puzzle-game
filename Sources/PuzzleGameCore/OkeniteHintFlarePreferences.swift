import Foundation

public enum OkeniteHintFlareStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case soft
    case star
    case halo
}

public enum OkeniteHintFlareError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct OkeniteHintFlareSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.52
    public static let minDurationSeconds: Double = 0.12
    public static let maxDurationSeconds: Double = 2.0

    public static let defaultFlareRadius: Double = 14.0
    public static let minFlareRadius: Double = 0.0
    public static let maxFlareRadius: Double = 44.0

    public static let defaultOpacity: Double = 0.74
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinIdleSeconds: Int = 5
    public static let minAllowedIdleSeconds: Int = 1
    public static let maxAllowedIdleSeconds: Int = 30

    public var isEnabled: Bool
    public var style: OkeniteHintFlareStyle
    public var durationSeconds: Double
    public var flareRadius: Double
    public var opacity: Double
    public var minIdleSeconds: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: OkeniteHintFlareStyle = .soft,
        durationSeconds: Double = Self.defaultDurationSeconds,
        flareRadius: Double = Self.defaultFlareRadius,
        opacity: Double = Self.defaultOpacity,
        minIdleSeconds: Int = Self.defaultMinIdleSeconds,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.flareRadius = Self.clampFlareRadius(flareRadius)
        self.opacity = Self.clampOpacity(opacity)
        self.minIdleSeconds = Self.clampMinIdleSeconds(minIdleSeconds)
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

    public static func clampFlareRadius(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxFlareRadius }
            if value == -.infinity { return minFlareRadius }
            return defaultFlareRadius
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minFlareRadius), maxFlareRadius)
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

    public static func clampMinIdleSeconds(_ value: Int) -> Int {
        min(max(value, minAllowedIdleSeconds), maxAllowedIdleSeconds)
    }

    public func normalized() -> OkeniteHintFlareSettings {
        OkeniteHintFlareSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            flareRadius: flareRadius,
            opacity: opacity,
            minIdleSeconds: minIdleSeconds,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedFlare(
        idleSeconds: Int,
        radiusScale: Double,
        isReduceMotionEnabled: Bool
    ) -> OkeniteHintFlarePlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, idleSeconds >= clamped.minIdleSeconds else {
            return OkeniteHintFlarePlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                flareRadius: 0.0,
                opacity: 0.0
            )
        }

        let safeScale: Double
        if radiusScale.isFinite {
            let bounded = min(max(radiusScale, 0.5), 2.0)
            safeScale = bounded == 0.0 ? 0.5 : bounded
        } else if radiusScale == .infinity {
            safeScale = 2.0
        } else {
            safeScale = 1.0
        }

        let resolvedRadius = Self.clampFlareRadius(clamped.flareRadius * safeScale)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return OkeniteHintFlarePlan(
                isVisible: true,
                style: .soft,
                durationSeconds: 0.0,
                flareRadius: 0.0,
                opacity: clamped.opacity
            )
        }

        return OkeniteHintFlarePlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            flareRadius: resolvedRadius,
            opacity: clamped.opacity
        )
    }
}

public struct OkeniteHintFlarePlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: OkeniteHintFlareStyle
    public let durationSeconds: Double
    public let flareRadius: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: OkeniteHintFlareStyle,
        durationSeconds: Double,
        flareRadius: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.flareRadius = flareRadius == 0.0 ? 0.0 : flareRadius
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class OkeniteHintFlarePreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.okeniteHintFlarePreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = OkeniteHintFlarePreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> OkeniteHintFlareSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(OkeniteHintFlareSettings.self, from: data) else {
            return OkeniteHintFlareSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: OkeniteHintFlareSettings) -> Result<Void, OkeniteHintFlareError> {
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
