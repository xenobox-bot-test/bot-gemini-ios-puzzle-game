import Foundation

public enum YugawaraliteHintShimmerStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case calm
    case shimmer
    case bright
}

public enum YugawaraliteHintShimmerError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct YugawaraliteHintShimmerSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.58
    public static let minDurationSeconds: Double = 0.1
    public static let maxDurationSeconds: Double = 2.6

    public static let defaultShimmerWidth: Double = 4.8
    public static let minShimmerWidth: Double = 0.8
    public static let maxShimmerWidth: Double = 19.0

    public static let defaultOpacity: Double = 0.84
    public static let minOpacity: Double = 0.14
    public static let maxOpacity: Double = 1.0

    public static let defaultMinComboCount: Int = 3
    public static let minAllowedComboCount: Int = 1
    public static let maxAllowedComboCount: Int = 22

    public var isEnabled: Bool
    public var style: YugawaraliteHintShimmerStyle
    public var durationSeconds: Double
    public var shimmerWidth: Double
    public var opacity: Double
    public var minComboCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: YugawaraliteHintShimmerStyle = .calm,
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

    public func normalized() -> YugawaraliteHintShimmerSettings {
        YugawaraliteHintShimmerSettings(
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
    ) -> YugawaraliteHintShimmerPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, comboCount >= clamped.minComboCount else {
            return YugawaraliteHintShimmerPlan(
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
            return YugawaraliteHintShimmerPlan(
                isVisible: true,
                style: .calm,
                durationSeconds: 0.0,
                shimmerWidth: clamped.shimmerWidth,
                opacity: clamped.opacity
            )
        }

        return YugawaraliteHintShimmerPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            shimmerWidth: resolvedWidth,
            opacity: clamped.opacity
        )
    }
}

public struct YugawaraliteHintShimmerPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: YugawaraliteHintShimmerStyle
    public let durationSeconds: Double
    public let shimmerWidth: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: YugawaraliteHintShimmerStyle,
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

public final class YugawaraliteHintShimmerPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.yugawaraliteHintShimmerPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = YugawaraliteHintShimmerPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> YugawaraliteHintShimmerSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(YugawaraliteHintShimmerSettings.self, from: data) else {
            return YugawaraliteHintShimmerSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: YugawaraliteHintShimmerSettings) -> Result<Void, YugawaraliteHintShimmerError> {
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
