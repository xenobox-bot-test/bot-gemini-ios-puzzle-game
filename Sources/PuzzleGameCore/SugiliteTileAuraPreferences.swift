import Foundation

public enum SugiliteTileAuraStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case halo
    case mist
    case prism
}

public enum SugiliteTileAuraError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct SugiliteTileAuraSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.7
    public static let minDurationSeconds: Double = 0.2
    public static let maxDurationSeconds: Double = 2.5

    public static let defaultBlurPoints: Double = 16.0
    public static let minBlurPoints: Double = 4.0
    public static let maxBlurPoints: Double = 48.0

    public static let defaultOpacity: Double = 0.58
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinTileTier: Int = 4
    public static let minAllowedTileTier: Int = 1
    public static let maxAllowedTileTier: Int = 16

    public var isEnabled: Bool
    public var style: SugiliteTileAuraStyle
    public var durationSeconds: Double
    public var blurPoints: Double
    public var opacity: Double
    public var minTileTier: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: SugiliteTileAuraStyle = .halo,
        durationSeconds: Double = Self.defaultDurationSeconds,
        blurPoints: Double = Self.defaultBlurPoints,
        opacity: Double = Self.defaultOpacity,
        minTileTier: Int = Self.defaultMinTileTier,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.blurPoints = Self.clampBlurPoints(blurPoints)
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

    public static func clampBlurPoints(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxBlurPoints }
            if value == -.infinity { return minBlurPoints }
            return defaultBlurPoints
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minBlurPoints), maxBlurPoints)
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

    public func normalized() -> SugiliteTileAuraSettings {
        SugiliteTileAuraSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            blurPoints: blurPoints,
            opacity: opacity,
            minTileTier: minTileTier,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedAura(
        tileTier: Int,
        blurScale: Double,
        isReduceMotionEnabled: Bool
    ) -> SugiliteTileAuraPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, tileTier >= clamped.minTileTier else {
            return SugiliteTileAuraPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                blurPoints: 0.0,
                opacity: 0.0
            )
        }

        let safeScale: Double
        if blurScale.isFinite {
            let bounded = min(max(blurScale, 0.5), 2.0)
            safeScale = bounded == 0.0 ? 0.5 : bounded
        } else if blurScale == .infinity {
            safeScale = 2.0
        } else {
            safeScale = 1.0
        }

        let resolvedBlur = Self.clampBlurPoints(clamped.blurPoints * safeScale)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return SugiliteTileAuraPlan(
                isVisible: true,
                style: .halo,
                durationSeconds: 0.0,
                blurPoints: clamped.blurPoints,
                opacity: clamped.opacity
            )
        }

        return SugiliteTileAuraPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            blurPoints: resolvedBlur,
            opacity: clamped.opacity
        )
    }
}

public struct SugiliteTileAuraPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: SugiliteTileAuraStyle
    public let durationSeconds: Double
    public let blurPoints: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: SugiliteTileAuraStyle,
        durationSeconds: Double,
        blurPoints: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.blurPoints = blurPoints == 0.0 ? 0.0 : blurPoints
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class SugiliteTileAuraPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.sugiliteTileAuraPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = SugiliteTileAuraPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> SugiliteTileAuraSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(SugiliteTileAuraSettings.self, from: data) else {
            return SugiliteTileAuraSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: SugiliteTileAuraSettings) -> Result<Void, SugiliteTileAuraError> {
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
