import Foundation

public enum ClinohumiteHintWaveStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case gentle
    case ripple
    case beacon
}

public enum ClinohumiteHintWaveError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct ClinohumiteHintWaveSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.56
    public static let minDurationSeconds: Double = 0.12
    public static let maxDurationSeconds: Double = 2.2

    public static let defaultWaveRadiusPoints: Double = 18.0
    public static let minWaveRadiusPoints: Double = 0.0
    public static let maxWaveRadiusPoints: Double = 64.0

    public static let defaultOpacity: Double = 0.74
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinIdleSeconds: Int = 5
    public static let minAllowedIdleSeconds: Int = 1
    public static let maxAllowedIdleSeconds: Int = 30

    public var isEnabled: Bool
    public var style: ClinohumiteHintWaveStyle
    public var durationSeconds: Double
    public var waveRadiusPoints: Double
    public var opacity: Double
    public var minIdleSeconds: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: ClinohumiteHintWaveStyle = .gentle,
        durationSeconds: Double = Self.defaultDurationSeconds,
        waveRadiusPoints: Double = Self.defaultWaveRadiusPoints,
        opacity: Double = Self.defaultOpacity,
        minIdleSeconds: Int = Self.defaultMinIdleSeconds,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.waveRadiusPoints = Self.clampWaveRadiusPoints(waveRadiusPoints)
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

    public static func clampWaveRadiusPoints(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxWaveRadiusPoints }
            if value == -.infinity { return minWaveRadiusPoints }
            return defaultWaveRadiusPoints
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minWaveRadiusPoints), maxWaveRadiusPoints)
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

    public func normalized() -> ClinohumiteHintWaveSettings {
        ClinohumiteHintWaveSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            waveRadiusPoints: waveRadiusPoints,
            opacity: opacity,
            minIdleSeconds: minIdleSeconds,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedWave(
        idleSeconds: Int,
        radiusScale: Double,
        isReduceMotionEnabled: Bool
    ) -> ClinohumiteHintWavePlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, idleSeconds >= clamped.minIdleSeconds else {
            return ClinohumiteHintWavePlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                waveRadiusPoints: 0.0,
                opacity: 0.0
            )
        }

        let safeScale: Double
        if radiusScale.isFinite {
            let bounded = min(max(radiusScale, 0.5), 2.0)
            safeScale = bounded == 0.0 ? 0.5 : bounded
        } else if radiusScale == .infinity {
            safeScale = 2.0
        } else {
            safeScale = 1.0
        }

        let resolvedRadius = Self.clampWaveRadiusPoints(clamped.waveRadiusPoints * safeScale)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return ClinohumiteHintWavePlan(
                isVisible: true,
                style: .gentle,
                durationSeconds: 0.0,
                waveRadiusPoints: 0.0,
                opacity: clamped.opacity
            )
        }

        return ClinohumiteHintWavePlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            waveRadiusPoints: resolvedRadius,
            opacity: clamped.opacity
        )
    }
}

public struct ClinohumiteHintWavePlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: ClinohumiteHintWaveStyle
    public let durationSeconds: Double
    public let waveRadiusPoints: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: ClinohumiteHintWaveStyle,
        durationSeconds: Double,
        waveRadiusPoints: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.waveRadiusPoints = waveRadiusPoints == 0.0 ? 0.0 : waveRadiusPoints
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class ClinohumiteHintWavePreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.clinohumiteHintWavePreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = ClinohumiteHintWavePreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> ClinohumiteHintWaveSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(ClinohumiteHintWaveSettings.self, from: data) else {
            return ClinohumiteHintWaveSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: ClinohumiteHintWaveSettings) -> Result<Void, ClinohumiteHintWaveError> {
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
