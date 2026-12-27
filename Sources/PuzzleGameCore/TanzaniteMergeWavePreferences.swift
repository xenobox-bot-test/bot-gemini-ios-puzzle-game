import Foundation

public enum TanzaniteMergeWaveStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case single
    case concentric
    case softRipple
}

public enum TanzaniteMergeWaveError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct TanzaniteMergeWaveSettings: Codable, Sendable, Equatable {
    public static let defaultMaxRadiusPoints: Double = 64.0
    public static let minMaxRadiusPoints: Double = 16.0
    public static let maxAllowedRadiusPoints: Double = 160.0

    public static let defaultRingCount: Int = 2
    public static let minRingCount: Int = 1
    public static let maxRingCount: Int = 4

    public static let defaultDurationMs: Double = 320.0
    public static let minDurationMs: Double = 100.0
    public static let maxDurationMs: Double = 800.0

    public static let defaultOpacity: Double = 0.55
    public static let minOpacity: Double = 0.08
    public static let maxOpacity: Double = 0.95

    public var isEnabled: Bool
    public var style: TanzaniteMergeWaveStyle
    public var maxRadiusPoints: Double
    public var ringCount: Int
    public var durationMs: Double
    public var opacity: Double
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: TanzaniteMergeWaveStyle = .single,
        maxRadiusPoints: Double = Self.defaultMaxRadiusPoints,
        ringCount: Int = Self.defaultRingCount,
        durationMs: Double = Self.defaultDurationMs,
        opacity: Double = Self.defaultOpacity,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.maxRadiusPoints = Self.clampMaxRadiusPoints(maxRadiusPoints)
        self.ringCount = Self.clampRingCount(ringCount)
        self.durationMs = Self.clampDurationMs(durationMs)
        self.opacity = Self.clampOpacity(opacity)
        self.respectsReduceMotion = respectsReduceMotion
    }

    public static func clampMaxRadiusPoints(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxAllowedRadiusPoints }
            if value == -.infinity { return minMaxRadiusPoints }
            return defaultMaxRadiusPoints
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minMaxRadiusPoints), maxAllowedRadiusPoints)
    }

    public static func clampRingCount(_ value: Int) -> Int {
        min(max(value, minRingCount), maxRingCount)
    }

    public static func clampDurationMs(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxDurationMs }
            if value == -.infinity { return minDurationMs }
            return defaultDurationMs
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minDurationMs), maxDurationMs)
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

    public func normalized() -> TanzaniteMergeWaveSettings {
        TanzaniteMergeWaveSettings(
            isEnabled: isEnabled,
            style: style,
            maxRadiusPoints: maxRadiusPoints,
            ringCount: ringCount,
            durationMs: durationMs,
            opacity: opacity,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedWave(
        mergeTier: Double,
        isReduceMotionEnabled: Bool
    ) -> TanzaniteMergeWavePlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off else {
            return TanzaniteMergeWavePlan(
                isVisible: false,
                style: .off,
                maxRadiusPoints: 0.0,
                ringCount: 0,
                durationMs: 0.0,
                opacity: 0.0
            )
        }

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return TanzaniteMergeWavePlan(
                isVisible: true,
                style: .softRipple,
                maxRadiusPoints: Self.minMaxRadiusPoints,
                ringCount: 1,
                durationMs: min(clamped.durationMs, 160.0),
                opacity: min(clamped.opacity, 0.35)
            )
        }

        let safeTier: Double
        if mergeTier.isFinite {
            let bounded = min(max(mergeTier, 1.0), 5.0)
            safeTier = bounded == 0.0 ? 1.0 : bounded
        } else if mergeTier == .infinity {
            safeTier = 5.0
        } else {
            safeTier = 1.0
        }

        let radiusScale = 1.0 + (safeTier - 1.0) * 0.15
        return TanzaniteMergeWavePlan(
            isVisible: true,
            style: clamped.style,
            maxRadiusPoints: Self.clampMaxRadiusPoints(clamped.maxRadiusPoints * radiusScale),
            ringCount: clamped.style == .concentric ? clamped.ringCount : 1,
            durationMs: clamped.durationMs,
            opacity: clamped.opacity
        )
    }
}

public struct TanzaniteMergeWavePlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: TanzaniteMergeWaveStyle
    public let maxRadiusPoints: Double
    public let ringCount: Int
    public let durationMs: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: TanzaniteMergeWaveStyle,
        maxRadiusPoints: Double,
        ringCount: Int,
        durationMs: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.maxRadiusPoints = maxRadiusPoints == 0.0 ? 0.0 : maxRadiusPoints
        self.ringCount = ringCount
        self.durationMs = durationMs == 0.0 ? 0.0 : durationMs
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class TanzaniteMergeWavePreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.tanzaniteMergeWavePreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = TanzaniteMergeWavePreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> TanzaniteMergeWaveSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(TanzaniteMergeWaveSettings.self, from: data) else {
            return TanzaniteMergeWaveSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: TanzaniteMergeWaveSettings) -> Result<Void, TanzaniteMergeWaveError> {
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
