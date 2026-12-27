import Foundation

public enum CelestiteTileGlintStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case diagonal
    case shimmer
    case starlight
}

public enum CelestiteTileGlintError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct CelestiteTileGlintSettings: Codable, Sendable, Equatable {
    public static let defaultIntervalSeconds: Double = 4.5
    public static let minIntervalSeconds: Double = 1.5
    public static let maxIntervalSeconds: Double = 15.0

    public static let defaultSweepDurationMs: Double = 420.0
    public static let minSweepDurationMs: Double = 120.0
    public static let maxSweepDurationMs: Double = 1200.0

    public static let defaultOpacity: Double = 0.45
    public static let minOpacity: Double = 0.05
    public static let maxOpacity: Double = 0.9

    public static let defaultMinTierLevel: Int = 3
    public static let minAllowedTierLevel: Int = 1
    public static let maxAllowedTierLevel: Int = 12

    public var isEnabled: Bool
    public var style: CelestiteTileGlintStyle
    public var intervalSeconds: Double
    public var sweepDurationMs: Double
    public var opacity: Double
    public var minTierLevel: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: CelestiteTileGlintStyle = .diagonal,
        intervalSeconds: Double = Self.defaultIntervalSeconds,
        sweepDurationMs: Double = Self.defaultSweepDurationMs,
        opacity: Double = Self.defaultOpacity,
        minTierLevel: Int = Self.defaultMinTierLevel,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.intervalSeconds = Self.clampIntervalSeconds(intervalSeconds)
        self.sweepDurationMs = Self.clampSweepDurationMs(sweepDurationMs)
        self.opacity = Self.clampOpacity(opacity)
        self.minTierLevel = Self.clampMinTierLevel(minTierLevel)
        self.respectsReduceMotion = respectsReduceMotion
    }

    public static func clampIntervalSeconds(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxIntervalSeconds }
            if value == -.infinity { return minIntervalSeconds }
            return defaultIntervalSeconds
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minIntervalSeconds), maxIntervalSeconds)
    }

    public static func clampSweepDurationMs(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxSweepDurationMs }
            if value == -.infinity { return minSweepDurationMs }
            return defaultSweepDurationMs
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minSweepDurationMs), maxSweepDurationMs)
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

    public static func clampMinTierLevel(_ value: Int) -> Int {
        min(max(value, minAllowedTierLevel), maxAllowedTierLevel)
    }

    public func normalized() -> CelestiteTileGlintSettings {
        CelestiteTileGlintSettings(
            isEnabled: isEnabled,
            style: style,
            intervalSeconds: intervalSeconds,
            sweepDurationMs: sweepDurationMs,
            opacity: opacity,
            minTierLevel: minTierLevel,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedGlint(
        tierLevel: Int,
        ambientScale: Double,
        isReduceMotionEnabled: Bool
    ) -> CelestiteTileGlintPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, tierLevel >= clamped.minTierLevel else {
            return CelestiteTileGlintPlan(
                isVisible: false,
                style: .off,
                intervalSeconds: 0.0,
                sweepDurationMs: 0.0,
                opacity: 0.0
            )
        }

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return CelestiteTileGlintPlan(
                isVisible: false,
                style: .off,
                intervalSeconds: 0.0,
                sweepDurationMs: 0.0,
                opacity: 0.0
            )
        }

        let safeScale: Double
        if ambientScale.isFinite {
            let bounded = min(max(ambientScale, 0.5), 1.8)
            safeScale = bounded == 0.0 ? 0.5 : bounded
        } else if ambientScale == .infinity {
            safeScale = 1.8
        } else {
            safeScale = 1.0
        }

        return CelestiteTileGlintPlan(
            isVisible: true,
            style: clamped.style,
            intervalSeconds: clamped.intervalSeconds,
            sweepDurationMs: clamped.sweepDurationMs,
            opacity: Self.clampOpacity(clamped.opacity * safeScale)
        )
    }
}

public struct CelestiteTileGlintPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: CelestiteTileGlintStyle
    public let intervalSeconds: Double
    public let sweepDurationMs: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: CelestiteTileGlintStyle,
        intervalSeconds: Double,
        sweepDurationMs: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.intervalSeconds = intervalSeconds == 0.0 ? 0.0 : intervalSeconds
        self.sweepDurationMs = sweepDurationMs == 0.0 ? 0.0 : sweepDurationMs
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class CelestiteTileGlintPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.celestiteTileGlintPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = CelestiteTileGlintPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> CelestiteTileGlintSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(CelestiteTileGlintSettings.self, from: data) else {
            return CelestiteTileGlintSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: CelestiteTileGlintSettings) -> Result<Void, CelestiteTileGlintError> {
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
