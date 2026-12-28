import Foundation

public enum UmangiteBoardTintStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case muted
    case wash
    case deep
}

public enum UmangiteBoardTintError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct UmangiteBoardTintSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.72
    public static let minDurationSeconds: Double = 0.15
    public static let maxDurationSeconds: Double = 3.2

    public static let defaultTintSpread: Double = 9.0
    public static let minTintSpread: Double = 2.0
    public static let maxTintSpread: Double = 30.0

    public static let defaultOpacity: Double = 0.76
    public static let minOpacity: Double = 0.12
    public static let maxOpacity: Double = 1.0

    public static let defaultMinComboCount: Int = 3
    public static let minAllowedComboCount: Int = 1
    public static let maxAllowedComboCount: Int = 24

    public var isEnabled: Bool
    public var style: UmangiteBoardTintStyle
    public var durationSeconds: Double
    public var tintSpread: Double
    public var opacity: Double
    public var minComboCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: UmangiteBoardTintStyle = .muted,
        durationSeconds: Double = Self.defaultDurationSeconds,
        tintSpread: Double = Self.defaultTintSpread,
        opacity: Double = Self.defaultOpacity,
        minComboCount: Int = Self.defaultMinComboCount,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.tintSpread = Self.clampTintSpread(tintSpread)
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

    public static func clampTintSpread(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxTintSpread }
            if value == -.infinity { return minTintSpread }
            return defaultTintSpread
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minTintSpread), maxTintSpread)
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

    public func normalized() -> UmangiteBoardTintSettings {
        UmangiteBoardTintSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            tintSpread: tintSpread,
            opacity: opacity,
            minComboCount: minComboCount,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedTint(
        comboCount: Int,
        scaleMultiplier: Double,
        isReduceMotionEnabled: Bool
    ) -> UmangiteBoardTintPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, comboCount >= clamped.minComboCount else {
            return UmangiteBoardTintPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                tintSpread: 0.0,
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

        let resolvedSpread = Self.clampTintSpread(clamped.tintSpread * safeMultiplier)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return UmangiteBoardTintPlan(
                isVisible: true,
                style: .muted,
                durationSeconds: 0.0,
                tintSpread: clamped.tintSpread,
                opacity: clamped.opacity
            )
        }

        return UmangiteBoardTintPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            tintSpread: resolvedSpread,
            opacity: clamped.opacity
        )
    }
}

public struct UmangiteBoardTintPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: UmangiteBoardTintStyle
    public let durationSeconds: Double
    public let tintSpread: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: UmangiteBoardTintStyle,
        durationSeconds: Double,
        tintSpread: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.tintSpread = tintSpread == 0.0 ? 0.0 : tintSpread
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class UmangiteBoardTintPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.umangiteBoardTintPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = UmangiteBoardTintPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> UmangiteBoardTintSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(UmangiteBoardTintSettings.self, from: data) else {
            return UmangiteBoardTintSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: UmangiteBoardTintSettings) -> Result<Void, UmangiteBoardTintError> {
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
