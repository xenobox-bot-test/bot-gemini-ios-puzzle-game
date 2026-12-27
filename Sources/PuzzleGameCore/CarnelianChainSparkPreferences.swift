import Foundation

public enum CarnelianChainSparkStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case trail
    case arc
    case comet
}

public enum CarnelianChainSparkError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct CarnelianChainSparkSettings: Codable, Sendable, Equatable {
    public static let defaultDensity: Double = 1.0
    public static let minDensity: Double = 0.25
    public static let maxDensity: Double = 2.5

    public static let defaultDurationMs: Double = 280.0
    public static let minDurationMs: Double = 90.0
    public static let maxDurationMs: Double = 650.0

    public static let defaultFadeExponent: Double = 1.4
    public static let minFadeExponent: Double = 0.5
    public static let maxFadeExponent: Double = 3.0

    public static let defaultMinChainLength: Int = 2
    public static let minAllowedChainLength: Int = 2
    public static let maxAllowedChainLength: Int = 10

    public var isEnabled: Bool
    public var style: CarnelianChainSparkStyle
    public var density: Double
    public var durationMs: Double
    public var fadeExponent: Double
    public var minChainLength: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: CarnelianChainSparkStyle = .trail,
        density: Double = Self.defaultDensity,
        durationMs: Double = Self.defaultDurationMs,
        fadeExponent: Double = Self.defaultFadeExponent,
        minChainLength: Int = Self.defaultMinChainLength,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.density = Self.clampDensity(density)
        self.durationMs = Self.clampDurationMs(durationMs)
        self.fadeExponent = Self.clampFadeExponent(fadeExponent)
        self.minChainLength = Self.clampMinChainLength(minChainLength)
        self.respectsReduceMotion = respectsReduceMotion
    }

    public static func clampDensity(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxDensity }
            if value == -.infinity { return minDensity }
            return defaultDensity
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minDensity), maxDensity)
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

    public static func clampFadeExponent(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxFadeExponent }
            if value == -.infinity { return minFadeExponent }
            return defaultFadeExponent
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minFadeExponent), maxFadeExponent)
    }

    public static func clampMinChainLength(_ value: Int) -> Int {
        min(max(value, minAllowedChainLength), maxAllowedChainLength)
    }

    public func normalized() -> CarnelianChainSparkSettings {
        CarnelianChainSparkSettings(
            isEnabled: isEnabled,
            style: style,
            density: density,
            durationMs: durationMs,
            fadeExponent: fadeExponent,
            minChainLength: minChainLength,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedSparkChain(
        chainLength: Int,
        speedMultiplier: Double,
        isReduceMotionEnabled: Bool
    ) -> CarnelianChainSparkPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, chainLength >= clamped.minChainLength else {
            return CarnelianChainSparkPlan(
                isVisible: false,
                style: .off,
                sparkCount: 0,
                durationMs: 0.0,
                fadeExponent: 1.0
            )
        }

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return CarnelianChainSparkPlan(
                isVisible: true,
                style: .trail,
                sparkCount: 2,
                durationMs: min(clamped.durationMs, 140.0),
                fadeExponent: 1.0
            )
        }

        let safeSpeed: Double
        if speedMultiplier.isFinite {
            let bounded = min(max(speedMultiplier, 0.5), 2.5)
            safeSpeed = bounded == 0.0 ? 0.5 : bounded
        } else if speedMultiplier == .infinity {
            safeSpeed = 2.5
        } else {
            safeSpeed = 1.0
        }

        let rawCount = (Double(min(chainLength, 12)) * 2.0 * clamped.density).rounded()
        let count = min(max(Int(rawCount), 2), 40)
        let resolvedDuration = Self.clampDurationMs(clamped.durationMs / safeSpeed)

        return CarnelianChainSparkPlan(
            isVisible: true,
            style: clamped.style,
            sparkCount: count,
            durationMs: resolvedDuration,
            fadeExponent: clamped.fadeExponent
        )
    }
}

public struct CarnelianChainSparkPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: CarnelianChainSparkStyle
    public let sparkCount: Int
    public let durationMs: Double
    public let fadeExponent: Double

    public init(
        isVisible: Bool,
        style: CarnelianChainSparkStyle,
        sparkCount: Int,
        durationMs: Double,
        fadeExponent: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.sparkCount = sparkCount
        self.durationMs = durationMs == 0.0 ? 0.0 : durationMs
        self.fadeExponent = fadeExponent == 0.0 ? 0.0 : fadeExponent
    }
}

public final class CarnelianChainSparkPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.carnelianChainSparkPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = CarnelianChainSparkPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> CarnelianChainSparkSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(CarnelianChainSparkSettings.self, from: data) else {
            return CarnelianChainSparkSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: CarnelianChainSparkSettings) -> Result<Void, CarnelianChainSparkError> {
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
