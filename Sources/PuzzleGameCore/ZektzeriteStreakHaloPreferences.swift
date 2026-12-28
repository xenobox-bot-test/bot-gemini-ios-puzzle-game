import Foundation

public enum ZektzeriteStreakHaloStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case subtle
    case ring
    case vivid
}

public enum ZektzeriteStreakHaloError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct ZektzeriteStreakHaloSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.7
    public static let minDurationSeconds: Double = 0.14
    public static let maxDurationSeconds: Double = 3.1

    public static let defaultHaloRadius: Double = 8.5
    public static let minHaloRadius: Double = 1.5
    public static let maxHaloRadius: Double = 30.0

    public static let defaultOpacity: Double = 0.86
    public static let minOpacity: Double = 0.12
    public static let maxOpacity: Double = 1.0

    public static let defaultMinComboCount: Int = 2
    public static let minAllowedComboCount: Int = 1
    public static let maxAllowedComboCount: Int = 24

    public var isEnabled: Bool
    public var style: ZektzeriteStreakHaloStyle
    public var durationSeconds: Double
    public var haloRadius: Double
    public var opacity: Double
    public var minComboCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: ZektzeriteStreakHaloStyle = .subtle,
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

    public func normalized() -> ZektzeriteStreakHaloSettings {
        ZektzeriteStreakHaloSettings(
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
    ) -> ZektzeriteStreakHaloPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, comboCount >= clamped.minComboCount else {
            return ZektzeriteStreakHaloPlan(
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
            return ZektzeriteStreakHaloPlan(
                isVisible: true,
                style: .subtle,
                durationSeconds: 0.0,
                haloRadius: clamped.haloRadius,
                opacity: clamped.opacity
            )
        }

        return ZektzeriteStreakHaloPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            haloRadius: resolvedRadius,
            opacity: clamped.opacity
        )
    }
}

public struct ZektzeriteStreakHaloPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: ZektzeriteStreakHaloStyle
    public let durationSeconds: Double
    public let haloRadius: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: ZektzeriteStreakHaloStyle,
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

public final class ZektzeriteStreakHaloPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.zektzeriteStreakHaloPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = ZektzeriteStreakHaloPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> ZektzeriteStreakHaloSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(ZektzeriteStreakHaloSettings.self, from: data) else {
            return ZektzeriteStreakHaloSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: ZektzeriteStreakHaloSettings) -> Result<Void, ZektzeriteStreakHaloError> {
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
