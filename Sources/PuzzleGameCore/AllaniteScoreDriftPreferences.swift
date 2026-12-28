import Foundation

public enum AllaniteScoreDriftStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case gentle
    case drift
    case glide
}

public enum AllaniteScoreDriftError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct AllaniteScoreDriftSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.68
    public static let minDurationSeconds: Double = 0.14
    public static let maxDurationSeconds: Double = 3.1

    public static let defaultDriftDistance: Double = 6.5
    public static let minDriftDistance: Double = 1.0
    public static let maxDriftDistance: Double = 24.0

    public static let defaultOpacity: Double = 0.8
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinComboCount: Int = 3
    public static let minAllowedComboCount: Int = 1
    public static let maxAllowedComboCount: Int = 22

    public var isEnabled: Bool
    public var style: AllaniteScoreDriftStyle
    public var durationSeconds: Double
    public var driftDistance: Double
    public var opacity: Double
    public var minComboCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: AllaniteScoreDriftStyle = .gentle,
        durationSeconds: Double = Self.defaultDurationSeconds,
        driftDistance: Double = Self.defaultDriftDistance,
        opacity: Double = Self.defaultOpacity,
        minComboCount: Int = Self.defaultMinComboCount,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.driftDistance = Self.clampDriftDistance(driftDistance)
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

    public static func clampDriftDistance(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxDriftDistance }
            if value == -.infinity { return minDriftDistance }
            return defaultDriftDistance
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minDriftDistance), maxDriftDistance)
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

    public func normalized() -> AllaniteScoreDriftSettings {
        AllaniteScoreDriftSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            driftDistance: driftDistance,
            opacity: opacity,
            minComboCount: minComboCount,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedDrift(
        comboCount: Int,
        scaleMultiplier: Double,
        isReduceMotionEnabled: Bool
    ) -> AllaniteScoreDriftPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, comboCount >= clamped.minComboCount else {
            return AllaniteScoreDriftPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                driftDistance: 0.0,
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

        let resolvedDistance = Self.clampDriftDistance(clamped.driftDistance * safeMultiplier)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return AllaniteScoreDriftPlan(
                isVisible: true,
                style: .gentle,
                durationSeconds: 0.0,
                driftDistance: clamped.driftDistance,
                opacity: clamped.opacity
            )
        }

        return AllaniteScoreDriftPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            driftDistance: resolvedDistance,
            opacity: clamped.opacity
        )
    }
}

public struct AllaniteScoreDriftPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: AllaniteScoreDriftStyle
    public let durationSeconds: Double
    public let driftDistance: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: AllaniteScoreDriftStyle,
        durationSeconds: Double,
        driftDistance: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.driftDistance = driftDistance == 0.0 ? 0.0 : driftDistance
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class AllaniteScoreDriftPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.allaniteScoreDriftPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = AllaniteScoreDriftPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> AllaniteScoreDriftSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(AllaniteScoreDriftSettings.self, from: data) else {
            return AllaniteScoreDriftSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: AllaniteScoreDriftSettings) -> Result<Void, AllaniteScoreDriftError> {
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
