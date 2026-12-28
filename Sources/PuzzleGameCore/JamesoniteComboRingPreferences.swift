import Foundation

public enum JamesoniteComboRingStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case thin
    case bold
    case halo
}

public enum JamesoniteComboRingError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct JamesoniteComboRingSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.62
    public static let minDurationSeconds: Double = 0.12
    public static let maxDurationSeconds: Double = 2.8

    public static let defaultRingWidth: Double = 2.2
    public static let minRingWidth: Double = 0.5
    public static let maxRingWidth: Double = 9.0

    public static let defaultOpacity: Double = 0.78
    public static let minOpacity: Double = 0.15
    public static let maxOpacity: Double = 1.0

    public static let defaultMinComboCount: Int = 2
    public static let minAllowedComboCount: Int = 1
    public static let maxAllowedComboCount: Int = 25

    public var isEnabled: Bool
    public var style: JamesoniteComboRingStyle
    public var durationSeconds: Double
    public var ringWidth: Double
    public var opacity: Double
    public var minComboCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: JamesoniteComboRingStyle = .thin,
        durationSeconds: Double = Self.defaultDurationSeconds,
        ringWidth: Double = Self.defaultRingWidth,
        opacity: Double = Self.defaultOpacity,
        minComboCount: Int = Self.defaultMinComboCount,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.ringWidth = Self.clampRingWidth(ringWidth)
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

    public static func clampRingWidth(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxRingWidth }
            if value == -.infinity { return minRingWidth }
            return defaultRingWidth
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minRingWidth), maxRingWidth)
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

    public func normalized() -> JamesoniteComboRingSettings {
        JamesoniteComboRingSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            ringWidth: ringWidth,
            opacity: opacity,
            minComboCount: minComboCount,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedRing(
        comboCount: Int,
        scaleMultiplier: Double,
        isReduceMotionEnabled: Bool
    ) -> JamesoniteComboRingPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, comboCount >= clamped.minComboCount else {
            return JamesoniteComboRingPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                ringWidth: 0.0,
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

        let resolvedWidth = Self.clampRingWidth(clamped.ringWidth * safeMultiplier)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return JamesoniteComboRingPlan(
                isVisible: true,
                style: .thin,
                durationSeconds: 0.0,
                ringWidth: clamped.ringWidth,
                opacity: clamped.opacity
            )
        }

        return JamesoniteComboRingPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            ringWidth: resolvedWidth,
            opacity: clamped.opacity
        )
    }
}

public struct JamesoniteComboRingPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: JamesoniteComboRingStyle
    public let durationSeconds: Double
    public let ringWidth: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: JamesoniteComboRingStyle,
        durationSeconds: Double,
        ringWidth: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.ringWidth = ringWidth == 0.0 ? 0.0 : ringWidth
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class JamesoniteComboRingPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.jamesoniteComboRingPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = JamesoniteComboRingPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> JamesoniteComboRingSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(JamesoniteComboRingSettings.self, from: data) else {
            return JamesoniteComboRingSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: JamesoniteComboRingSettings) -> Result<Void, JamesoniteComboRingError> {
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
