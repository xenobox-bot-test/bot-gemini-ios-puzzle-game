import Foundation

public enum ChrysocollaBoardWaveStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case ripple
    case tide
    case crest
}

public enum ChrysocollaBoardWaveError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct ChrysocollaBoardWaveSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.64
    public static let minDurationSeconds: Double = 0.16
    public static let maxDurationSeconds: Double = 2.2

    public static let defaultAmplitudePoints: Double = 8.0
    public static let minAmplitudePoints: Double = 1.0
    public static let maxAmplitudePoints: Double = 28.0

    public static let defaultOpacity: Double = 0.72
    public static let minOpacity: Double = 0.12
    public static let maxOpacity: Double = 1.0

    public static let defaultMinBoardSize: Int = 3
    public static let minAllowedBoardSize: Int = 2
    public static let maxAllowedBoardSize: Int = 10

    public var isEnabled: Bool
    public var style: ChrysocollaBoardWaveStyle
    public var durationSeconds: Double
    public var amplitudePoints: Double
    public var opacity: Double
    public var minBoardSize: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: ChrysocollaBoardWaveStyle = .ripple,
        durationSeconds: Double = Self.defaultDurationSeconds,
        amplitudePoints: Double = Self.defaultAmplitudePoints,
        opacity: Double = Self.defaultOpacity,
        minBoardSize: Int = Self.defaultMinBoardSize,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.amplitudePoints = Self.clampAmplitudePoints(amplitudePoints)
        self.opacity = Self.clampOpacity(opacity)
        self.minBoardSize = Self.clampMinBoardSize(minBoardSize)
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

    public static func clampAmplitudePoints(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxAmplitudePoints }
            if value == -.infinity { return minAmplitudePoints }
            return defaultAmplitudePoints
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minAmplitudePoints), maxAmplitudePoints)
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

    public static func clampMinBoardSize(_ value: Int) -> Int {
        min(max(value, minAllowedBoardSize), maxAllowedBoardSize)
    }

    public func normalized() -> ChrysocollaBoardWaveSettings {
        ChrysocollaBoardWaveSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            amplitudePoints: amplitudePoints,
            opacity: opacity,
            minBoardSize: minBoardSize,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedWave(
        boardSize: Int,
        amplitudeScale: Double,
        isReduceMotionEnabled: Bool
    ) -> ChrysocollaBoardWavePlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, boardSize >= clamped.minBoardSize else {
            return ChrysocollaBoardWavePlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                amplitudePoints: 0.0,
                opacity: 0.0
            )
        }

        let safeScale: Double
        if amplitudeScale.isFinite {
            let bounded = min(max(amplitudeScale, 0.5), 2.0)
            safeScale = bounded == 0.0 ? 0.5 : bounded
        } else if amplitudeScale == .infinity {
            safeScale = 2.0
        } else {
            safeScale = 1.0
        }

        let resolvedAmplitude = Self.clampAmplitudePoints(clamped.amplitudePoints * safeScale)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return ChrysocollaBoardWavePlan(
                isVisible: true,
                style: .ripple,
                durationSeconds: 0.0,
                amplitudePoints: 0.0,
                opacity: clamped.opacity
            )
        }

        return ChrysocollaBoardWavePlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            amplitudePoints: resolvedAmplitude,
            opacity: clamped.opacity
        )
    }
}

public struct ChrysocollaBoardWavePlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: ChrysocollaBoardWaveStyle
    public let durationSeconds: Double
    public let amplitudePoints: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: ChrysocollaBoardWaveStyle,
        durationSeconds: Double,
        amplitudePoints: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.amplitudePoints = amplitudePoints == 0.0 ? 0.0 : amplitudePoints
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class ChrysocollaBoardWavePreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.chrysocollaBoardWavePreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = ChrysocollaBoardWavePreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> ChrysocollaBoardWaveSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(ChrysocollaBoardWaveSettings.self, from: data) else {
            return ChrysocollaBoardWaveSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: ChrysocollaBoardWaveSettings) -> Result<Void, ChrysocollaBoardWaveError> {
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
