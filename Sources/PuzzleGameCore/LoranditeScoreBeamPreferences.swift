import Foundation

public enum LoranditeScoreBeamStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case narrow
    case clear
    case wide
}

public enum LoranditeScoreBeamError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct LoranditeScoreBeamSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.68
    public static let minDurationSeconds: Double = 0.12
    public static let maxDurationSeconds: Double = 2.9

    public static let defaultBeamWidth: Double = 2.9
    public static let minBeamWidth: Double = 0.5
    public static let maxBeamWidth: Double = 11.5

    public static let defaultOpacity: Double = 0.85
    public static let minOpacity: Double = 0.15
    public static let maxOpacity: Double = 1.0

    public static let defaultMinComboCount: Int = 3
    public static let minAllowedComboCount: Int = 1
    public static let maxAllowedComboCount: Int = 30

    public var isEnabled: Bool
    public var style: LoranditeScoreBeamStyle
    public var durationSeconds: Double
    public var beamWidth: Double
    public var opacity: Double
    public var minComboCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: LoranditeScoreBeamStyle = .narrow,
        durationSeconds: Double = Self.defaultDurationSeconds,
        beamWidth: Double = Self.defaultBeamWidth,
        opacity: Double = Self.defaultOpacity,
        minComboCount: Int = Self.defaultMinComboCount,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.beamWidth = Self.clampBeamWidth(beamWidth)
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

    public static func clampBeamWidth(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxBeamWidth }
            if value == -.infinity { return minBeamWidth }
            return defaultBeamWidth
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minBeamWidth), maxBeamWidth)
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

    public func normalized() -> LoranditeScoreBeamSettings {
        LoranditeScoreBeamSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            beamWidth: beamWidth,
            opacity: opacity,
            minComboCount: minComboCount,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedBeam(
        comboCount: Int,
        scaleMultiplier: Double,
        isReduceMotionEnabled: Bool
    ) -> LoranditeScoreBeamPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, comboCount >= clamped.minComboCount else {
            return LoranditeScoreBeamPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                beamWidth: 0.0,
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

        let resolvedWidth = Self.clampBeamWidth(clamped.beamWidth * safeMultiplier)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return LoranditeScoreBeamPlan(
                isVisible: true,
                style: .narrow,
                durationSeconds: 0.0,
                beamWidth: clamped.beamWidth,
                opacity: clamped.opacity
            )
        }

        return LoranditeScoreBeamPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            beamWidth: resolvedWidth,
            opacity: clamped.opacity
        )
    }
}

public struct LoranditeScoreBeamPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: LoranditeScoreBeamStyle
    public let durationSeconds: Double
    public let beamWidth: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: LoranditeScoreBeamStyle,
        durationSeconds: Double,
        beamWidth: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.beamWidth = beamWidth == 0.0 ? 0.0 : beamWidth
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class LoranditeScoreBeamPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.loranditeScoreBeamPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = LoranditeScoreBeamPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> LoranditeScoreBeamSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(LoranditeScoreBeamSettings.self, from: data) else {
            return LoranditeScoreBeamSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: LoranditeScoreBeamSettings) -> Result<Void, LoranditeScoreBeamError> {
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
