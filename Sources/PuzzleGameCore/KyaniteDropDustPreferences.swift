import Foundation

public enum KyaniteDropDustStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case puff
    case scatter
    case crispLine
}

public enum KyaniteDropDustError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct KyaniteDropDustSettings: Codable, Sendable, Equatable {
    public static let defaultParticleCount: Int = 6
    public static let minParticleCount: Int = 2
    public static let maxParticleCount: Int = 14

    public static let defaultRadiusPoints: Double = 20.0
    public static let minRadiusPoints: Double = 6.0
    public static let maxRadiusPoints: Double = 48.0

    public static let defaultDurationMs: Double = 210.0
    public static let minDurationMs: Double = 70.0
    public static let maxDurationMs: Double = 500.0

    public static let defaultOpacity: Double = 0.5
    public static let minOpacity: Double = 0.08
    public static let maxOpacity: Double = 0.9

    public var isEnabled: Bool
    public var style: KyaniteDropDustStyle
    public var particleCount: Int
    public var radiusPoints: Double
    public var durationMs: Double
    public var opacity: Double
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: KyaniteDropDustStyle = .puff,
        particleCount: Int = Self.defaultParticleCount,
        radiusPoints: Double = Self.defaultRadiusPoints,
        durationMs: Double = Self.defaultDurationMs,
        opacity: Double = Self.defaultOpacity,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.particleCount = Self.clampParticleCount(particleCount)
        self.radiusPoints = Self.clampRadiusPoints(radiusPoints)
        self.durationMs = Self.clampDurationMs(durationMs)
        self.opacity = Self.clampOpacity(opacity)
        self.respectsReduceMotion = respectsReduceMotion
    }

    public static func clampParticleCount(_ value: Int) -> Int {
        min(max(value, minParticleCount), maxParticleCount)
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

    public static func clampDurationMs(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxDurationMs }
            if value == -.infinity { return minDurationMs }
            return defaultDurationMs
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minDurationMs), maxDurationMs)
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

    public func normalized() -> KyaniteDropDustSettings {
        KyaniteDropDustSettings(
            isEnabled: isEnabled,
            style: style,
            particleCount: particleCount,
            radiusPoints: radiusPoints,
            durationMs: durationMs,
            opacity: opacity,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedDust(
        dropDistanceTiles: Double,
        isReduceMotionEnabled: Bool
    ) -> KyaniteDropDustPlan {
        let clamped = normalized()
        let safeDistance: Double
        if dropDistanceTiles.isFinite {
            let positive = max(dropDistanceTiles, 0.0)
            safeDistance = positive == 0.0 ? 0.0 : positive
        } else if dropDistanceTiles == .infinity {
            safeDistance = 6.0
        } else {
            safeDistance = 0.0
        }

        guard clamped.isEnabled, clamped.style != .off, safeDistance > 0.0 else {
            return KyaniteDropDustPlan(
                isVisible: false,
                style: .off,
                particleCount: 0,
                radiusPoints: 0.0,
                durationMs: 0.0,
                opacity: 0.0
            )
        }

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return KyaniteDropDustPlan(
                isVisible: false,
                style: .off,
                particleCount: 0,
                radiusPoints: 0.0,
                durationMs: 0.0,
                opacity: 0.0
            )
        }

        let impactScale = min(1.0 + min(safeDistance, 6.0) * 0.1, 1.6)
        return KyaniteDropDustPlan(
            isVisible: true,
            style: clamped.style,
            particleCount: Self.clampParticleCount(Int((Double(clamped.particleCount) * impactScale).rounded())),
            radiusPoints: Self.clampRadiusPoints(clamped.radiusPoints * impactScale),
            durationMs: clamped.durationMs,
            opacity: Self.clampOpacity(clamped.opacity * min(0.85 + safeDistance * 0.05, 1.15))
        )
    }
}

public struct KyaniteDropDustPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: KyaniteDropDustStyle
    public let particleCount: Int
    public let radiusPoints: Double
    public let durationMs: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: KyaniteDropDustStyle,
        particleCount: Int,
        radiusPoints: Double,
        durationMs: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.particleCount = particleCount
        self.radiusPoints = radiusPoints == 0.0 ? 0.0 : radiusPoints
        self.durationMs = durationMs == 0.0 ? 0.0 : durationMs
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class KyaniteDropDustPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.kyaniteDropDustPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = KyaniteDropDustPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> KyaniteDropDustSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(KyaniteDropDustSettings.self, from: data) else {
            return KyaniteDropDustSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: KyaniteDropDustSettings) -> Result<Void, KyaniteDropDustError> {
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
