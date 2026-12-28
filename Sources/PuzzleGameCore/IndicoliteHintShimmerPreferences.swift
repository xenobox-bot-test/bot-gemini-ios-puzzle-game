import Foundation

public enum IndicoliteHintShimmerStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case soft
    case sweep
    case prism
}

public enum IndicoliteHintShimmerError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct IndicoliteHintShimmerSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.85
    public static let minDurationSeconds: Double = 0.2
    public static let maxDurationSeconds: Double = 3.6

    public static let defaultShimmerWidth: Double = 14.0
    public static let minShimmerWidth: Double = 3.0
    public static let maxShimmerWidth: Double = 48.0

    public static let defaultOpacity: Double = 0.7
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinIdleSeconds: Int = 5
    public static let minAllowedIdleSeconds: Int = 1
    public static let maxAllowedIdleSeconds: Int = 60

    public var isEnabled: Bool
    public var style: IndicoliteHintShimmerStyle
    public var durationSeconds: Double
    public var shimmerWidth: Double
    public var opacity: Double
    public var minIdleSeconds: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: IndicoliteHintShimmerStyle = .soft,
        durationSeconds: Double = Self.defaultDurationSeconds,
        shimmerWidth: Double = Self.defaultShimmerWidth,
        opacity: Double = Self.defaultOpacity,
        minIdleSeconds: Int = Self.defaultMinIdleSeconds,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.shimmerWidth = Self.clampShimmerWidth(shimmerWidth)
        self.opacity = Self.clampOpacity(opacity)
        self.minIdleSeconds = Self.clampMinIdleSeconds(minIdleSeconds)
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

    public static func clampShimmerWidth(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxShimmerWidth }
            if value == -.infinity { return minShimmerWidth }
            return defaultShimmerWidth
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minShimmerWidth), maxShimmerWidth)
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

    public static func clampMinIdleSeconds(_ value: Int) -> Int {
        min(max(value, minAllowedIdleSeconds), maxAllowedIdleSeconds)
    }

    public func normalized() -> IndicoliteHintShimmerSettings {
        IndicoliteHintShimmerSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            shimmerWidth: shimmerWidth,
            opacity: opacity,
            minIdleSeconds: minIdleSeconds,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedShimmer(
        idleSeconds: Int,
        scaleMultiplier: Double,
        isReduceMotionEnabled: Bool
    ) -> IndicoliteHintShimmerPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, idleSeconds >= clamped.minIdleSeconds else {
            return IndicoliteHintShimmerPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                shimmerWidth: 0.0,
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

        let resolvedWidth = Self.clampShimmerWidth(clamped.shimmerWidth * safeMultiplier)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return IndicoliteHintShimmerPlan(
                isVisible: true,
                style: .soft,
                durationSeconds: 0.0,
                shimmerWidth: clamped.shimmerWidth,
                opacity: clamped.opacity
            )
        }

        return IndicoliteHintShimmerPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            shimmerWidth: resolvedWidth,
            opacity: clamped.opacity
        )
    }
}

public struct IndicoliteHintShimmerPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: IndicoliteHintShimmerStyle
    public let durationSeconds: Double
    public let shimmerWidth: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: IndicoliteHintShimmerStyle,
        durationSeconds: Double,
        shimmerWidth: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.shimmerWidth = shimmerWidth == 0.0 ? 0.0 : shimmerWidth
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class IndicoliteHintShimmerPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.indicoliteHintShimmerPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = IndicoliteHintShimmerPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> IndicoliteHintShimmerSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(IndicoliteHintShimmerSettings.self, from: data) else {
            return IndicoliteHintShimmerSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: IndicoliteHintShimmerSettings) -> Result<Void, IndicoliteHintShimmerError> {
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
