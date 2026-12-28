import Foundation

public enum PectoliteScoreSparkStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case gentle
    case flash
    case burst
}

public enum PectoliteScoreSparkError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct PectoliteScoreSparkSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.44
    public static let minDurationSeconds: Double = 0.1
    public static let maxDurationSeconds: Double = 1.8

    public static let defaultSpreadPoints: Double = 18.0
    public static let minSpreadPoints: Double = 0.0
    public static let maxSpreadPoints: Double = 60.0

    public static let defaultOpacity: Double = 0.8
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinScoreDelta: Int = 50
    public static let minAllowedScoreDelta: Int = 10
    public static let maxAllowedScoreDelta: Int = 1000

    public var isEnabled: Bool
    public var style: PectoliteScoreSparkStyle
    public var durationSeconds: Double
    public var spreadPoints: Double
    public var opacity: Double
    public var minScoreDelta: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: PectoliteScoreSparkStyle = .gentle,
        durationSeconds: Double = Self.defaultDurationSeconds,
        spreadPoints: Double = Self.defaultSpreadPoints,
        opacity: Double = Self.defaultOpacity,
        minScoreDelta: Int = Self.defaultMinScoreDelta,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.spreadPoints = Self.clampSpreadPoints(spreadPoints)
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

    public static func clampSpreadPoints(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxSpreadPoints }
            if value == -.infinity { return minSpreadPoints }
            return defaultSpreadPoints
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minSpreadPoints), maxSpreadPoints)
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

    public func normalized() -> PectoliteScoreSparkSettings {
        PectoliteScoreSparkSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            spreadPoints: spreadPoints,
            opacity: opacity,
            minScoreDelta: minScoreDelta,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedSpark(
        scoreDelta: Int,
        spreadScale: Double,
        isReduceMotionEnabled: Bool
    ) -> PectoliteScoreSparkPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, scoreDelta >= clamped.minScoreDelta else {
            return PectoliteScoreSparkPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                spreadPoints: 0.0,
                opacity: 0.0
            )
        }

        let safeScale: Double
        if spreadScale.isFinite {
            let bounded = min(max(spreadScale, 0.5), 2.0)
            safeScale = bounded == 0.0 ? 0.5 : bounded
        } else if spreadScale == .infinity {
            safeScale = 2.0
        } else {
            safeScale = 1.0
        }

        let resolvedSpread = Self.clampSpreadPoints(clamped.spreadPoints * safeScale)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return PectoliteScoreSparkPlan(
                isVisible: true,
                style: .gentle,
                durationSeconds: 0.0,
                spreadPoints: 0.0,
                opacity: clamped.opacity
            )
        }

        return PectoliteScoreSparkPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            spreadPoints: resolvedSpread,
            opacity: clamped.opacity
        )
    }
}

public struct PectoliteScoreSparkPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: PectoliteScoreSparkStyle
    public let durationSeconds: Double
    public let spreadPoints: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: PectoliteScoreSparkStyle,
        durationSeconds: Double,
        spreadPoints: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.spreadPoints = spreadPoints == 0.0 ? 0.0 : spreadPoints
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class PectoliteScoreSparkPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.pectoliteScoreSparkPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = PectoliteScoreSparkPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> PectoliteScoreSparkSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(PectoliteScoreSparkSettings.self, from: data) else {
            return PectoliteScoreSparkSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: PectoliteScoreSparkSettings) -> Result<Void, PectoliteScoreSparkError> {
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
