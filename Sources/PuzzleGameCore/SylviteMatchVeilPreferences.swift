import Foundation

public enum SylviteMatchVeilStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case thin
    case veil
    case rose
}

public enum SylviteMatchVeilError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct SylviteMatchVeilSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.5
    public static let minDurationSeconds: Double = 0.1
    public static let maxDurationSeconds: Double = 2.4

    public static let defaultVeilRadius: Double = 4.0
    public static let minVeilRadius: Double = 0.5
    public static let maxVeilRadius: Double = 17.0

    public static let defaultOpacity: Double = 0.82
    public static let minOpacity: Double = 0.16
    public static let maxOpacity: Double = 1.0

    public static let defaultMinComboCount: Int = 3
    public static let minAllowedComboCount: Int = 1
    public static let maxAllowedComboCount: Int = 22

    public var isEnabled: Bool
    public var style: SylviteMatchVeilStyle
    public var durationSeconds: Double
    public var veilRadius: Double
    public var opacity: Double
    public var minComboCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: SylviteMatchVeilStyle = .thin,
        durationSeconds: Double = Self.defaultDurationSeconds,
        veilRadius: Double = Self.defaultVeilRadius,
        opacity: Double = Self.defaultOpacity,
        minComboCount: Int = Self.defaultMinComboCount,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.veilRadius = Self.clampVeilRadius(veilRadius)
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

    public static func clampVeilRadius(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxVeilRadius }
            if value == -.infinity { return minVeilRadius }
            return defaultVeilRadius
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minVeilRadius), maxVeilRadius)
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

    public func normalized() -> SylviteMatchVeilSettings {
        SylviteMatchVeilSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            veilRadius: veilRadius,
            opacity: opacity,
            minComboCount: minComboCount,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedVeil(
        comboCount: Int,
        scaleMultiplier: Double,
        isReduceMotionEnabled: Bool
    ) -> SylviteMatchVeilPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, comboCount >= clamped.minComboCount else {
            return SylviteMatchVeilPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                veilRadius: 0.0,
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

        let resolvedDimension = Self.clampVeilRadius(clamped.veilRadius * safeMultiplier)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return SylviteMatchVeilPlan(
                isVisible: true,
                style: .thin,
                durationSeconds: 0.0,
                veilRadius: clamped.veilRadius,
                opacity: clamped.opacity
            )
        }

        return SylviteMatchVeilPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            veilRadius: resolvedDimension,
            opacity: clamped.opacity
        )
    }
}

public struct SylviteMatchVeilPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: SylviteMatchVeilStyle
    public let durationSeconds: Double
    public let veilRadius: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: SylviteMatchVeilStyle,
        durationSeconds: Double,
        veilRadius: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.veilRadius = veilRadius == 0.0 ? 0.0 : veilRadius
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class SylviteMatchVeilPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.sylviteMatchVeilPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = SylviteMatchVeilPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> SylviteMatchVeilSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(SylviteMatchVeilSettings.self, from: data) else {
            return SylviteMatchVeilSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: SylviteMatchVeilSettings) -> Result<Void, SylviteMatchVeilError> {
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
