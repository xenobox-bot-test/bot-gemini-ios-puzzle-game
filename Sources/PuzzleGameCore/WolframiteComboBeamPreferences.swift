import Foundation

public enum WolframiteComboBeamStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case slim
    case beam
    case steel
}

public enum WolframiteComboBeamError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct WolframiteComboBeamSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.6
    public static let minDurationSeconds: Double = 0.12
    public static let maxDurationSeconds: Double = 2.8

    public static let defaultBeamSpread: Double = 5.2
    public static let minBeamSpread: Double = 0.6
    public static let maxBeamSpread: Double = 20.0

    public static let defaultOpacity: Double = 0.87
    public static let minOpacity: Double = 0.18
    public static let maxOpacity: Double = 1.0

    public static let defaultMinComboCount: Int = 2
    public static let minAllowedComboCount: Int = 1
    public static let maxAllowedComboCount: Int = 20

    public var isEnabled: Bool
    public var style: WolframiteComboBeamStyle
    public var durationSeconds: Double
    public var beamSpread: Double
    public var opacity: Double
    public var minComboCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: WolframiteComboBeamStyle = .slim,
        durationSeconds: Double = Self.defaultDurationSeconds,
        beamSpread: Double = Self.defaultBeamSpread,
        opacity: Double = Self.defaultOpacity,
        minComboCount: Int = Self.defaultMinComboCount,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.beamSpread = Self.clampBeamSpread(beamSpread)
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

    public static func clampBeamSpread(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxBeamSpread }
            if value == -.infinity { return minBeamSpread }
            return defaultBeamSpread
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minBeamSpread), maxBeamSpread)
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

    public func normalized() -> WolframiteComboBeamSettings {
        WolframiteComboBeamSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            beamSpread: beamSpread,
            opacity: opacity,
            minComboCount: minComboCount,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedBeam(
        comboCount: Int,
        scaleMultiplier: Double,
        isReduceMotionEnabled: Bool
    ) -> WolframiteComboBeamPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, comboCount >= clamped.minComboCount else {
            return WolframiteComboBeamPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                beamSpread: 0.0,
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

        let resolvedDimension = Self.clampBeamSpread(clamped.beamSpread * safeMultiplier)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return WolframiteComboBeamPlan(
                isVisible: true,
                style: .slim,
                durationSeconds: 0.0,
                beamSpread: clamped.beamSpread,
                opacity: clamped.opacity
            )
        }

        return WolframiteComboBeamPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            beamSpread: resolvedDimension,
            opacity: clamped.opacity
        )
    }
}

public struct WolframiteComboBeamPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: WolframiteComboBeamStyle
    public let durationSeconds: Double
    public let beamSpread: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: WolframiteComboBeamStyle,
        durationSeconds: Double,
        beamSpread: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.beamSpread = beamSpread == 0.0 ? 0.0 : beamSpread
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class WolframiteComboBeamPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.wolframiteComboBeamPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = WolframiteComboBeamPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> WolframiteComboBeamSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(WolframiteComboBeamSettings.self, from: data) else {
            return WolframiteComboBeamSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: WolframiteComboBeamSettings) -> Result<Void, WolframiteComboBeamError> {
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
