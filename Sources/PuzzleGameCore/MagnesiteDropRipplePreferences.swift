import Foundation

public enum MagnesiteDropRippleStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case soft
    case ring
    case echo
}

public enum MagnesiteDropRippleError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct MagnesiteDropRippleSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.36
    public static let minDurationSeconds: Double = 0.08
    public static let maxDurationSeconds: Double = 1.8

    public static let defaultRippleRadius: Double = 14.0
    public static let minRippleRadius: Double = 2.0
    public static let maxRippleRadius: Double = 48.0

    public static let defaultOpacity: Double = 0.65
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinDropDistance: Int = 1
    public static let minAllowedDropDistance: Int = 1
    public static let maxAllowedDropDistance: Int = 12

    public var isEnabled: Bool
    public var style: MagnesiteDropRippleStyle
    public var durationSeconds: Double
    public var rippleRadius: Double
    public var opacity: Double
    public var minDropDistance: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: MagnesiteDropRippleStyle = .soft,
        durationSeconds: Double = Self.defaultDurationSeconds,
        rippleRadius: Double = Self.defaultRippleRadius,
        opacity: Double = Self.defaultOpacity,
        minDropDistance: Int = Self.defaultMinDropDistance,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.rippleRadius = Self.clampRippleRadius(rippleRadius)
        self.opacity = Self.clampOpacity(opacity)
        self.minDropDistance = Self.clampMinDropDistance(minDropDistance)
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

    public static func clampRippleRadius(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxRippleRadius }
            if value == -.infinity { return minRippleRadius }
            return defaultRippleRadius
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minRippleRadius), maxRippleRadius)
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

    public static func clampMinDropDistance(_ value: Int) -> Int {
        min(max(value, minAllowedDropDistance), maxAllowedDropDistance)
    }

    public func normalized() -> MagnesiteDropRippleSettings {
        MagnesiteDropRippleSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            rippleRadius: rippleRadius,
            opacity: opacity,
            minDropDistance: minDropDistance,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedRipple(
        dropDistance: Int,
        radiusScale: Double,
        isReduceMotionEnabled: Bool
    ) -> MagnesiteDropRipplePlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, dropDistance >= clamped.minDropDistance else {
            return MagnesiteDropRipplePlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                rippleRadius: 0.0,
                opacity: 0.0
            )
        }

        let safeScale: Double
        if radiusScale.isFinite {
            let normalizedScale = radiusScale == 0.0 ? 0.0 : radiusScale
            safeScale = min(max(normalizedScale, 0.5), 2.0)
        } else if radiusScale == .infinity {
            safeScale = 2.0
        } else if radiusScale == -.infinity {
            safeScale = 0.5
        } else {
            safeScale = 1.0
        }

        let resolvedRadius = Self.clampRippleRadius(clamped.rippleRadius * safeScale)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return MagnesiteDropRipplePlan(
                isVisible: true,
                style: .soft,
                durationSeconds: 0.0,
                rippleRadius: clamped.rippleRadius,
                opacity: clamped.opacity
            )
        }

        return MagnesiteDropRipplePlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            rippleRadius: resolvedRadius,
            opacity: clamped.opacity
        )
    }
}

public struct MagnesiteDropRipplePlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: MagnesiteDropRippleStyle
    public let durationSeconds: Double
    public let rippleRadius: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: MagnesiteDropRippleStyle,
        durationSeconds: Double,
        rippleRadius: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.rippleRadius = rippleRadius == 0.0 ? 0.0 : rippleRadius
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class MagnesiteDropRipplePreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.magnesiteDropRipplePreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = MagnesiteDropRipplePreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> MagnesiteDropRippleSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(MagnesiteDropRippleSettings.self, from: data) else {
            return MagnesiteDropRippleSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: MagnesiteDropRippleSettings) -> Result<Void, MagnesiteDropRippleError> {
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
