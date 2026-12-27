import Foundation

public enum IoliteTileRippleStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case ring
    case wave
    case doubleWave
}

public enum IoliteTileRippleError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct IoliteTileRippleSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.55
    public static let minDurationSeconds: Double = 0.15
    public static let maxDurationSeconds: Double = 1.8

    public static let defaultSpreadPoints: Double = 36.0
    public static let minSpreadPoints: Double = 8.0
    public static let maxSpreadPoints: Double = 96.0

    public static let defaultOpacity: Double = 0.65
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMaxRippleRings: Int = 2
    public static let minAllowedRippleRings: Int = 1
    public static let maxAllowedRippleRings: Int = 5

    public var isEnabled: Bool
    public var style: IoliteTileRippleStyle
    public var durationSeconds: Double
    public var spreadPoints: Double
    public var opacity: Double
    public var maxRippleRings: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: IoliteTileRippleStyle = .ring,
        durationSeconds: Double = Self.defaultDurationSeconds,
        spreadPoints: Double = Self.defaultSpreadPoints,
        opacity: Double = Self.defaultOpacity,
        maxRippleRings: Int = Self.defaultMaxRippleRings,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.spreadPoints = Self.clampSpreadPoints(spreadPoints)
        self.opacity = Self.clampOpacity(opacity)
        self.maxRippleRings = Self.clampMaxRippleRings(maxRippleRings)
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

    public static func clampSpreadPoints(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxSpreadPoints }
            if value == -.infinity { return minSpreadPoints }
            return defaultSpreadPoints
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minSpreadPoints), maxSpreadPoints)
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

    public static func clampMaxRippleRings(_ value: Int) -> Int {
        min(max(value, minAllowedRippleRings), maxAllowedRippleRings)
    }

    public func normalized() -> IoliteTileRippleSettings {
        IoliteTileRippleSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            spreadPoints: spreadPoints,
            opacity: opacity,
            maxRippleRings: maxRippleRings,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedRipple(
        impactStrength: Double,
        isReduceMotionEnabled: Bool
    ) -> IoliteTileRipplePlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off else {
            return IoliteTileRipplePlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                spreadPoints: 0.0,
                opacity: 0.0,
                ringCount: 0
            )
        }

        let safeStrength: Double
        if impactStrength.isFinite {
            let bounded = min(max(impactStrength, 0.25), 2.0)
            safeStrength = bounded == 0.0 ? 0.25 : bounded
        } else if impactStrength == .infinity {
            safeStrength = 2.0
        } else {
            safeStrength = 1.0
        }

        let resolvedSpread = Self.clampSpreadPoints(clamped.spreadPoints * safeStrength)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return IoliteTileRipplePlan(
                isVisible: true,
                style: .ring,
                durationSeconds: 0.0,
                spreadPoints: clamped.spreadPoints,
                opacity: clamped.opacity,
                ringCount: 1
            )
        }

        return IoliteTileRipplePlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            spreadPoints: resolvedSpread,
            opacity: clamped.opacity,
            ringCount: clamped.maxRippleRings
        )
    }
}

public struct IoliteTileRipplePlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: IoliteTileRippleStyle
    public let durationSeconds: Double
    public let spreadPoints: Double
    public let opacity: Double
    public let ringCount: Int

    public init(
        isVisible: Bool,
        style: IoliteTileRippleStyle,
        durationSeconds: Double,
        spreadPoints: Double,
        opacity: Double,
        ringCount: Int
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.spreadPoints = spreadPoints == 0.0 ? 0.0 : spreadPoints
        self.opacity = opacity == 0.0 ? 0.0 : opacity
        self.ringCount = max(ringCount, 0)
    }
}

public final class IoliteTileRipplePreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.ioliteTileRipplePreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = IoliteTileRipplePreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> IoliteTileRippleSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(IoliteTileRippleSettings.self, from: data) else {
            return IoliteTileRippleSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: IoliteTileRippleSettings) -> Result<Void, IoliteTileRippleError> {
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
