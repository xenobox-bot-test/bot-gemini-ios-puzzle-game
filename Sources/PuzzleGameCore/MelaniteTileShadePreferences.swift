import Foundation

public enum MelaniteTileShadeStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case soft
    case slate
    case deep
}

public enum MelaniteTileShadeError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct MelaniteTileShadeSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.52
    public static let minDurationSeconds: Double = 0.1
    public static let maxDurationSeconds: Double = 2.6

    public static let defaultShadeDepth: Double = 6.0
    public static let minShadeDepth: Double = 1.0
    public static let maxShadeDepth: Double = 24.0

    public static let defaultOpacity: Double = 0.68
    public static let minOpacity: Double = 0.08
    public static let maxOpacity: Double = 1.0

    public static let defaultMinLevelNumber: Int = 2
    public static let minAllowedLevelNumber: Int = 1
    public static let maxAllowedLevelNumber: Int = 200

    public var isEnabled: Bool
    public var style: MelaniteTileShadeStyle
    public var durationSeconds: Double
    public var shadeDepth: Double
    public var opacity: Double
    public var minLevelNumber: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: MelaniteTileShadeStyle = .soft,
        durationSeconds: Double = Self.defaultDurationSeconds,
        shadeDepth: Double = Self.defaultShadeDepth,
        opacity: Double = Self.defaultOpacity,
        minLevelNumber: Int = Self.defaultMinLevelNumber,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.shadeDepth = Self.clampShadeDepth(shadeDepth)
        self.opacity = Self.clampOpacity(opacity)
        self.minLevelNumber = Self.clampMinLevelNumber(minLevelNumber)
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

    public static func clampShadeDepth(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxShadeDepth }
            if value == -.infinity { return minShadeDepth }
            return defaultShadeDepth
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minShadeDepth), maxShadeDepth)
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

    public static func clampMinLevelNumber(_ value: Int) -> Int {
        min(max(value, minAllowedLevelNumber), maxAllowedLevelNumber)
    }

    public func normalized() -> MelaniteTileShadeSettings {
        MelaniteTileShadeSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            shadeDepth: shadeDepth,
            opacity: opacity,
            minLevelNumber: minLevelNumber,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedShade(
        levelNumber: Int,
        scaleMultiplier: Double,
        isReduceMotionEnabled: Bool
    ) -> MelaniteTileShadePlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, levelNumber >= clamped.minLevelNumber else {
            return MelaniteTileShadePlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                shadeDepth: 0.0,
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

        let resolvedDepth = Self.clampShadeDepth(clamped.shadeDepth * safeMultiplier)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return MelaniteTileShadePlan(
                isVisible: true,
                style: .soft,
                durationSeconds: 0.0,
                shadeDepth: clamped.shadeDepth,
                opacity: clamped.opacity
            )
        }

        return MelaniteTileShadePlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            shadeDepth: resolvedDepth,
            opacity: clamped.opacity
        )
    }
}

public struct MelaniteTileShadePlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: MelaniteTileShadeStyle
    public let durationSeconds: Double
    public let shadeDepth: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: MelaniteTileShadeStyle,
        durationSeconds: Double,
        shadeDepth: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.shadeDepth = shadeDepth == 0.0 ? 0.0 : shadeDepth
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class MelaniteTileShadePreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.melaniteTileShadePreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = MelaniteTileShadePreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> MelaniteTileShadeSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(MelaniteTileShadeSettings.self, from: data) else {
            return MelaniteTileShadeSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: MelaniteTileShadeSettings) -> Result<Void, MelaniteTileShadeError> {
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
