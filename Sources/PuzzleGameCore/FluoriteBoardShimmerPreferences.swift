import Foundation

public enum FluoriteBoardShimmerStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case diagonal
    case radial
    case horizon
}

public enum FluoriteBoardShimmerError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct FluoriteBoardShimmerSettings: Codable, Sendable, Equatable {
    public static let defaultSweepDurationSeconds: Double = 0.9
    public static let minSweepDurationSeconds: Double = 0.3
    public static let maxSweepDurationSeconds: Double = 2.5

    public static let defaultBandWidthPoints: Double = 42.0
    public static let minBandWidthPoints: Double = 12.0
    public static let maxBandWidthPoints: Double = 120.0

    public static let defaultIntensity: Double = 0.45
    public static let minIntensity: Double = 0.1
    public static let maxIntensity: Double = 1.0

    public static let defaultMinCascadeCount: Int = 2
    public static let minAllowedCascadeCount: Int = 1
    public static let maxAllowedCascadeCount: Int = 12

    public var isEnabled: Bool
    public var style: FluoriteBoardShimmerStyle
    public var sweepDurationSeconds: Double
    public var bandWidthPoints: Double
    public var intensity: Double
    public var minCascadeCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: FluoriteBoardShimmerStyle = .diagonal,
        sweepDurationSeconds: Double = Self.defaultSweepDurationSeconds,
        bandWidthPoints: Double = Self.defaultBandWidthPoints,
        intensity: Double = Self.defaultIntensity,
        minCascadeCount: Int = Self.defaultMinCascadeCount,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.sweepDurationSeconds = Self.clampSweepDurationSeconds(sweepDurationSeconds)
        self.bandWidthPoints = Self.clampBandWidthPoints(bandWidthPoints)
        self.intensity = Self.clampIntensity(intensity)
        self.minCascadeCount = Self.clampMinCascadeCount(minCascadeCount)
        self.respectsReduceMotion = respectsReduceMotion
    }

    public static func clampSweepDurationSeconds(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxSweepDurationSeconds }
            if value == -.infinity { return minSweepDurationSeconds }
            return defaultSweepDurationSeconds
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minSweepDurationSeconds), maxSweepDurationSeconds)
    }

    public static func clampBandWidthPoints(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxBandWidthPoints }
            if value == -.infinity { return minBandWidthPoints }
            return defaultBandWidthPoints
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minBandWidthPoints), maxBandWidthPoints)
    }

    public static func clampIntensity(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxIntensity }
            if value == -.infinity { return minIntensity }
            return defaultIntensity
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minIntensity), maxIntensity)
    }

    public static func clampMinCascadeCount(_ value: Int) -> Int {
        min(max(value, minAllowedCascadeCount), maxAllowedCascadeCount)
    }

    public func normalized() -> FluoriteBoardShimmerSettings {
        FluoriteBoardShimmerSettings(
            isEnabled: isEnabled,
            style: style,
            sweepDurationSeconds: sweepDurationSeconds,
            bandWidthPoints: bandWidthPoints,
            intensity: intensity,
            minCascadeCount: minCascadeCount,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedShimmer(
        cascadeCount: Int,
        speedMultiplier: Double,
        isReduceMotionEnabled: Bool
    ) -> FluoriteBoardShimmerPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, cascadeCount >= clamped.minCascadeCount else {
            return FluoriteBoardShimmerPlan(
                isVisible: false,
                style: .off,
                sweepDurationSeconds: 0.0,
                bandWidthPoints: 0.0,
                intensity: 0.0
            )
        }

        let safeMultiplier: Double
        if speedMultiplier.isFinite {
            let bounded = min(max(speedMultiplier, 0.5), 2.0)
            safeMultiplier = bounded == 0.0 ? 0.5 : bounded
        } else if speedMultiplier == .infinity {
            safeMultiplier = 2.0
        } else {
            safeMultiplier = 1.0
        }

        let resolvedDuration = Self.clampSweepDurationSeconds(clamped.sweepDurationSeconds * safeMultiplier)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return FluoriteBoardShimmerPlan(
                isVisible: true,
                style: .horizon,
                sweepDurationSeconds: 0.0,
                bandWidthPoints: clamped.bandWidthPoints,
                intensity: Self.clampIntensity(clamped.intensity * 0.5)
            )
        }

        return FluoriteBoardShimmerPlan(
            isVisible: true,
            style: clamped.style,
            sweepDurationSeconds: resolvedDuration,
            bandWidthPoints: clamped.bandWidthPoints,
            intensity: clamped.intensity
        )
    }
}

public struct FluoriteBoardShimmerPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: FluoriteBoardShimmerStyle
    public let sweepDurationSeconds: Double
    public let bandWidthPoints: Double
    public let intensity: Double

    public init(
        isVisible: Bool,
        style: FluoriteBoardShimmerStyle,
        sweepDurationSeconds: Double,
        bandWidthPoints: Double,
        intensity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.sweepDurationSeconds = sweepDurationSeconds == 0.0 ? 0.0 : sweepDurationSeconds
        self.bandWidthPoints = bandWidthPoints == 0.0 ? 0.0 : bandWidthPoints
        self.intensity = intensity == 0.0 ? 0.0 : intensity
    }
}

public final class FluoriteBoardShimmerPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.fluoriteBoardShimmerPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = FluoriteBoardShimmerPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> FluoriteBoardShimmerSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(FluoriteBoardShimmerSettings.self, from: data) else {
            return FluoriteBoardShimmerSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: FluoriteBoardShimmerSettings) -> Result<Void, FluoriteBoardShimmerError> {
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
