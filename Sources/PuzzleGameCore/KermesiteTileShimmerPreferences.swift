import Foundation

public enum KermesiteTileShimmerStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case soft
    case bright
    case prism
}

public enum KermesiteTileShimmerError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct KermesiteTileShimmerSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.74
    public static let minDurationSeconds: Double = 0.15
    public static let maxDurationSeconds: Double = 3.2

    public static let defaultShimmerWidth: Double = 3.0
    public static let minShimmerWidth: Double = 0.6
    public static let maxShimmerWidth: Double = 12.0

    public static let defaultOpacity: Double = 0.82
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinComboCount: Int = 2
    public static let minAllowedComboCount: Int = 1
    public static let maxAllowedComboCount: Int = 28

    public var isEnabled: Bool
    public var style: KermesiteTileShimmerStyle
    public var durationSeconds: Double
    public var shimmerWidth: Double
    public var opacity: Double
    public var minComboCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: KermesiteTileShimmerStyle = .soft,
        durationSeconds: Double = Self.defaultDurationSeconds,
        shimmerWidth: Double = Self.defaultShimmerWidth,
        opacity: Double = Self.defaultOpacity,
        minComboCount: Int = Self.defaultMinComboCount,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.shimmerWidth = Self.clampShimmerWidth(shimmerWidth)
        self.opacity = Self.clampOpacity(opacity)
        self.minComboCount = Self.clampMinComboCount(minComboCount)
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

    public static func clampMinComboCount(_ value: Int) -> Int {
        min(max(value, minAllowedComboCount), maxAllowedComboCount)
    }

    public func normalized() -> KermesiteTileShimmerSettings {
        KermesiteTileShimmerSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            shimmerWidth: shimmerWidth,
            opacity: opacity,
            minComboCount: minComboCount,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedShimmer(
        comboCount: Int,
        scaleMultiplier: Double,
        isReduceMotionEnabled: Bool
    ) -> KermesiteTileShimmerPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, comboCount >= clamped.minComboCount else {
            return KermesiteTileShimmerPlan(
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
            return KermesiteTileShimmerPlan(
                isVisible: true,
                style: .soft,
                durationSeconds: 0.0,
                shimmerWidth: clamped.shimmerWidth,
                opacity: clamped.opacity
            )
        }

        return KermesiteTileShimmerPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            shimmerWidth: resolvedWidth,
            opacity: clamped.opacity
        )
    }
}

public struct KermesiteTileShimmerPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: KermesiteTileShimmerStyle
    public let durationSeconds: Double
    public let shimmerWidth: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: KermesiteTileShimmerStyle,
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

public final class KermesiteTileShimmerPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.kermesiteTileShimmerPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = KermesiteTileShimmerPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> KermesiteTileShimmerSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(KermesiteTileShimmerSettings.self, from: data) else {
            return KermesiteTileShimmerSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: KermesiteTileShimmerSettings) -> Result<Void, KermesiteTileShimmerError> {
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
