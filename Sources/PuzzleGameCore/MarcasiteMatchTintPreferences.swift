import Foundation

public enum MarcasiteMatchTintStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case soft
    case tint
    case brass
}

public enum MarcasiteMatchTintError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct MarcasiteMatchTintSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.52
    public static let minDurationSeconds: Double = 0.1
    public static let maxDurationSeconds: Double = 2.4

    public static let defaultTintRadius: Double = 4.2
    public static let minTintRadius: Double = 0.5
    public static let maxTintRadius: Double = 17.0

    public static let defaultOpacity: Double = 0.80
    public static let minOpacity: Double = 0.14
    public static let maxOpacity: Double = 1.0

    public static let defaultMinComboCount: Int = 2
    public static let minAllowedComboCount: Int = 1
    public static let maxAllowedComboCount: Int = 24

    public var isEnabled: Bool
    public var style: MarcasiteMatchTintStyle
    public var durationSeconds: Double
    public var tintRadius: Double
    public var opacity: Double
    public var minComboCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: MarcasiteMatchTintStyle = .soft,
        durationSeconds: Double = Self.defaultDurationSeconds,
        tintRadius: Double = Self.defaultTintRadius,
        opacity: Double = Self.defaultOpacity,
        minComboCount: Int = Self.defaultMinComboCount,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.tintRadius = Self.clampTintRadius(tintRadius)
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

    public static func clampTintRadius(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxTintRadius }
            if value == -.infinity { return minTintRadius }
            return defaultTintRadius
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minTintRadius), maxTintRadius)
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

    public func normalized() -> MarcasiteMatchTintSettings {
        MarcasiteMatchTintSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            tintRadius: tintRadius,
            opacity: opacity,
            minComboCount: minComboCount,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedTint(
        comboCount: Int,
        scaleMultiplier: Double,
        isReduceMotionEnabled: Bool
    ) -> MarcasiteMatchTintPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, comboCount >= clamped.minComboCount else {
            return MarcasiteMatchTintPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                tintRadius: 0.0,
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

        let resolvedDimension = Self.clampTintRadius(clamped.tintRadius * safeMultiplier)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return MarcasiteMatchTintPlan(
                isVisible: true,
                style: .soft,
                durationSeconds: 0.0,
                tintRadius: clamped.tintRadius,
                opacity: clamped.opacity
            )
        }

        return MarcasiteMatchTintPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            tintRadius: resolvedDimension,
            opacity: clamped.opacity
        )
    }
}

public struct MarcasiteMatchTintPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: MarcasiteMatchTintStyle
    public let durationSeconds: Double
    public let tintRadius: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: MarcasiteMatchTintStyle,
        durationSeconds: Double,
        tintRadius: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.tintRadius = tintRadius == 0.0 ? 0.0 : tintRadius
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class MarcasiteMatchTintPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.marcasiteMatchTintPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = MarcasiteMatchTintPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> MarcasiteMatchTintSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(MarcasiteMatchTintSettings.self, from: data) else {
            return MarcasiteMatchTintSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: MarcasiteMatchTintSettings) -> Result<Void, MarcasiteMatchTintError> {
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
