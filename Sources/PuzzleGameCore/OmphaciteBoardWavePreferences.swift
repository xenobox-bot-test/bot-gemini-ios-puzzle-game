import Foundation

public enum OmphaciteBoardWaveStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case calm
    case wave
    case surge
}

public enum OmphaciteBoardWaveError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct OmphaciteBoardWaveSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.65
    public static let minDurationSeconds: Double = 0.1
    public static let maxDurationSeconds: Double = 2.8

    public static let defaultWaveAmplitude: Double = 8.0
    public static let minWaveAmplitude: Double = 1.0
    public static let maxWaveAmplitude: Double = 28.0

    public static let defaultOpacity: Double = 0.7
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinClearedTiles: Int = 5
    public static let minAllowedClearedTiles: Int = 3
    public static let maxAllowedClearedTiles: Int = 40

    public var isEnabled: Bool
    public var style: OmphaciteBoardWaveStyle
    public var durationSeconds: Double
    public var waveAmplitude: Double
    public var opacity: Double
    public var minClearedTiles: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: OmphaciteBoardWaveStyle = .calm,
        durationSeconds: Double = Self.defaultDurationSeconds,
        waveAmplitude: Double = Self.defaultWaveAmplitude,
        opacity: Double = Self.defaultOpacity,
        minClearedTiles: Int = Self.defaultMinClearedTiles,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.waveAmplitude = Self.clampWaveAmplitude(waveAmplitude)
        self.opacity = Self.clampOpacity(opacity)
        self.minClearedTiles = Self.clampMinClearedTiles(minClearedTiles)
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

    public static func clampWaveAmplitude(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxWaveAmplitude }
            if value == -.infinity { return minWaveAmplitude }
            return defaultWaveAmplitude
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minWaveAmplitude), maxWaveAmplitude)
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

    public static func clampMinClearedTiles(_ value: Int) -> Int {
        min(max(value, minAllowedClearedTiles), maxAllowedClearedTiles)
    }

    public func normalized() -> OmphaciteBoardWaveSettings {
        OmphaciteBoardWaveSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            waveAmplitude: waveAmplitude,
            opacity: opacity,
            minClearedTiles: minClearedTiles,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedWave(
        clearedTiles: Int,
        amplitudeScale: Double,
        isReduceMotionEnabled: Bool
    ) -> OmphaciteBoardWavePlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, clearedTiles >= clamped.minClearedTiles else {
            return OmphaciteBoardWavePlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                waveAmplitude: 0.0,
                opacity: 0.0
            )
        }

        let safeScale: Double
        if amplitudeScale.isFinite {
            let normalizedScale = amplitudeScale == 0.0 ? 0.0 : amplitudeScale
            safeScale = min(max(normalizedScale, 0.5), 2.0)
        } else if amplitudeScale == .infinity {
            safeScale = 2.0
        } else if amplitudeScale == -.infinity {
            safeScale = 0.5
        } else {
            safeScale = 1.0
        }

        let resolvedAmplitude = Self.clampWaveAmplitude(clamped.waveAmplitude * safeScale)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return OmphaciteBoardWavePlan(
                isVisible: true,
                style: .calm,
                durationSeconds: 0.0,
                waveAmplitude: 0.0,
                opacity: clamped.opacity
            )
        }

        return OmphaciteBoardWavePlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            waveAmplitude: resolvedAmplitude,
            opacity: clamped.opacity
        )
    }
}

public struct OmphaciteBoardWavePlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: OmphaciteBoardWaveStyle
    public let durationSeconds: Double
    public let waveAmplitude: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: OmphaciteBoardWaveStyle,
        durationSeconds: Double,
        waveAmplitude: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.waveAmplitude = waveAmplitude == 0.0 ? 0.0 : waveAmplitude
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class OmphaciteBoardWavePreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.omphaciteBoardWavePreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = OmphaciteBoardWavePreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> OmphaciteBoardWaveSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(OmphaciteBoardWaveSettings.self, from: data) else {
            return OmphaciteBoardWaveSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: OmphaciteBoardWaveSettings) -> Result<Void, OmphaciteBoardWaveError> {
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
