import Foundation

public enum XenotimeMatchSparkStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case soft
    case flare
    case burst
}

public enum XenotimeMatchSparkError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct XenotimeMatchSparkSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.42
    public static let minDurationSeconds: Double = 0.1
    public static let maxDurationSeconds: Double = 1.6

    public static let defaultSpreadPoints: Double = 18.0
    public static let minSpreadPoints: Double = 0.0
    public static let maxSpreadPoints: Double = 64.0

    public static let defaultOpacity: Double = 0.78
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinMatchSize: Int = 3
    public static let minAllowedMatchSize: Int = 2
    public static let maxAllowedMatchSize: Int = 12

    public var isEnabled: Bool
    public var style: XenotimeMatchSparkStyle
    public var durationSeconds: Double
    public var spreadPoints: Double
    public var opacity: Double
    public var minMatchSize: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: XenotimeMatchSparkStyle = .soft,
        durationSeconds: Double = Self.defaultDurationSeconds,
        spreadPoints: Double = Self.defaultSpreadPoints,
        opacity: Double = Self.defaultOpacity,
        minMatchSize: Int = Self.defaultMinMatchSize,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.spreadPoints = Self.clampSpreadPoints(spreadPoints)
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

    public static func clampMinMatchSize(_ value: Int) -> Int {
        min(max(value, minAllowedMatchSize), maxAllowedMatchSize)
    }

    public func normalized() -> XenotimeMatchSparkSettings {
        XenotimeMatchSparkSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            spreadPoints: spreadPoints,
            opacity: opacity,
            minMatchSize: minMatchSize,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedSpark(
        matchSize: Int,
        spreadScale: Double,
        isReduceMotionEnabled: Bool
    ) -> XenotimeMatchSparkPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, matchSize >= clamped.minMatchSize else {
            return XenotimeMatchSparkPlan(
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

        let resolvedSpreadPoints = Self.clampSpreadPoints(clamped.spreadPoints * safeScale)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return XenotimeMatchSparkPlan(
                isVisible: true,
                style: .soft,
                durationSeconds: 0.0,
                spreadPoints: 0.0,
                opacity: clamped.opacity
            )
        }

        return XenotimeMatchSparkPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            spreadPoints: resolvedSpreadPoints,
            opacity: clamped.opacity
        )
    }
}

public struct XenotimeMatchSparkPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: XenotimeMatchSparkStyle
    public let durationSeconds: Double
    public let spreadPoints: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: XenotimeMatchSparkStyle,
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

public final class XenotimeMatchSparkPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.xenotimeMatchSparkPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = XenotimeMatchSparkPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> XenotimeMatchSparkSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(XenotimeMatchSparkSettings.self, from: data) else {
            return XenotimeMatchSparkSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: XenotimeMatchSparkSettings) -> Result<Void, XenotimeMatchSparkError> {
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
