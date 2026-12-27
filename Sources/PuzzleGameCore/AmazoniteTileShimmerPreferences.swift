import Foundation

public enum AmazoniteTileShimmerStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case diagonal
    case sheen
    case sparkle
}

public enum AmazoniteTileShimmerError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct AmazoniteTileShimmerSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.6
    public static let minDurationSeconds: Double = 0.15
    public static let maxDurationSeconds: Double = 2.0

    public static let defaultBandPoints: Double = 26.0
    public static let minBandPoints: Double = 8.0
    public static let maxBandPoints: Double = 72.0

    public static let defaultOpacity: Double = 0.52
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinTileValue: Int = 4
    public static let minAllowedTileValue: Int = 1
    public static let maxAllowedTileValue: Int = 16

    public var isEnabled: Bool
    public var style: AmazoniteTileShimmerStyle
    public var durationSeconds: Double
    public var bandPoints: Double
    public var opacity: Double
    public var minTileValue: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: AmazoniteTileShimmerStyle = .diagonal,
        durationSeconds: Double = Self.defaultDurationSeconds,
        bandPoints: Double = Self.defaultBandPoints,
        opacity: Double = Self.defaultOpacity,
        minTileValue: Int = Self.defaultMinTileValue,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.bandPoints = Self.clampBandPoints(bandPoints)
        self.opacity = Self.clampOpacity(opacity)
        self.minTileValue = Self.clampMinTileValue(minTileValue)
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

    public static func clampBandPoints(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxBandPoints }
            if value == -.infinity { return minBandPoints }
            return defaultBandPoints
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minBandPoints), maxBandPoints)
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

    public static func clampMinTileValue(_ value: Int) -> Int {
        min(max(value, minAllowedTileValue), maxAllowedTileValue)
    }

    public func normalized() -> AmazoniteTileShimmerSettings {
        AmazoniteTileShimmerSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            bandPoints: bandPoints,
            opacity: opacity,
            minTileValue: minTileValue,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedShimmer(
        tileValue: Int,
        durationScale: Double,
        isReduceMotionEnabled: Bool
    ) -> AmazoniteTileShimmerPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, tileValue >= clamped.minTileValue else {
            return AmazoniteTileShimmerPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                bandPoints: 0.0,
                opacity: 0.0
            )
        }

        let safeScale: Double
        if durationScale.isFinite {
            let bounded = min(max(durationScale, 0.5), 2.0)
            safeScale = bounded == 0.0 ? 0.5 : bounded
        } else if durationScale == .infinity {
            safeScale = 2.0
        } else {
            safeScale = 1.0
        }

        let resolvedDuration = Self.clampDurationSeconds(clamped.durationSeconds * safeScale)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return AmazoniteTileShimmerPlan(
                isVisible: true,
                style: .sheen,
                durationSeconds: 0.0,
                bandPoints: clamped.bandPoints,
                opacity: clamped.opacity
            )
        }

        return AmazoniteTileShimmerPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: resolvedDuration,
            bandPoints: clamped.bandPoints,
            opacity: clamped.opacity
        )
    }
}

public struct AmazoniteTileShimmerPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: AmazoniteTileShimmerStyle
    public let durationSeconds: Double
    public let bandPoints: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: AmazoniteTileShimmerStyle,
        durationSeconds: Double,
        bandPoints: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.bandPoints = bandPoints == 0.0 ? 0.0 : bandPoints
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class AmazoniteTileShimmerPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.amazoniteTileShimmerPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = AmazoniteTileShimmerPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> AmazoniteTileShimmerSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(AmazoniteTileShimmerSettings.self, from: data) else {
            return AmazoniteTileShimmerSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: AmazoniteTileShimmerSettings) -> Result<Void, AmazoniteTileShimmerError> {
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
