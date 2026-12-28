import Foundation

public enum VauxiteTileLiftStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case gentle
    case buoyant
    case crisp
}

public enum VauxiteTileLiftError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct VauxiteTileLiftSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.28
    public static let minDurationSeconds: Double = 0.08
    public static let maxDurationSeconds: Double = 1.2

    public static let defaultLiftPoints: Double = 6.0
    public static let minLiftPoints: Double = 0.0
    public static let maxLiftPoints: Double = 24.0

    public static let defaultOpacity: Double = 0.85
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinTileTier: Int = 1
    public static let minAllowedTileTier: Int = 1
    public static let maxAllowedTileTier: Int = 12

    public var isEnabled: Bool
    public var style: VauxiteTileLiftStyle
    public var durationSeconds: Double
    public var liftPoints: Double
    public var opacity: Double
    public var minTileTier: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: VauxiteTileLiftStyle = .gentle,
        durationSeconds: Double = Self.defaultDurationSeconds,
        liftPoints: Double = Self.defaultLiftPoints,
        opacity: Double = Self.defaultOpacity,
        minTileTier: Int = Self.defaultMinTileTier,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.liftPoints = Self.clampLiftPoints(liftPoints)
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

    public static func clampLiftPoints(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxLiftPoints }
            if value == -.infinity { return minLiftPoints }
            return defaultLiftPoints
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minLiftPoints), maxLiftPoints)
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

    public func normalized() -> VauxiteTileLiftSettings {
        VauxiteTileLiftSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            liftPoints: liftPoints,
            opacity: opacity,
            minTileTier: minTileTier,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedLift(
        tileTier: Int,
        liftScale: Double,
        isReduceMotionEnabled: Bool
    ) -> VauxiteTileLiftPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, tileTier >= clamped.minTileTier else {
            return VauxiteTileLiftPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                liftPoints: 0.0,
                opacity: 0.0
            )
        }

        let safeScale: Double
        if liftScale.isFinite {
            let bounded = min(max(liftScale, 0.5), 2.0)
            safeScale = bounded == 0.0 ? 0.5 : bounded
        } else if liftScale == .infinity {
            safeScale = 2.0
        } else {
            safeScale = 1.0
        }

        let resolvedLiftPoints = Self.clampLiftPoints(clamped.liftPoints * safeScale)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return VauxiteTileLiftPlan(
                isVisible: true,
                style: .gentle,
                durationSeconds: 0.0,
                liftPoints: 0.0,
                opacity: clamped.opacity
            )
        }

        return VauxiteTileLiftPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            liftPoints: resolvedLiftPoints,
            opacity: clamped.opacity
        )
    }
}

public struct VauxiteTileLiftPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: VauxiteTileLiftStyle
    public let durationSeconds: Double
    public let liftPoints: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: VauxiteTileLiftStyle,
        durationSeconds: Double,
        liftPoints: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.liftPoints = liftPoints == 0.0 ? 0.0 : liftPoints
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class VauxiteTileLiftPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.vauxiteTileLiftPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = VauxiteTileLiftPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> VauxiteTileLiftSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(VauxiteTileLiftSettings.self, from: data) else {
            return VauxiteTileLiftSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: VauxiteTileLiftSettings) -> Result<Void, VauxiteTileLiftError> {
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
