import Foundation

public enum TitaniteTileGlintStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case fleck
    case diagonal
    case prism
}

public enum TitaniteTileGlintError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct TitaniteTileGlintSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.48
    public static let minDurationSeconds: Double = 0.12
    public static let maxDurationSeconds: Double = 1.6

    public static let defaultAngleDegrees: Double = 30.0
    public static let minAngleDegrees: Double = 0.0
    public static let maxAngleDegrees: Double = 90.0

    public static let defaultOpacity: Double = 0.76
    public static let minOpacity: Double = 0.12
    public static let maxOpacity: Double = 1.0

    public static let defaultMinTileTier: Int = 2
    public static let minAllowedTileTier: Int = 1
    public static let maxAllowedTileTier: Int = 12

    public var isEnabled: Bool
    public var style: TitaniteTileGlintStyle
    public var durationSeconds: Double
    public var angleDegrees: Double
    public var opacity: Double
    public var minTileTier: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: TitaniteTileGlintStyle = .fleck,
        durationSeconds: Double = Self.defaultDurationSeconds,
        angleDegrees: Double = Self.defaultAngleDegrees,
        opacity: Double = Self.defaultOpacity,
        minTileTier: Int = Self.defaultMinTileTier,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.angleDegrees = Self.clampAngleDegrees(angleDegrees)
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

    public static func clampAngleDegrees(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxAngleDegrees }
            if value == -.infinity { return minAngleDegrees }
            return defaultAngleDegrees
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minAngleDegrees), maxAngleDegrees)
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

    public func normalized() -> TitaniteTileGlintSettings {
        TitaniteTileGlintSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            angleDegrees: angleDegrees,
            opacity: opacity,
            minTileTier: minTileTier,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedGlint(
        tileTier: Int,
        angleScale: Double,
        isReduceMotionEnabled: Bool
    ) -> TitaniteTileGlintPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, tileTier >= clamped.minTileTier else {
            return TitaniteTileGlintPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                angleDegrees: 0.0,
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

        let resolvedAngle = Self.clampAngleDegrees(clamped.angleDegrees * safeScale)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return TitaniteTileGlintPlan(
                isVisible: true,
                style: .fleck,
                durationSeconds: 0.0,
                angleDegrees: 0.0,
                opacity: clamped.opacity
            )
        }

        return TitaniteTileGlintPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            angleDegrees: resolvedAngle,
            opacity: clamped.opacity
        )
    }
}

public struct TitaniteTileGlintPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: TitaniteTileGlintStyle
    public let durationSeconds: Double
    public let angleDegrees: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: TitaniteTileGlintStyle,
        durationSeconds: Double,
        angleDegrees: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.angleDegrees = angleDegrees == 0.0 ? 0.0 : angleDegrees
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class TitaniteTileGlintPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.titaniteTileGlintPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = TitaniteTileGlintPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> TitaniteTileGlintSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(TitaniteTileGlintSettings.self, from: data) else {
            return TitaniteTileGlintSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: TitaniteTileGlintSettings) -> Result<Void, TitaniteTileGlintError> {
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
