import Foundation

public enum VanadiniteChainBurstStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case spark
    case fan
    case burst
}

public enum VanadiniteChainBurstError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct VanadiniteChainBurstSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.52
    public static let minDurationSeconds: Double = 0.12
    public static let maxDurationSeconds: Double = 1.8

    public static let defaultRadiusPoints: Double = 30.0
    public static let minRadiusPoints: Double = 8.0
    public static let maxRadiusPoints: Double = 84.0

    public static let defaultOpacity: Double = 0.8
    public static let minOpacity: Double = 0.15
    public static let maxOpacity: Double = 1.0

    public static let defaultMinChainCount: Int = 2
    public static let minAllowedChainCount: Int = 1
    public static let maxAllowedChainCount: Int = 12

    public var isEnabled: Bool
    public var style: VanadiniteChainBurstStyle
    public var durationSeconds: Double
    public var radiusPoints: Double
    public var opacity: Double
    public var minChainCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: VanadiniteChainBurstStyle = .spark,
        durationSeconds: Double = Self.defaultDurationSeconds,
        radiusPoints: Double = Self.defaultRadiusPoints,
        opacity: Double = Self.defaultOpacity,
        minChainCount: Int = Self.defaultMinChainCount,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.radiusPoints = Self.clampRadiusPoints(radiusPoints)
        self.opacity = Self.clampOpacity(opacity)
        self.minChainCount = Self.clampMinChainCount(minChainCount)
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

    public static func clampMinChainCount(_ value: Int) -> Int {
        min(max(value, minAllowedChainCount), maxAllowedChainCount)
    }

    public func normalized() -> VanadiniteChainBurstSettings {
        VanadiniteChainBurstSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            radiusPoints: radiusPoints,
            opacity: opacity,
            minChainCount: minChainCount,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedBurst(
        chainCount: Int,
        radiusScale: Double,
        isReduceMotionEnabled: Bool
    ) -> VanadiniteChainBurstPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, chainCount >= clamped.minChainCount else {
            return VanadiniteChainBurstPlan(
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
            return VanadiniteChainBurstPlan(
                isVisible: true,
                style: .spark,
                durationSeconds: 0.0,
                radiusPoints: clamped.radiusPoints,
                opacity: clamped.opacity
            )
        }

        return VanadiniteChainBurstPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            radiusPoints: resolvedRadius,
            opacity: clamped.opacity
        )
    }
}

public struct VanadiniteChainBurstPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: VanadiniteChainBurstStyle
    public let durationSeconds: Double
    public let radiusPoints: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: VanadiniteChainBurstStyle,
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

public final class VanadiniteChainBurstPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.vanadiniteChainBurstPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = VanadiniteChainBurstPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> VanadiniteChainBurstSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(VanadiniteChainBurstSettings.self, from: data) else {
            return VanadiniteChainBurstSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: VanadiniteChainBurstSettings) -> Result<Void, VanadiniteChainBurstError> {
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
