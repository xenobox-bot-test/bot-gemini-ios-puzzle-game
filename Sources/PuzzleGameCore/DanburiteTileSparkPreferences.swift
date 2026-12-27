import Foundation

public enum DanburiteTileSparkStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case glint
    case star
    case confetti
}

public enum DanburiteTileSparkError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct DanburiteTileSparkSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.5
    public static let minDurationSeconds: Double = 0.15
    public static let maxDurationSeconds: Double = 1.6

    public static let defaultSpreadPoints: Double = 22.0
    public static let minSpreadPoints: Double = 6.0
    public static let maxSpreadPoints: Double = 64.0

    public static let defaultOpacity: Double = 0.9
    public static let minOpacity: Double = 0.2
    public static let maxOpacity: Double = 1.0

    public static let defaultParticleCount: Int = 8
    public static let minAllowedParticleCount: Int = 2
    public static let maxAllowedParticleCount: Int = 24

    public var isEnabled: Bool
    public var style: DanburiteTileSparkStyle
    public var durationSeconds: Double
    public var spreadPoints: Double
    public var opacity: Double
    public var particleCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: DanburiteTileSparkStyle = .glint,
        durationSeconds: Double = Self.defaultDurationSeconds,
        spreadPoints: Double = Self.defaultSpreadPoints,
        opacity: Double = Self.defaultOpacity,
        particleCount: Int = Self.defaultParticleCount,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.spreadPoints = Self.clampSpreadPoints(spreadPoints)
        self.opacity = Self.clampOpacity(opacity)
        self.particleCount = Self.clampParticleCount(particleCount)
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

    public static func clampParticleCount(_ value: Int) -> Int {
        min(max(value, minAllowedParticleCount), maxAllowedParticleCount)
    }

    public func normalized() -> DanburiteTileSparkSettings {
        DanburiteTileSparkSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            spreadPoints: spreadPoints,
            opacity: opacity,
            particleCount: particleCount,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedSpark(
        energyScale: Double,
        isReduceMotionEnabled: Bool
    ) -> DanburiteTileSparkPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off else {
            return DanburiteTileSparkPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                spreadPoints: 0.0,
                opacity: 0.0,
                particleCount: 0
            )
        }

        let safeScale: Double
        if energyScale.isFinite {
            let bounded = min(max(energyScale, 0.5), 2.0)
            safeScale = bounded == 0.0 ? 0.5 : bounded
        } else if energyScale == .infinity {
            safeScale = 2.0
        } else {
            safeScale = 1.0
        }

        let resolvedSpread = Self.clampSpreadPoints(clamped.spreadPoints * safeScale)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return DanburiteTileSparkPlan(
                isVisible: true,
                style: .glint,
                durationSeconds: 0.0,
                spreadPoints: 0.0,
                opacity: clamped.opacity,
                particleCount: Self.minAllowedParticleCount
            )
        }

        return DanburiteTileSparkPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            spreadPoints: resolvedSpread,
            opacity: clamped.opacity,
            particleCount: clamped.particleCount
        )
    }
}

public struct DanburiteTileSparkPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: DanburiteTileSparkStyle
    public let durationSeconds: Double
    public let spreadPoints: Double
    public let opacity: Double
    public let particleCount: Int

    public init(
        isVisible: Bool,
        style: DanburiteTileSparkStyle,
        durationSeconds: Double,
        spreadPoints: Double,
        opacity: Double,
        particleCount: Int
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.spreadPoints = spreadPoints == 0.0 ? 0.0 : spreadPoints
        self.opacity = opacity == 0.0 ? 0.0 : opacity
        self.particleCount = max(particleCount, 0)
    }
}

public final class DanburiteTileSparkPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.danburiteTileSparkPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = DanburiteTileSparkPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> DanburiteTileSparkSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(DanburiteTileSparkSettings.self, from: data) else {
            return DanburiteTileSparkSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: DanburiteTileSparkSettings) -> Result<Void, DanburiteTileSparkError> {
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
