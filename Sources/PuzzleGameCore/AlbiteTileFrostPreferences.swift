import Foundation

public enum AlbiteTileFrostStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case light
    case frost
    case haze
}

public enum AlbiteTileFrostError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct AlbiteTileFrostSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.56
    public static let minDurationSeconds: Double = 0.1
    public static let maxDurationSeconds: Double = 2.6

    public static let defaultFrostBlur: Double = 4.5
    public static let minFrostBlur: Double = 0.5
    public static let maxFrostBlur: Double = 16.0

    public static let defaultOpacity: Double = 0.72
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinFrozenCount: Int = 2
    public static let minAllowedFrozenCount: Int = 1
    public static let maxAllowedFrozenCount: Int = 20

    public var isEnabled: Bool
    public var style: AlbiteTileFrostStyle
    public var durationSeconds: Double
    public var frostBlur: Double
    public var opacity: Double
    public var minFrozenCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: AlbiteTileFrostStyle = .light,
        durationSeconds: Double = Self.defaultDurationSeconds,
        frostBlur: Double = Self.defaultFrostBlur,
        opacity: Double = Self.defaultOpacity,
        minFrozenCount: Int = Self.defaultMinFrozenCount,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.frostBlur = Self.clampFrostBlur(frostBlur)
        self.opacity = Self.clampOpacity(opacity)
        self.minFrozenCount = Self.clampMinFrozenCount(minFrozenCount)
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

    public static func clampFrostBlur(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxFrostBlur }
            if value == -.infinity { return minFrostBlur }
            return defaultFrostBlur
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minFrostBlur), maxFrostBlur)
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

    public static func clampMinFrozenCount(_ value: Int) -> Int {
        min(max(value, minAllowedFrozenCount), maxAllowedFrozenCount)
    }

    public func normalized() -> AlbiteTileFrostSettings {
        AlbiteTileFrostSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            frostBlur: frostBlur,
            opacity: opacity,
            minFrozenCount: minFrozenCount,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedFrost(
        frozenCount: Int,
        blurScale: Double,
        isReduceMotionEnabled: Bool
    ) -> AlbiteTileFrostPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, frozenCount >= clamped.minFrozenCount else {
            return AlbiteTileFrostPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                frostBlur: 0.0,
                opacity: 0.0
            )
        }

        let safeScale: Double
        if blurScale.isFinite {
            let normalizedScale = blurScale == 0.0 ? 0.0 : blurScale
            safeScale = min(max(normalizedScale, 0.5), 2.0)
        } else if blurScale == .infinity {
            safeScale = 2.0
        } else if blurScale == -.infinity {
            safeScale = 0.5
        } else {
            safeScale = 1.0
        }

        let resolvedBlur = Self.clampFrostBlur(clamped.frostBlur * safeScale)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return AlbiteTileFrostPlan(
                isVisible: true,
                style: .light,
                durationSeconds: 0.0,
                frostBlur: clamped.frostBlur,
                opacity: clamped.opacity
            )
        }

        return AlbiteTileFrostPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            frostBlur: resolvedBlur,
            opacity: clamped.opacity
        )
    }
}

public struct AlbiteTileFrostPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: AlbiteTileFrostStyle
    public let durationSeconds: Double
    public let frostBlur: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: AlbiteTileFrostStyle,
        durationSeconds: Double,
        frostBlur: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.frostBlur = frostBlur == 0.0 ? 0.0 : frostBlur
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class AlbiteTileFrostPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.albiteTileFrostPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = AlbiteTileFrostPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> AlbiteTileFrostSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(AlbiteTileFrostSettings.self, from: data) else {
            return AlbiteTileFrostSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: AlbiteTileFrostSettings) -> Result<Void, AlbiteTileFrostError> {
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
