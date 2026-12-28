import Foundation

public enum ZoisiteTileSheenStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case satin
    case glaze
    case gleam
}

public enum ZoisiteTileSheenError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct ZoisiteTileSheenSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.5
    public static let minDurationSeconds: Double = 0.12
    public static let maxDurationSeconds: Double = 1.8

    public static let defaultSweepAngleDegrees: Double = 35.0
    public static let minSweepAngleDegrees: Double = 0.0
    public static let maxSweepAngleDegrees: Double = 90.0

    public static let defaultOpacity: Double = 0.68
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinTileTier: Int = 2
    public static let minAllowedTileTier: Int = 1
    public static let maxAllowedTileTier: Int = 12

    public var isEnabled: Bool
    public var style: ZoisiteTileSheenStyle
    public var durationSeconds: Double
    public var sweepAngleDegrees: Double
    public var opacity: Double
    public var minTileTier: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: ZoisiteTileSheenStyle = .satin,
        durationSeconds: Double = Self.defaultDurationSeconds,
        sweepAngleDegrees: Double = Self.defaultSweepAngleDegrees,
        opacity: Double = Self.defaultOpacity,
        minTileTier: Int = Self.defaultMinTileTier,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.sweepAngleDegrees = Self.clampSweepAngleDegrees(sweepAngleDegrees)
        self.opacity = Self.clampOpacity(opacity)
        self.minTileTier = Self.clampMinTileTier(minTileTier)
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

    public static func clampSweepAngleDegrees(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxSweepAngleDegrees }
            if value == -.infinity { return minSweepAngleDegrees }
            return defaultSweepAngleDegrees
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minSweepAngleDegrees), maxSweepAngleDegrees)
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

    public static func clampMinTileTier(_ value: Int) -> Int {
        min(max(value, minAllowedTileTier), maxAllowedTileTier)
    }

    public func normalized() -> ZoisiteTileSheenSettings {
        ZoisiteTileSheenSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            sweepAngleDegrees: sweepAngleDegrees,
            opacity: opacity,
            minTileTier: minTileTier,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedSheen(
        tileTier: Int,
        angleScale: Double,
        isReduceMotionEnabled: Bool
    ) -> ZoisiteTileSheenPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, tileTier >= clamped.minTileTier else {
            return ZoisiteTileSheenPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                sweepAngleDegrees: 0.0,
                opacity: 0.0
            )
        }

        let safeScale: Double
        if angleScale.isFinite {
            let bounded = min(max(angleScale, 0.5), 2.0)
            safeScale = bounded == 0.0 ? 0.5 : bounded
        } else if angleScale == .infinity {
            safeScale = 2.0
        } else {
            safeScale = 1.0
        }

        let resolvedAngle = Self.clampSweepAngleDegrees(clamped.sweepAngleDegrees * safeScale)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return ZoisiteTileSheenPlan(
                isVisible: true,
                style: .satin,
                durationSeconds: 0.0,
                sweepAngleDegrees: 0.0,
                opacity: clamped.opacity
            )
        }

        return ZoisiteTileSheenPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            sweepAngleDegrees: resolvedAngle,
            opacity: clamped.opacity
        )
    }
}

public struct ZoisiteTileSheenPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: ZoisiteTileSheenStyle
    public let durationSeconds: Double
    public let sweepAngleDegrees: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: ZoisiteTileSheenStyle,
        durationSeconds: Double,
        sweepAngleDegrees: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.sweepAngleDegrees = sweepAngleDegrees == 0.0 ? 0.0 : sweepAngleDegrees
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class ZoisiteTileSheenPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.zoisiteTileSheenPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = ZoisiteTileSheenPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> ZoisiteTileSheenSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(ZoisiteTileSheenSettings.self, from: data) else {
            return ZoisiteTileSheenSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: ZoisiteTileSheenSettings) -> Result<Void, ZoisiteTileSheenError> {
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
