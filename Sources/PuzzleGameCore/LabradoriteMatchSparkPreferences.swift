import Foundation

public enum LabradoriteMatchSparkStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case fleck
    case arc
    case aurora
}

public enum LabradoriteMatchSparkError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct LabradoriteMatchSparkSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.54
    public static let minDurationSeconds: Double = 0.12
    public static let maxDurationSeconds: Double = 1.9

    public static let defaultSpreadPoints: Double = 24.0
    public static let minSpreadPoints: Double = 6.0
    public static let maxSpreadPoints: Double = 68.0

    public static let defaultOpacity: Double = 0.78
    public static let minOpacity: Double = 0.15
    public static let maxOpacity: Double = 1.0

    public static let defaultMinMatchCount: Int = 3
    public static let minAllowedMatchCount: Int = 2
    public static let maxAllowedMatchCount: Int = 12

    public var isEnabled: Bool
    public var style: LabradoriteMatchSparkStyle
    public var durationSeconds: Double
    public var spreadPoints: Double
    public var opacity: Double
    public var minMatchCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: LabradoriteMatchSparkStyle = .fleck,
        durationSeconds: Double = Self.defaultDurationSeconds,
        spreadPoints: Double = Self.defaultSpreadPoints,
        opacity: Double = Self.defaultOpacity,
        minMatchCount: Int = Self.defaultMinMatchCount,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.spreadPoints = Self.clampSpreadPoints(spreadPoints)
        self.opacity = Self.clampOpacity(opacity)
        self.minMatchCount = Self.clampMinMatchCount(minMatchCount)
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

    public static func clampMinMatchCount(_ value: Int) -> Int {
        min(max(value, minAllowedMatchCount), maxAllowedMatchCount)
    }

    public func normalized() -> LabradoriteMatchSparkSettings {
        LabradoriteMatchSparkSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            spreadPoints: spreadPoints,
            opacity: opacity,
            minMatchCount: minMatchCount,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedSpark(
        matchCount: Int,
        spreadScale: Double,
        isReduceMotionEnabled: Bool
    ) -> LabradoriteMatchSparkPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, matchCount >= clamped.minMatchCount else {
            return LabradoriteMatchSparkPlan(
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
            return LabradoriteMatchSparkPlan(
                isVisible: true,
                style: .fleck,
                durationSeconds: 0.0,
                spreadPoints: clamped.spreadPoints,
                opacity: clamped.opacity
            )
        }

        return LabradoriteMatchSparkPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            spreadPoints: resolvedSpread,
            opacity: clamped.opacity
        )
    }
}

public struct LabradoriteMatchSparkPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: LabradoriteMatchSparkStyle
    public let durationSeconds: Double
    public let spreadPoints: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: LabradoriteMatchSparkStyle,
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

public final class LabradoriteMatchSparkPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.labradoriteMatchSparkPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = LabradoriteMatchSparkPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> LabradoriteMatchSparkSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(LabradoriteMatchSparkSettings.self, from: data) else {
            return LabradoriteMatchSparkSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: LabradoriteMatchSparkSettings) -> Result<Void, LabradoriteMatchSparkError> {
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
