import Foundation

public enum TremoliteTileDriftStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case gentle
    case sway
    case float
}

public enum TremoliteTileDriftError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct TremoliteTileDriftSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 1.2
    public static let minDurationSeconds: Double = 0.2
    public static let maxDurationSeconds: Double = 4.5

    public static let defaultDriftPoints: Double = 4.0
    public static let minDriftPoints: Double = 0.5
    public static let maxDriftPoints: Double = 18.0

    public static let defaultOpacity: Double = 0.82
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinIdleSeconds: Int = 4
    public static let minAllowedIdleSeconds: Int = 1
    public static let maxAllowedIdleSeconds: Int = 60

    public var isEnabled: Bool
    public var style: TremoliteTileDriftStyle
    public var durationSeconds: Double
    public var driftPoints: Double
    public var opacity: Double
    public var minIdleSeconds: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: TremoliteTileDriftStyle = .gentle,
        durationSeconds: Double = Self.defaultDurationSeconds,
        driftPoints: Double = Self.defaultDriftPoints,
        opacity: Double = Self.defaultOpacity,
        minIdleSeconds: Int = Self.defaultMinIdleSeconds,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.driftPoints = Self.clampDriftPoints(driftPoints)
        self.opacity = Self.clampOpacity(opacity)
        self.minIdleSeconds = Self.clampMinIdleSeconds(minIdleSeconds)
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

    public static func clampDriftPoints(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxDriftPoints }
            if value == -.infinity { return minDriftPoints }
            return defaultDriftPoints
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minDriftPoints), maxDriftPoints)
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

    public static func clampMinIdleSeconds(_ value: Int) -> Int {
        min(max(value, minAllowedIdleSeconds), maxAllowedIdleSeconds)
    }

    public func normalized() -> TremoliteTileDriftSettings {
        TremoliteTileDriftSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            driftPoints: driftPoints,
            opacity: opacity,
            minIdleSeconds: minIdleSeconds,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedDrift(
        idleSeconds: Int,
        driftScale: Double,
        isReduceMotionEnabled: Bool
    ) -> TremoliteTileDriftPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, idleSeconds >= clamped.minIdleSeconds else {
            return TremoliteTileDriftPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                driftPoints: 0.0,
                opacity: 0.0
            )
        }

        let safeScale: Double
        if driftScale.isFinite {
            let normalizedScale = driftScale == 0.0 ? 0.0 : driftScale
            safeScale = min(max(normalizedScale, 0.5), 2.0)
        } else if driftScale == .infinity {
            safeScale = 2.0
        } else if driftScale == -.infinity {
            safeScale = 0.5
        } else {
            safeScale = 1.0
        }

        let resolvedPoints = Self.clampDriftPoints(clamped.driftPoints * safeScale)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return TremoliteTileDriftPlan(
                isVisible: true,
                style: .gentle,
                durationSeconds: 0.0,
                driftPoints: 0.0,
                opacity: clamped.opacity
            )
        }

        return TremoliteTileDriftPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            driftPoints: resolvedPoints,
            opacity: clamped.opacity
        )
    }
}

public struct TremoliteTileDriftPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: TremoliteTileDriftStyle
    public let durationSeconds: Double
    public let driftPoints: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: TremoliteTileDriftStyle,
        durationSeconds: Double,
        driftPoints: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.driftPoints = driftPoints == 0.0 ? 0.0 : driftPoints
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class TremoliteTileDriftPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.tremoliteTileDriftPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = TremoliteTileDriftPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> TremoliteTileDriftSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(TremoliteTileDriftSettings.self, from: data) else {
            return TremoliteTileDriftSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: TremoliteTileDriftSettings) -> Result<Void, TremoliteTileDriftError> {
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
