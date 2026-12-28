import Foundation

public enum AnglesiteTileFlareStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case subtle
    case flare
    case bright
}

public enum AnglesiteTileFlareError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct AnglesiteTileFlareSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.66
    public static let minDurationSeconds: Double = 0.14
    public static let maxDurationSeconds: Double = 3.0

    public static let defaultFlareRadius: Double = 8.5
    public static let minFlareRadius: Double = 1.5
    public static let maxFlareRadius: Double = 29.0

    public static let defaultOpacity: Double = 0.86
    public static let minOpacity: Double = 0.14
    public static let maxOpacity: Double = 1.0

    public static let defaultMinComboCount: Int = 3
    public static let minAllowedComboCount: Int = 1
    public static let maxAllowedComboCount: Int = 22

    public var isEnabled: Bool
    public var style: AnglesiteTileFlareStyle
    public var durationSeconds: Double
    public var flareRadius: Double
    public var opacity: Double
    public var minComboCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: AnglesiteTileFlareStyle = .subtle,
        durationSeconds: Double = Self.defaultDurationSeconds,
        flareRadius: Double = Self.defaultFlareRadius,
        opacity: Double = Self.defaultOpacity,
        minComboCount: Int = Self.defaultMinComboCount,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.flareRadius = Self.clampFlareRadius(flareRadius)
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

    public static func clampMinComboCount(_ value: Int) -> Int {
        min(max(value, minAllowedComboCount), maxAllowedComboCount)
    }

    public func normalized() -> AnglesiteTileFlareSettings {
        AnglesiteTileFlareSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            flareRadius: flareRadius,
            opacity: opacity,
            minComboCount: minComboCount,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedFlare(
        comboCount: Int,
        scaleMultiplier: Double,
        isReduceMotionEnabled: Bool
    ) -> AnglesiteTileFlarePlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, comboCount >= clamped.minComboCount else {
            return AnglesiteTileFlarePlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                flareRadius: 0.0,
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

        let resolvedRadius = Self.clampFlareRadius(clamped.flareRadius * safeMultiplier)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return AnglesiteTileFlarePlan(
                isVisible: true,
                style: .subtle,
                durationSeconds: 0.0,
                flareRadius: clamped.flareRadius,
                opacity: clamped.opacity
            )
        }

        return AnglesiteTileFlarePlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            flareRadius: resolvedRadius,
            opacity: clamped.opacity
        )
    }
}

public struct AnglesiteTileFlarePlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: AnglesiteTileFlareStyle
    public let durationSeconds: Double
    public let flareRadius: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: AnglesiteTileFlareStyle,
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

public final class AnglesiteTileFlarePreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.anglesiteTileFlarePreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = AnglesiteTileFlarePreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> AnglesiteTileFlareSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(AnglesiteTileFlareSettings.self, from: data) else {
            return AnglesiteTileFlareSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: AnglesiteTileFlareSettings) -> Result<Void, AnglesiteTileFlareError> {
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
