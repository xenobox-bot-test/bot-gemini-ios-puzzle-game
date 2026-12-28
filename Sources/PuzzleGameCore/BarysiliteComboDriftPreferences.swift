import Foundation

public enum BarysiliteComboDriftStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case gentle
    case arc
    case float
}

public enum BarysiliteComboDriftError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct BarysiliteComboDriftSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.62
    public static let minDurationSeconds: Double = 0.14
    public static let maxDurationSeconds: Double = 2.4

    public static let defaultDriftPoints: Double = 16.0
    public static let minDriftPoints: Double = 0.0
    public static let maxDriftPoints: Double = 60.0

    public static let defaultOpacity: Double = 0.78
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinComboCount: Int = 2
    public static let minAllowedComboCount: Int = 1
    public static let maxAllowedComboCount: Int = 20

    public var isEnabled: Bool
    public var style: BarysiliteComboDriftStyle
    public var durationSeconds: Double
    public var driftPoints: Double
    public var opacity: Double
    public var minComboCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: BarysiliteComboDriftStyle = .gentle,
        durationSeconds: Double = Self.defaultDurationSeconds,
        driftPoints: Double = Self.defaultDriftPoints,
        opacity: Double = Self.defaultOpacity,
        minComboCount: Int = Self.defaultMinComboCount,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.driftPoints = Self.clampDriftPoints(driftPoints)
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

    public static func clampDriftPoints(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxDriftPoints }
            if value == -.infinity { return minDriftPoints }
            return defaultDriftPoints
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minDriftPoints), maxDriftPoints)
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

    public func normalized() -> BarysiliteComboDriftSettings {
        BarysiliteComboDriftSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            driftPoints: driftPoints,
            opacity: opacity,
            minComboCount: minComboCount,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedDrift(
        comboCount: Int,
        driftScale: Double,
        isReduceMotionEnabled: Bool
    ) -> BarysiliteComboDriftPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, comboCount >= clamped.minComboCount else {
            return BarysiliteComboDriftPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                driftPoints: 0.0,
                opacity: 0.0
            )
        }

        let safeScale: Double
        if driftScale.isFinite {
            let bounded = min(max(driftScale, 0.5), 2.0)
            safeScale = bounded == 0.0 ? 0.5 : bounded
        } else if driftScale == .infinity {
            safeScale = 2.0
        } else {
            safeScale = 1.0
        }

        let resolvedDrift = Self.clampDriftPoints(clamped.driftPoints * safeScale)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return BarysiliteComboDriftPlan(
                isVisible: true,
                style: .gentle,
                durationSeconds: 0.0,
                driftPoints: 0.0,
                opacity: clamped.opacity
            )
        }

        return BarysiliteComboDriftPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            driftPoints: resolvedDrift,
            opacity: clamped.opacity
        )
    }
}

public struct BarysiliteComboDriftPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: BarysiliteComboDriftStyle
    public let durationSeconds: Double
    public let driftPoints: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: BarysiliteComboDriftStyle,
        durationSeconds: Double,
        driftPoints: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.driftPoints = driftPoints == 0.0 ? 0.0 : driftPoints
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class BarysiliteComboDriftPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.barysiliteComboDriftPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = BarysiliteComboDriftPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> BarysiliteComboDriftSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(BarysiliteComboDriftSettings.self, from: data) else {
            return BarysiliteComboDriftSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: BarysiliteComboDriftSettings) -> Result<Void, BarysiliteComboDriftError> {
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
