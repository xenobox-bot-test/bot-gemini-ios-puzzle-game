import Foundation

public enum GypsumBoardDustStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case mist
    case puff
    case drift
}

public enum GypsumBoardDustError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct GypsumBoardDustSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.58
    public static let minDurationSeconds: Double = 0.1
    public static let maxDurationSeconds: Double = 2.4

    public static let defaultParticleRadius: Double = 6.0
    public static let minParticleRadius: Double = 1.0
    public static let maxParticleRadius: Double = 20.0

    public static let defaultOpacity: Double = 0.68
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinClearCount: Int = 3
    public static let minAllowedClearCount: Int = 1
    public static let maxAllowedClearCount: Int = 30

    public var isEnabled: Bool
    public var style: GypsumBoardDustStyle
    public var durationSeconds: Double
    public var particleRadius: Double
    public var opacity: Double
    public var minClearCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: GypsumBoardDustStyle = .mist,
        durationSeconds: Double = Self.defaultDurationSeconds,
        particleRadius: Double = Self.defaultParticleRadius,
        opacity: Double = Self.defaultOpacity,
        minClearCount: Int = Self.defaultMinClearCount,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.particleRadius = Self.clampParticleRadius(particleRadius)
        self.opacity = Self.clampOpacity(opacity)
        self.minClearCount = Self.clampMinClearCount(minClearCount)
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

    public static func clampParticleRadius(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxParticleRadius }
            if value == -.infinity { return minParticleRadius }
            return defaultParticleRadius
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minParticleRadius), maxParticleRadius)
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

    public static func clampMinClearCount(_ value: Int) -> Int {
        min(max(value, minAllowedClearCount), maxAllowedClearCount)
    }

    public func normalized() -> GypsumBoardDustSettings {
        GypsumBoardDustSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            particleRadius: particleRadius,
            opacity: opacity,
            minClearCount: minClearCount,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedDust(
        clearCount: Int,
        radiusScale: Double,
        isReduceMotionEnabled: Bool
    ) -> GypsumBoardDustPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, clearCount >= clamped.minClearCount else {
            return GypsumBoardDustPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                particleRadius: 0.0,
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

        let resolvedRadius = Self.clampParticleRadius(clamped.particleRadius * safeScale)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return GypsumBoardDustPlan(
                isVisible: true,
                style: .mist,
                durationSeconds: 0.0,
                particleRadius: clamped.particleRadius,
                opacity: clamped.opacity
            )
        }

        return GypsumBoardDustPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            particleRadius: resolvedRadius,
            opacity: clamped.opacity
        )
    }
}

public struct GypsumBoardDustPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: GypsumBoardDustStyle
    public let durationSeconds: Double
    public let particleRadius: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: GypsumBoardDustStyle,
        durationSeconds: Double,
        particleRadius: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.particleRadius = particleRadius == 0.0 ? 0.0 : particleRadius
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class GypsumBoardDustPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.gypsumBoardDustPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = GypsumBoardDustPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> GypsumBoardDustSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(GypsumBoardDustSettings.self, from: data) else {
            return GypsumBoardDustSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: GypsumBoardDustSettings) -> Result<Void, GypsumBoardDustError> {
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
