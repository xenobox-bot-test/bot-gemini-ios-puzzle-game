import Foundation

public enum LarimarBoardWaveStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case gentle
    case crest
    case sweep
}

public enum LarimarBoardWaveError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct LarimarBoardWaveSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.75
    public static let minDurationSeconds: Double = 0.2
    public static let maxDurationSeconds: Double = 2.2

    public static let defaultAmplitudePoints: Double = 10.0
    public static let minAmplitudePoints: Double = 2.0
    public static let maxAmplitudePoints: Double = 32.0

    public static let defaultOpacity: Double = 0.55
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinRowClears: Int = 1
    public static let minAllowedRowClears: Int = 1
    public static let maxAllowedRowClears: Int = 8

    public var isEnabled: Bool
    public var style: LarimarBoardWaveStyle
    public var durationSeconds: Double
    public var amplitudePoints: Double
    public var opacity: Double
    public var minRowClears: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: LarimarBoardWaveStyle = .gentle,
        durationSeconds: Double = Self.defaultDurationSeconds,
        amplitudePoints: Double = Self.defaultAmplitudePoints,
        opacity: Double = Self.defaultOpacity,
        minRowClears: Int = Self.defaultMinRowClears,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.amplitudePoints = Self.clampAmplitudePoints(amplitudePoints)
        self.opacity = Self.clampOpacity(opacity)
        self.minRowClears = Self.clampMinRowClears(minRowClears)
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

    public static func clampMinRowClears(_ value: Int) -> Int {
        min(max(value, minAllowedRowClears), maxAllowedRowClears)
    }

    public func normalized() -> LarimarBoardWaveSettings {
        LarimarBoardWaveSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            amplitudePoints: amplitudePoints,
            opacity: opacity,
            minRowClears: minRowClears,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedWave(
        rowClears: Int,
        scaleFactor: Double,
        isReduceMotionEnabled: Bool
    ) -> LarimarBoardWavePlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, rowClears >= clamped.minRowClears else {
            return LarimarBoardWavePlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                amplitudePoints: 0.0,
                opacity: 0.0
            )
        }

        let safeScale: Double
        if scaleFactor.isFinite {
            let bounded = min(max(scaleFactor, 0.5), 2.0)
            safeScale = bounded == 0.0 ? 0.5 : bounded
        } else if scaleFactor == .infinity {
            safeScale = 2.0
        } else {
            safeScale = 1.0
        }

        let resolvedAmplitude = Self.clampAmplitudePoints(clamped.amplitudePoints * safeScale)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return LarimarBoardWavePlan(
                isVisible: true,
                style: .gentle,
                durationSeconds: 0.0,
                amplitudePoints: 0.0,
                opacity: clamped.opacity
            )
        }

        return LarimarBoardWavePlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            amplitudePoints: resolvedAmplitude,
            opacity: clamped.opacity
        )
    }
}

public struct LarimarBoardWavePlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: LarimarBoardWaveStyle
    public let durationSeconds: Double
    public let amplitudePoints: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: LarimarBoardWaveStyle,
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

public final class LarimarBoardWavePreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.larimarBoardWavePreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = LarimarBoardWavePreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> LarimarBoardWaveSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(LarimarBoardWaveSettings.self, from: data) else {
            return LarimarBoardWaveSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: LarimarBoardWaveSettings) -> Result<Void, LarimarBoardWaveError> {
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
