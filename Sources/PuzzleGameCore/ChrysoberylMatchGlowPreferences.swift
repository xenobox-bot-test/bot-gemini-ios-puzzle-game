import Foundation

public enum ChrysoberylMatchGlowStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case honey
    case prism
    case halo
}

public enum ChrysoberylMatchGlowError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct ChrysoberylMatchGlowSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.42
    public static let minDurationSeconds: Double = 0.08
    public static let maxDurationSeconds: Double = 1.8

    public static let defaultRadiusPoints: Double = 14.0
    public static let minRadiusPoints: Double = 0.0
    public static let maxRadiusPoints: Double = 44.0

    public static let defaultOpacity: Double = 0.78
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinMatchLength: Int = 3
    public static let minAllowedMatchLength: Int = 2
    public static let maxAllowedMatchLength: Int = 12

    public var isEnabled: Bool
    public var style: ChrysoberylMatchGlowStyle
    public var durationSeconds: Double
    public var radiusPoints: Double
    public var opacity: Double
    public var minMatchLength: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: ChrysoberylMatchGlowStyle = .honey,
        durationSeconds: Double = Self.defaultDurationSeconds,
        radiusPoints: Double = Self.defaultRadiusPoints,
        opacity: Double = Self.defaultOpacity,
        minMatchLength: Int = Self.defaultMinMatchLength,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.radiusPoints = Self.clampRadiusPoints(radiusPoints)
        self.opacity = Self.clampOpacity(opacity)
        self.minMatchLength = Self.clampMinMatchLength(minMatchLength)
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

    public static func clampRadiusPoints(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxRadiusPoints }
            if value == -.infinity { return minRadiusPoints }
            return defaultRadiusPoints
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minRadiusPoints), maxRadiusPoints)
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

    public static func clampMinMatchLength(_ value: Int) -> Int {
        min(max(value, minAllowedMatchLength), maxAllowedMatchLength)
    }

    public func normalized() -> ChrysoberylMatchGlowSettings {
        ChrysoberylMatchGlowSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            radiusPoints: radiusPoints,
            opacity: opacity,
            minMatchLength: minMatchLength,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedGlow(
        matchLength: Int,
        radiusScale: Double,
        isReduceMotionEnabled: Bool
    ) -> ChrysoberylMatchGlowPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, matchLength >= clamped.minMatchLength else {
            return ChrysoberylMatchGlowPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                radiusPoints: 0.0,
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

        let resolvedRadius = Self.clampRadiusPoints(clamped.radiusPoints * safeScale)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return ChrysoberylMatchGlowPlan(
                isVisible: true,
                style: .honey,
                durationSeconds: 0.0,
                radiusPoints: 0.0,
                opacity: clamped.opacity
            )
        }

        return ChrysoberylMatchGlowPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            radiusPoints: resolvedRadius,
            opacity: clamped.opacity
        )
    }
}

public struct ChrysoberylMatchGlowPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: ChrysoberylMatchGlowStyle
    public let durationSeconds: Double
    public let radiusPoints: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: ChrysoberylMatchGlowStyle,
        durationSeconds: Double,
        radiusPoints: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.radiusPoints = radiusPoints == 0.0 ? 0.0 : radiusPoints
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class ChrysoberylMatchGlowPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.chrysoberylMatchGlowPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = ChrysoberylMatchGlowPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> ChrysoberylMatchGlowSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(ChrysoberylMatchGlowSettings.self, from: data) else {
            return ChrysoberylMatchGlowSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: ChrysoberylMatchGlowSettings) -> Result<Void, ChrysoberylMatchGlowError> {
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
