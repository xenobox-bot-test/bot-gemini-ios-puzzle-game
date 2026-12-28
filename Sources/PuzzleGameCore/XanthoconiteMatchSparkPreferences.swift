import Foundation

public enum XanthoconiteMatchSparkStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case calm
    case flicker
    case burst
}

public enum XanthoconiteMatchSparkError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct XanthoconiteMatchSparkSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.68
    public static let minDurationSeconds: Double = 0.14
    public static let maxDurationSeconds: Double = 3.0

    public static let defaultSparkReach: Double = 8.0
    public static let minSparkReach: Double = 1.5
    public static let maxSparkReach: Double = 28.0

    public static let defaultOpacity: Double = 0.8
    public static let minOpacity: Double = 0.12
    public static let maxOpacity: Double = 1.0

    public static let defaultMinComboCount: Int = 2
    public static let minAllowedComboCount: Int = 1
    public static let maxAllowedComboCount: Int = 24

    public var isEnabled: Bool
    public var style: XanthoconiteMatchSparkStyle
    public var durationSeconds: Double
    public var sparkReach: Double
    public var opacity: Double
    public var minComboCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: XanthoconiteMatchSparkStyle = .calm,
        durationSeconds: Double = Self.defaultDurationSeconds,
        sparkReach: Double = Self.defaultSparkReach,
        opacity: Double = Self.defaultOpacity,
        minComboCount: Int = Self.defaultMinComboCount,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.sparkReach = Self.clampSparkReach(sparkReach)
        self.opacity = Self.clampOpacity(opacity)
        self.minComboCount = Self.clampMinComboCount(minComboCount)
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

    public static func clampSparkReach(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxSparkReach }
            if value == -.infinity { return minSparkReach }
            return defaultSparkReach
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minSparkReach), maxSparkReach)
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

    public static func clampMinComboCount(_ value: Int) -> Int {
        min(max(value, minAllowedComboCount), maxAllowedComboCount)
    }

    public func normalized() -> XanthoconiteMatchSparkSettings {
        XanthoconiteMatchSparkSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            sparkReach: sparkReach,
            opacity: opacity,
            minComboCount: minComboCount,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedSpark(
        comboCount: Int,
        scaleMultiplier: Double,
        isReduceMotionEnabled: Bool
    ) -> XanthoconiteMatchSparkPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, comboCount >= clamped.minComboCount else {
            return XanthoconiteMatchSparkPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                sparkReach: 0.0,
                opacity: 0.0
            )
        }

        let safeMultiplier: Double
        if scaleMultiplier.isFinite {
            let normalizedMultiplier = scaleMultiplier == 0.0 ? 0.0 : scaleMultiplier
            safeMultiplier = min(max(normalizedMultiplier, 0.5), 2.0)
        } else if scaleMultiplier == .infinity {
            safeMultiplier = 2.0
        } else if scaleMultiplier == -.infinity {
            safeMultiplier = 0.5
        } else {
            safeMultiplier = 1.0
        }

        let resolvedReach = Self.clampSparkReach(clamped.sparkReach * safeMultiplier)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return XanthoconiteMatchSparkPlan(
                isVisible: true,
                style: .calm,
                durationSeconds: 0.0,
                sparkReach: clamped.sparkReach,
                opacity: clamped.opacity
            )
        }

        return XanthoconiteMatchSparkPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            sparkReach: resolvedReach,
            opacity: clamped.opacity
        )
    }
}

public struct XanthoconiteMatchSparkPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: XanthoconiteMatchSparkStyle
    public let durationSeconds: Double
    public let sparkReach: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: XanthoconiteMatchSparkStyle,
        durationSeconds: Double,
        sparkReach: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.sparkReach = sparkReach == 0.0 ? 0.0 : sparkReach
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class XanthoconiteMatchSparkPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.xanthoconiteMatchSparkPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = XanthoconiteMatchSparkPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> XanthoconiteMatchSparkSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(XanthoconiteMatchSparkSettings.self, from: data) else {
            return XanthoconiteMatchSparkSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: XanthoconiteMatchSparkSettings) -> Result<Void, XanthoconiteMatchSparkError> {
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
