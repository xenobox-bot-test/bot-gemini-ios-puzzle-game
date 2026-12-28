import Foundation

public enum ThaumasiteSwapArcStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case low
    case arch
    case vault
}

public enum ThaumasiteSwapArcError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct ThaumasiteSwapArcSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.36
    public static let minDurationSeconds: Double = 0.08
    public static let maxDurationSeconds: Double = 1.8

    public static let defaultArcRadius: Double = 14.0
    public static let minArcRadius: Double = 2.0
    public static let maxArcRadius: Double = 48.0

    public static let defaultOpacity: Double = 0.86
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinMoveCount: Int = 1
    public static let minAllowedMoveCount: Int = 1
    public static let maxAllowedMoveCount: Int = 50

    public var isEnabled: Bool
    public var style: ThaumasiteSwapArcStyle
    public var durationSeconds: Double
    public var arcRadius: Double
    public var opacity: Double
    public var minMoveCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: ThaumasiteSwapArcStyle = .low,
        durationSeconds: Double = Self.defaultDurationSeconds,
        arcRadius: Double = Self.defaultArcRadius,
        opacity: Double = Self.defaultOpacity,
        minMoveCount: Int = Self.defaultMinMoveCount,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.arcRadius = Self.clampArcRadius(arcRadius)
        self.opacity = Self.clampOpacity(opacity)
        self.minMoveCount = Self.clampMinMoveCount(minMoveCount)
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

    public static func clampArcRadius(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxArcRadius }
            if value == -.infinity { return minArcRadius }
            return defaultArcRadius
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minArcRadius), maxArcRadius)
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

    public static func clampMinMoveCount(_ value: Int) -> Int {
        min(max(value, minAllowedMoveCount), maxAllowedMoveCount)
    }

    public func normalized() -> ThaumasiteSwapArcSettings {
        ThaumasiteSwapArcSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            arcRadius: arcRadius,
            opacity: opacity,
            minMoveCount: minMoveCount,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedArc(
        moveCount: Int,
        scaleMultiplier: Double,
        isReduceMotionEnabled: Bool
    ) -> ThaumasiteSwapArcPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, moveCount >= clamped.minMoveCount else {
            return ThaumasiteSwapArcPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                arcRadius: 0.0,
                opacity: 0.0
            )
        }

        let safeMultiplier: Double
        if scaleMultiplier.isFinite {
            let normalizedMultiplier = scaleMultiplier == 0.0 ? 0.0 : scaleMultiplier
            safeMultiplier = min(max(normalizedMultiplier, 0.5), 2.0)
        } else if scaleMultiplier == .infinity {
            safeMultiplier = 2.0
        } else if scaleMultiplier == -.infinity {
            safeMultiplier = 0.5
        } else {
            safeMultiplier = 1.0
        }

        let resolvedRadius = Self.clampArcRadius(clamped.arcRadius * safeMultiplier)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return ThaumasiteSwapArcPlan(
                isVisible: true,
                style: .low,
                durationSeconds: 0.0,
                arcRadius: 0.0,
                opacity: clamped.opacity
            )
        }

        return ThaumasiteSwapArcPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            arcRadius: resolvedRadius,
            opacity: clamped.opacity
        )
    }
}

public struct ThaumasiteSwapArcPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: ThaumasiteSwapArcStyle
    public let durationSeconds: Double
    public let arcRadius: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: ThaumasiteSwapArcStyle,
        durationSeconds: Double,
        arcRadius: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.arcRadius = arcRadius == 0.0 ? 0.0 : arcRadius
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class ThaumasiteSwapArcPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.thaumasiteSwapArcPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = ThaumasiteSwapArcPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> ThaumasiteSwapArcSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(ThaumasiteSwapArcSettings.self, from: data) else {
            return ThaumasiteSwapArcSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: ThaumasiteSwapArcSettings) -> Result<Void, ThaumasiteSwapArcError> {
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
