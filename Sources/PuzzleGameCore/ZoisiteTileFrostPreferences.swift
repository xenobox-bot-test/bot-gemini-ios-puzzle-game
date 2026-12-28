import Foundation

public enum ZoisiteTileFrostStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case mist
    case rime
    case crystal
}

public enum ZoisiteTileFrostError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct ZoisiteTileFrostSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.58
    public static let minDurationSeconds: Double = 0.1
    public static let maxDurationSeconds: Double = 2.4

    public static let defaultFrostRatio: Double = 0.5
    public static let minFrostRatio: Double = 0.0
    public static let maxFrostRatio: Double = 1.0

    public static let defaultOpacity: Double = 0.74
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinFreezeTurns: Int = 1
    public static let minAllowedFreezeTurns: Int = 1
    public static let maxAllowedFreezeTurns: Int = 8

    public var isEnabled: Bool
    public var style: ZoisiteTileFrostStyle
    public var durationSeconds: Double
    public var frostRatio: Double
    public var opacity: Double
    public var minFreezeTurns: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: ZoisiteTileFrostStyle = .mist,
        durationSeconds: Double = Self.defaultDurationSeconds,
        frostRatio: Double = Self.defaultFrostRatio,
        opacity: Double = Self.defaultOpacity,
        minFreezeTurns: Int = Self.defaultMinFreezeTurns,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.frostRatio = Self.clampFrostRatio(frostRatio)
        self.opacity = Self.clampOpacity(opacity)
        self.minFreezeTurns = Self.clampMinFreezeTurns(minFreezeTurns)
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

    public static func clampFrostRatio(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxFrostRatio }
            if value == -.infinity { return minFrostRatio }
            return defaultFrostRatio
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minFrostRatio), maxFrostRatio)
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

    public static func clampMinFreezeTurns(_ value: Int) -> Int {
        min(max(value, minAllowedFreezeTurns), maxAllowedFreezeTurns)
    }

    public func normalized() -> ZoisiteTileFrostSettings {
        ZoisiteTileFrostSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            frostRatio: frostRatio,
            opacity: opacity,
            minFreezeTurns: minFreezeTurns,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedFrost(
        freezeTurns: Int,
        frostScale: Double,
        isReduceMotionEnabled: Bool
    ) -> ZoisiteTileFrostPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, freezeTurns >= clamped.minFreezeTurns else {
            return ZoisiteTileFrostPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                frostRatio: 0.0,
                opacity: 0.0
            )
        }

        let safeScale: Double
        if frostScale.isFinite {
            let bounded = min(max(frostScale, 0.5), 2.0)
            safeScale = bounded == 0.0 ? 0.5 : bounded
        } else if frostScale == .infinity {
            safeScale = 2.0
        } else {
            safeScale = 1.0
        }

        let resolvedFrostRatio = Self.clampFrostRatio(clamped.frostRatio * safeScale)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return ZoisiteTileFrostPlan(
                isVisible: true,
                style: .mist,
                durationSeconds: 0.0,
                frostRatio: 0.0,
                opacity: clamped.opacity
            )
        }

        return ZoisiteTileFrostPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            frostRatio: resolvedFrostRatio,
            opacity: clamped.opacity
        )
    }
}

public struct ZoisiteTileFrostPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: ZoisiteTileFrostStyle
    public let durationSeconds: Double
    public let frostRatio: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: ZoisiteTileFrostStyle,
        durationSeconds: Double,
        frostRatio: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.frostRatio = frostRatio == 0.0 ? 0.0 : frostRatio
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class ZoisiteTileFrostPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.zoisiteTileFrostPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = ZoisiteTileFrostPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> ZoisiteTileFrostSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(ZoisiteTileFrostSettings.self, from: data) else {
            return ZoisiteTileFrostSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: ZoisiteTileFrostSettings) -> Result<Void, ZoisiteTileFrostError> {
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
