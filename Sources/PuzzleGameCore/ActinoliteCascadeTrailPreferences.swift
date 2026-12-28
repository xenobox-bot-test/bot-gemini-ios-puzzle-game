import Foundation

public enum ActinoliteCascadeTrailStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case faint
    case streak
    case ribbon
}

public enum ActinoliteCascadeTrailError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct ActinoliteCascadeTrailSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.48
    public static let minDurationSeconds: Double = 0.1
    public static let maxDurationSeconds: Double = 2.0

    public static let defaultTrailLength: Double = 24.0
    public static let minTrailLength: Double = 4.0
    public static let maxTrailLength: Double = 72.0

    public static let defaultOpacity: Double = 0.72
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinCascadeCount: Int = 2
    public static let minAllowedCascadeCount: Int = 1
    public static let maxAllowedCascadeCount: Int = 15

    public var isEnabled: Bool
    public var style: ActinoliteCascadeTrailStyle
    public var durationSeconds: Double
    public var trailLength: Double
    public var opacity: Double
    public var minCascadeCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: ActinoliteCascadeTrailStyle = .faint,
        durationSeconds: Double = Self.defaultDurationSeconds,
        trailLength: Double = Self.defaultTrailLength,
        opacity: Double = Self.defaultOpacity,
        minCascadeCount: Int = Self.defaultMinCascadeCount,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.trailLength = Self.clampTrailLength(trailLength)
        self.opacity = Self.clampOpacity(opacity)
        self.minCascadeCount = Self.clampMinCascadeCount(minCascadeCount)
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

    public static func clampTrailLength(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxTrailLength }
            if value == -.infinity { return minTrailLength }
            return defaultTrailLength
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minTrailLength), maxTrailLength)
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

    public static func clampMinCascadeCount(_ value: Int) -> Int {
        min(max(value, minAllowedCascadeCount), maxAllowedCascadeCount)
    }

    public func normalized() -> ActinoliteCascadeTrailSettings {
        ActinoliteCascadeTrailSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            trailLength: trailLength,
            opacity: opacity,
            minCascadeCount: minCascadeCount,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedTrail(
        cascadeCount: Int,
        lengthScale: Double,
        isReduceMotionEnabled: Bool
    ) -> ActinoliteCascadeTrailPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, cascadeCount >= clamped.minCascadeCount else {
            return ActinoliteCascadeTrailPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                trailLength: 0.0,
                opacity: 0.0
            )
        }

        let safeScale: Double
        if lengthScale.isFinite {
            let normalizedScale = lengthScale == 0.0 ? 0.0 : lengthScale
            safeScale = min(max(normalizedScale, 0.5), 2.0)
        } else if lengthScale == .infinity {
            safeScale = 2.0
        } else if lengthScale == -.infinity {
            safeScale = 0.5
        } else {
            safeScale = 1.0
        }

        let resolvedLength = Self.clampTrailLength(clamped.trailLength * safeScale)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return ActinoliteCascadeTrailPlan(
                isVisible: true,
                style: .faint,
                durationSeconds: 0.0,
                trailLength: clamped.trailLength,
                opacity: clamped.opacity
            )
        }

        return ActinoliteCascadeTrailPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            trailLength: resolvedLength,
            opacity: clamped.opacity
        )
    }
}

public struct ActinoliteCascadeTrailPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: ActinoliteCascadeTrailStyle
    public let durationSeconds: Double
    public let trailLength: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: ActinoliteCascadeTrailStyle,
        durationSeconds: Double,
        trailLength: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.trailLength = trailLength == 0.0 ? 0.0 : trailLength
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class ActinoliteCascadeTrailPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.actinoliteCascadeTrailPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = ActinoliteCascadeTrailPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> ActinoliteCascadeTrailSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(ActinoliteCascadeTrailSettings.self, from: data) else {
            return ActinoliteCascadeTrailSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: ActinoliteCascadeTrailSettings) -> Result<Void, ActinoliteCascadeTrailError> {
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
