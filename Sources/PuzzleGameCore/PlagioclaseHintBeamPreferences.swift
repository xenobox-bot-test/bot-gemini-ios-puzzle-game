import Foundation

public enum PlagioclaseHintBeamStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case soft
    case beam
    case sweep
}

public enum PlagioclaseHintBeamError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct PlagioclaseHintBeamSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.9
    public static let minDurationSeconds: Double = 0.2
    public static let maxDurationSeconds: Double = 4.0

    public static let defaultBeamWidth: Double = 6.0
    public static let minBeamWidth: Double = 1.0
    public static let maxBeamWidth: Double = 24.0

    public static let defaultOpacity: Double = 0.75
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinIdleSeconds: Int = 5
    public static let minAllowedIdleSeconds: Int = 1
    public static let maxAllowedIdleSeconds: Int = 60

    public var isEnabled: Bool
    public var style: PlagioclaseHintBeamStyle
    public var durationSeconds: Double
    public var beamWidth: Double
    public var opacity: Double
    public var minIdleSeconds: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: PlagioclaseHintBeamStyle = .soft,
        durationSeconds: Double = Self.defaultDurationSeconds,
        beamWidth: Double = Self.defaultBeamWidth,
        opacity: Double = Self.defaultOpacity,
        minIdleSeconds: Int = Self.defaultMinIdleSeconds,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.beamWidth = Self.clampBeamWidth(beamWidth)
        self.opacity = Self.clampOpacity(opacity)
        self.minIdleSeconds = Self.clampMinIdleSeconds(minIdleSeconds)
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

    public static func clampMinIdleSeconds(_ value: Int) -> Int {
        min(max(value, minAllowedIdleSeconds), maxAllowedIdleSeconds)
    }

    public func normalized() -> PlagioclaseHintBeamSettings {
        PlagioclaseHintBeamSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            beamWidth: beamWidth,
            opacity: opacity,
            minIdleSeconds: minIdleSeconds,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedBeam(
        idleSeconds: Int,
        widthScale: Double,
        isReduceMotionEnabled: Bool
    ) -> PlagioclaseHintBeamPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, idleSeconds >= clamped.minIdleSeconds else {
            return PlagioclaseHintBeamPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                beamWidth: 0.0,
                opacity: 0.0
            )
        }

        let safeScale: Double
        if widthScale.isFinite {
            let normalizedScale = widthScale == 0.0 ? 0.0 : widthScale
            safeScale = min(max(normalizedScale, 0.5), 2.0)
        } else if widthScale == .infinity {
            safeScale = 2.0
        } else if widthScale == -.infinity {
            safeScale = 0.5
        } else {
            safeScale = 1.0
        }

        let resolvedWidth = Self.clampBeamWidth(clamped.beamWidth * safeScale)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return PlagioclaseHintBeamPlan(
                isVisible: true,
                style: .soft,
                durationSeconds: 0.0,
                beamWidth: clamped.beamWidth,
                opacity: clamped.opacity
            )
        }

        return PlagioclaseHintBeamPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            beamWidth: resolvedWidth,
            opacity: clamped.opacity
        )
    }
}

public struct PlagioclaseHintBeamPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: PlagioclaseHintBeamStyle
    public let durationSeconds: Double
    public let beamWidth: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: PlagioclaseHintBeamStyle,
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

public final class PlagioclaseHintBeamPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.plagioclaseHintBeamPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = PlagioclaseHintBeamPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> PlagioclaseHintBeamSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(PlagioclaseHintBeamSettings.self, from: data) else {
            return PlagioclaseHintBeamSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: PlagioclaseHintBeamSettings) -> Result<Void, PlagioclaseHintBeamError> {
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
