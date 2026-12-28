import Foundation

public enum DumortieriteScoreRimStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case thin
    case crisp
    case radiant
}

public enum DumortieriteScoreRimError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct DumortieriteScoreRimSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.48
    public static let minDurationSeconds: Double = 0.1
    public static let maxDurationSeconds: Double = 1.9

    public static let defaultRimWidthPoints: Double = 3.0
    public static let minRimWidthPoints: Double = 0.0
    public static let maxRimWidthPoints: Double = 14.0

    public static let defaultOpacity: Double = 0.82
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinScoreDelta: Int = 50
    public static let minAllowedScoreDelta: Int = 10
    public static let maxAllowedScoreDelta: Int = 1000

    public var isEnabled: Bool
    public var style: DumortieriteScoreRimStyle
    public var durationSeconds: Double
    public var rimWidthPoints: Double
    public var opacity: Double
    public var minScoreDelta: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: DumortieriteScoreRimStyle = .thin,
        durationSeconds: Double = Self.defaultDurationSeconds,
        rimWidthPoints: Double = Self.defaultRimWidthPoints,
        opacity: Double = Self.defaultOpacity,
        minScoreDelta: Int = Self.defaultMinScoreDelta,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.rimWidthPoints = Self.clampRimWidthPoints(rimWidthPoints)
        self.opacity = Self.clampOpacity(opacity)
        self.minScoreDelta = Self.clampMinScoreDelta(minScoreDelta)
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

    public static func clampRimWidthPoints(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxRimWidthPoints }
            if value == -.infinity { return minRimWidthPoints }
            return defaultRimWidthPoints
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minRimWidthPoints), maxRimWidthPoints)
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

    public static func clampMinScoreDelta(_ value: Int) -> Int {
        min(max(value, minAllowedScoreDelta), maxAllowedScoreDelta)
    }

    public func normalized() -> DumortieriteScoreRimSettings {
        DumortieriteScoreRimSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            rimWidthPoints: rimWidthPoints,
            opacity: opacity,
            minScoreDelta: minScoreDelta,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedRim(
        scoreDelta: Int,
        widthScale: Double,
        isReduceMotionEnabled: Bool
    ) -> DumortieriteScoreRimPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, scoreDelta >= clamped.minScoreDelta else {
            return DumortieriteScoreRimPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                rimWidthPoints: 0.0,
                opacity: 0.0
            )
        }

        let safeScale: Double
        if widthScale.isFinite {
            let bounded = min(max(widthScale, 0.5), 2.0)
            safeScale = bounded == 0.0 ? 0.5 : bounded
        } else if widthScale == .infinity {
            safeScale = 2.0
        } else {
            safeScale = 1.0
        }

        let resolvedWidth = Self.clampRimWidthPoints(clamped.rimWidthPoints * safeScale)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return DumortieriteScoreRimPlan(
                isVisible: true,
                style: .thin,
                durationSeconds: 0.0,
                rimWidthPoints: 0.0,
                opacity: clamped.opacity
            )
        }

        return DumortieriteScoreRimPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            rimWidthPoints: resolvedWidth,
            opacity: clamped.opacity
        )
    }
}

public struct DumortieriteScoreRimPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: DumortieriteScoreRimStyle
    public let durationSeconds: Double
    public let rimWidthPoints: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: DumortieriteScoreRimStyle,
        durationSeconds: Double,
        rimWidthPoints: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.rimWidthPoints = rimWidthPoints == 0.0 ? 0.0 : rimWidthPoints
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class DumortieriteScoreRimPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.dumortieriteScoreRimPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = DumortieriteScoreRimPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> DumortieriteScoreRimSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(DumortieriteScoreRimSettings.self, from: data) else {
            return DumortieriteScoreRimSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: DumortieriteScoreRimSettings) -> Result<Void, DumortieriteScoreRimError> {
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
