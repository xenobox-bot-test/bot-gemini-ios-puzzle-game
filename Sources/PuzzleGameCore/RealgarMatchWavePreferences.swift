import Foundation

public enum RealgarMatchWaveStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case ripple
    case crest
    case surge
}

public enum RealgarMatchWaveError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct RealgarMatchWaveSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.56
    public static let minDurationSeconds: Double = 0.12
    public static let maxDurationSeconds: Double = 2.2

    public static let defaultWaveHeightPoints: Double = 10.0
    public static let minWaveHeightPoints: Double = 0.0
    public static let maxWaveHeightPoints: Double = 32.0

    public static let defaultOpacity: Double = 0.76
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinMatchSize: Int = 3
    public static let minAllowedMatchSize: Int = 2
    public static let maxAllowedMatchSize: Int = 12

    public var isEnabled: Bool
    public var style: RealgarMatchWaveStyle
    public var durationSeconds: Double
    public var waveHeightPoints: Double
    public var opacity: Double
    public var minMatchSize: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: RealgarMatchWaveStyle = .ripple,
        durationSeconds: Double = Self.defaultDurationSeconds,
        waveHeightPoints: Double = Self.defaultWaveHeightPoints,
        opacity: Double = Self.defaultOpacity,
        minMatchSize: Int = Self.defaultMinMatchSize,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.waveHeightPoints = Self.clampWaveHeightPoints(waveHeightPoints)
        self.opacity = Self.clampOpacity(opacity)
        self.minMatchSize = Self.clampMinMatchSize(minMatchSize)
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

    public static func clampWaveHeightPoints(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxWaveHeightPoints }
            if value == -.infinity { return minWaveHeightPoints }
            return defaultWaveHeightPoints
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minWaveHeightPoints), maxWaveHeightPoints)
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

    public static func clampMinMatchSize(_ value: Int) -> Int {
        min(max(value, minAllowedMatchSize), maxAllowedMatchSize)
    }

    public func normalized() -> RealgarMatchWaveSettings {
        RealgarMatchWaveSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            waveHeightPoints: waveHeightPoints,
            opacity: opacity,
            minMatchSize: minMatchSize,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedWave(
        matchSize: Int,
        heightScale: Double,
        isReduceMotionEnabled: Bool
    ) -> RealgarMatchWavePlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, matchSize >= clamped.minMatchSize else {
            return RealgarMatchWavePlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                waveHeightPoints: 0.0,
                opacity: 0.0
            )
        }

        let safeScale: Double
        if heightScale.isFinite {
            let bounded = min(max(heightScale, 0.5), 2.0)
            safeScale = bounded == 0.0 ? 0.5 : bounded
        } else if heightScale == .infinity {
            safeScale = 2.0
        } else {
            safeScale = 1.0
        }

        let resolvedHeight = Self.clampWaveHeightPoints(clamped.waveHeightPoints * safeScale)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return RealgarMatchWavePlan(
                isVisible: true,
                style: .ripple,
                durationSeconds: 0.0,
                waveHeightPoints: 0.0,
                opacity: clamped.opacity
            )
        }

        return RealgarMatchWavePlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            waveHeightPoints: resolvedHeight,
            opacity: clamped.opacity
        )
    }
}

public struct RealgarMatchWavePlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: RealgarMatchWaveStyle
    public let durationSeconds: Double
    public let waveHeightPoints: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: RealgarMatchWaveStyle,
        durationSeconds: Double,
        waveHeightPoints: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.waveHeightPoints = waveHeightPoints == 0.0 ? 0.0 : waveHeightPoints
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class RealgarMatchWavePreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.realgarMatchWavePreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = RealgarMatchWavePreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> RealgarMatchWaveSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(RealgarMatchWaveSettings.self, from: data) else {
            return RealgarMatchWaveSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: RealgarMatchWaveSettings) -> Result<Void, RealgarMatchWaveError> {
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
