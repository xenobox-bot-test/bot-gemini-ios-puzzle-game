import Foundation

public enum RammelsbergiteBoardHaloStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case soft
    case radiant
    case intense
}

public enum RammelsbergiteBoardHaloError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct RammelsbergiteBoardHaloSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.85
    public static let minDurationSeconds: Double = 0.18
    public static let maxDurationSeconds: Double = 3.2

    public static let defaultHaloRadius: Double = 10.0
    public static let minHaloRadius: Double = 2.0
    public static let maxHaloRadius: Double = 36.0

    public static let defaultOpacity: Double = 0.78
    public static let minOpacity: Double = 0.12
    public static let maxOpacity: Double = 1.0

    public static let defaultMinComboCount: Int = 3
    public static let minAllowedComboCount: Int = 1
    public static let maxAllowedComboCount: Int = 30

    public var isEnabled: Bool
    public var style: RammelsbergiteBoardHaloStyle
    public var durationSeconds: Double
    public var haloRadius: Double
    public var opacity: Double
    public var minComboCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: RammelsbergiteBoardHaloStyle = .soft,
        durationSeconds: Double = Self.defaultDurationSeconds,
        haloRadius: Double = Self.defaultHaloRadius,
        opacity: Double = Self.defaultOpacity,
        minComboCount: Int = Self.defaultMinComboCount,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.haloRadius = Self.clampHaloRadius(haloRadius)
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

    public static func clampHaloRadius(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxHaloRadius }
            if value == -.infinity { return minHaloRadius }
            return defaultHaloRadius
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minHaloRadius), maxHaloRadius)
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

    public func normalized() -> RammelsbergiteBoardHaloSettings {
        RammelsbergiteBoardHaloSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            haloRadius: haloRadius,
            opacity: opacity,
            minComboCount: minComboCount,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedHalo(
        comboCount: Int,
        scaleMultiplier: Double,
        isReduceMotionEnabled: Bool
    ) -> RammelsbergiteBoardHaloPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, comboCount >= clamped.minComboCount else {
            return RammelsbergiteBoardHaloPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                haloRadius: 0.0,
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

        let resolvedRadius = Self.clampHaloRadius(clamped.haloRadius * safeMultiplier)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return RammelsbergiteBoardHaloPlan(
                isVisible: true,
                style: .soft,
                durationSeconds: 0.0,
                haloRadius: clamped.haloRadius,
                opacity: clamped.opacity
            )
        }

        return RammelsbergiteBoardHaloPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            haloRadius: resolvedRadius,
            opacity: clamped.opacity
        )
    }
}

public struct RammelsbergiteBoardHaloPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: RammelsbergiteBoardHaloStyle
    public let durationSeconds: Double
    public let haloRadius: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: RammelsbergiteBoardHaloStyle,
        durationSeconds: Double,
        haloRadius: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.haloRadius = haloRadius == 0.0 ? 0.0 : haloRadius
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class RammelsbergiteBoardHaloPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.rammelsbergiteBoardHaloPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = RammelsbergiteBoardHaloPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> RammelsbergiteBoardHaloSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(RammelsbergiteBoardHaloSettings.self, from: data) else {
            return RammelsbergiteBoardHaloSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: RammelsbergiteBoardHaloSettings) -> Result<Void, RammelsbergiteBoardHaloError> {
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
