import Foundation

public enum KornerupineMatchRingStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case thin
    case pulse
    case doubleRing
}

public enum KornerupineMatchRingError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct KornerupineMatchRingSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.5
    public static let minDurationSeconds: Double = 0.1
    public static let maxDurationSeconds: Double = 2.0

    public static let defaultRingWidthPoints: Double = 3.0
    public static let minRingWidthPoints: Double = 0.0
    public static let maxRingWidthPoints: Double = 14.0

    public static let defaultOpacity: Double = 0.8
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinMatchSize: Int = 3
    public static let minAllowedMatchSize: Int = 2
    public static let maxAllowedMatchSize: Int = 12

    public var isEnabled: Bool
    public var style: KornerupineMatchRingStyle
    public var durationSeconds: Double
    public var ringWidthPoints: Double
    public var opacity: Double
    public var minMatchSize: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: KornerupineMatchRingStyle = .thin,
        durationSeconds: Double = Self.defaultDurationSeconds,
        ringWidthPoints: Double = Self.defaultRingWidthPoints,
        opacity: Double = Self.defaultOpacity,
        minMatchSize: Int = Self.defaultMinMatchSize,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.ringWidthPoints = Self.clampRingWidthPoints(ringWidthPoints)
        self.opacity = Self.clampOpacity(opacity)
        self.minMatchSize = Self.clampMinMatchSize(minMatchSize)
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

    public static func clampRingWidthPoints(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxRingWidthPoints }
            if value == -.infinity { return minRingWidthPoints }
            return defaultRingWidthPoints
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minRingWidthPoints), maxRingWidthPoints)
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

    public static func clampMinMatchSize(_ value: Int) -> Int {
        min(max(value, minAllowedMatchSize), maxAllowedMatchSize)
    }

    public func normalized() -> KornerupineMatchRingSettings {
        KornerupineMatchRingSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            ringWidthPoints: ringWidthPoints,
            opacity: opacity,
            minMatchSize: minMatchSize,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedRing(
        matchSize: Int,
        widthScale: Double,
        isReduceMotionEnabled: Bool
    ) -> KornerupineMatchRingPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, matchSize >= clamped.minMatchSize else {
            return KornerupineMatchRingPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                ringWidthPoints: 0.0,
                opacity: 0.0
            )
        }

        let safeScale: Double
        if widthScale.isFinite {
            let bounded = min(max(widthScale, 0.5), 2.0)
            safeScale = bounded == 0.0 ? 0.5 : bounded
        } else if widthScale == .infinity {
            safeScale = 2.0
        } else {
            safeScale = 1.0
        }

        let resolvedWidth = Self.clampRingWidthPoints(clamped.ringWidthPoints * safeScale)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return KornerupineMatchRingPlan(
                isVisible: true,
                style: .thin,
                durationSeconds: 0.0,
                ringWidthPoints: 0.0,
                opacity: clamped.opacity
            )
        }

        return KornerupineMatchRingPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            ringWidthPoints: resolvedWidth,
            opacity: clamped.opacity
        )
    }
}

public struct KornerupineMatchRingPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: KornerupineMatchRingStyle
    public let durationSeconds: Double
    public let ringWidthPoints: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: KornerupineMatchRingStyle,
        durationSeconds: Double,
        ringWidthPoints: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.ringWidthPoints = ringWidthPoints == 0.0 ? 0.0 : ringWidthPoints
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class KornerupineMatchRingPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.kornerupineMatchRingPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = KornerupineMatchRingPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> KornerupineMatchRingSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(KornerupineMatchRingSettings.self, from: data) else {
            return KornerupineMatchRingSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: KornerupineMatchRingSettings) -> Result<Void, KornerupineMatchRingError> {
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
