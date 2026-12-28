import Foundation

public enum ViolariteHintBeamStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case soft
    case beam
    case bright
}

public enum ViolariteHintBeamError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct ViolariteHintBeamSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.7
    public static let minDurationSeconds: Double = 0.14
    public static let maxDurationSeconds: Double = 3.1

    public static let defaultBeamLength: Double = 10.5
    public static let minBeamLength: Double = 2.0
    public static let maxBeamLength: Double = 32.0

    public static let defaultOpacity: Double = 0.86
    public static let minOpacity: Double = 0.15
    public static let maxOpacity: Double = 1.0

    public static let defaultMinComboCount: Int = 3
    public static let minAllowedComboCount: Int = 1
    public static let maxAllowedComboCount: Int = 20

    public var isEnabled: Bool
    public var style: ViolariteHintBeamStyle
    public var durationSeconds: Double
    public var beamLength: Double
    public var opacity: Double
    public var minComboCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: ViolariteHintBeamStyle = .soft,
        durationSeconds: Double = Self.defaultDurationSeconds,
        beamLength: Double = Self.defaultBeamLength,
        opacity: Double = Self.defaultOpacity,
        minComboCount: Int = Self.defaultMinComboCount,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.beamLength = Self.clampBeamLength(beamLength)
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

    public static func clampBeamLength(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxBeamLength }
            if value == -.infinity { return minBeamLength }
            return defaultBeamLength
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minBeamLength), maxBeamLength)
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

    public func normalized() -> ViolariteHintBeamSettings {
        ViolariteHintBeamSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            beamLength: beamLength,
            opacity: opacity,
            minComboCount: minComboCount,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedBeam(
        comboCount: Int,
        scaleMultiplier: Double,
        isReduceMotionEnabled: Bool
    ) -> ViolariteHintBeamPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, comboCount >= clamped.minComboCount else {
            return ViolariteHintBeamPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                beamLength: 0.0,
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

        let resolvedLength = Self.clampBeamLength(clamped.beamLength * safeMultiplier)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return ViolariteHintBeamPlan(
                isVisible: true,
                style: .soft,
                durationSeconds: 0.0,
                beamLength: clamped.beamLength,
                opacity: clamped.opacity
            )
        }

        return ViolariteHintBeamPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            beamLength: resolvedLength,
            opacity: clamped.opacity
        )
    }
}

public struct ViolariteHintBeamPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: ViolariteHintBeamStyle
    public let durationSeconds: Double
    public let beamLength: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: ViolariteHintBeamStyle,
        durationSeconds: Double,
        beamLength: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.beamLength = beamLength == 0.0 ? 0.0 : beamLength
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class ViolariteHintBeamPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.violariteHintBeamPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = ViolariteHintBeamPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> ViolariteHintBeamSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(ViolariteHintBeamSettings.self, from: data) else {
            return ViolariteHintBeamSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: ViolariteHintBeamSettings) -> Result<Void, ViolariteHintBeamError> {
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
