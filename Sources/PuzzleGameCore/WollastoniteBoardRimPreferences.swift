import Foundation

public enum WollastoniteBoardRimStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case calm
    case rim
    case chalk
}

public enum WollastoniteBoardRimError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct WollastoniteBoardRimSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.5
    public static let minDurationSeconds: Double = 0.1
    public static let maxDurationSeconds: Double = 2.4

    public static let defaultRimWidth: Double = 3.9
    public static let minRimWidth: Double = 0.4
    public static let maxRimWidth: Double = 16.0

    public static let defaultOpacity: Double = 0.85
    public static let minOpacity: Double = 0.16
    public static let maxOpacity: Double = 1.0

    public static let defaultMinComboCount: Int = 2
    public static let minAllowedComboCount: Int = 1
    public static let maxAllowedComboCount: Int = 24

    public var isEnabled: Bool
    public var style: WollastoniteBoardRimStyle
    public var durationSeconds: Double
    public var rimWidth: Double
    public var opacity: Double
    public var minComboCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: WollastoniteBoardRimStyle = .calm,
        durationSeconds: Double = Self.defaultDurationSeconds,
        rimWidth: Double = Self.defaultRimWidth,
        opacity: Double = Self.defaultOpacity,
        minComboCount: Int = Self.defaultMinComboCount,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.rimWidth = Self.clampRimWidth(rimWidth)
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

    public static func clampRimWidth(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxRimWidth }
            if value == -.infinity { return minRimWidth }
            return defaultRimWidth
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minRimWidth), maxRimWidth)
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

    public func normalized() -> WollastoniteBoardRimSettings {
        WollastoniteBoardRimSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            rimWidth: rimWidth,
            opacity: opacity,
            minComboCount: minComboCount,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedRim(
        comboCount: Int,
        scaleMultiplier: Double,
        isReduceMotionEnabled: Bool
    ) -> WollastoniteBoardRimPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, comboCount >= clamped.minComboCount else {
            return WollastoniteBoardRimPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                rimWidth: 0.0,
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

        let resolvedDimension = Self.clampRimWidth(clamped.rimWidth * safeMultiplier)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return WollastoniteBoardRimPlan(
                isVisible: true,
                style: .calm,
                durationSeconds: 0.0,
                rimWidth: clamped.rimWidth,
                opacity: clamped.opacity
            )
        }

        return WollastoniteBoardRimPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            rimWidth: resolvedDimension,
            opacity: clamped.opacity
        )
    }
}

public struct WollastoniteBoardRimPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: WollastoniteBoardRimStyle
    public let durationSeconds: Double
    public let rimWidth: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: WollastoniteBoardRimStyle,
        durationSeconds: Double,
        rimWidth: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.rimWidth = rimWidth == 0.0 ? 0.0 : rimWidth
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class WollastoniteBoardRimPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.wollastoniteBoardRimPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = WollastoniteBoardRimPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> WollastoniteBoardRimSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(WollastoniteBoardRimSettings.self, from: data) else {
            return WollastoniteBoardRimSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: WollastoniteBoardRimSettings) -> Result<Void, WollastoniteBoardRimError> {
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
