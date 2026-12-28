import Foundation

public enum HornblendeMatchVeilStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case soft
    case veil
    case slate
}

public enum HornblendeMatchVeilError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct HornblendeMatchVeilSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.50
    public static let minDurationSeconds: Double = 0.1
    public static let maxDurationSeconds: Double = 2.3

    public static let defaultVeilWidth: Double = 4.0
    public static let minVeilWidth: Double = 0.5
    public static let maxVeilWidth: Double = 16.0

    public static let defaultOpacity: Double = 0.80
    public static let minOpacity: Double = 0.14
    public static let maxOpacity: Double = 1.0

    public static let defaultMinComboCount: Int = 2
    public static let minAllowedComboCount: Int = 1
    public static let maxAllowedComboCount: Int = 24

    public var isEnabled: Bool
    public var style: HornblendeMatchVeilStyle
    public var durationSeconds: Double
    public var veilWidth: Double
    public var opacity: Double
    public var minComboCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: HornblendeMatchVeilStyle = .soft,
        durationSeconds: Double = Self.defaultDurationSeconds,
        veilWidth: Double = Self.defaultVeilWidth,
        opacity: Double = Self.defaultOpacity,
        minComboCount: Int = Self.defaultMinComboCount,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.veilWidth = Self.clampVeilWidth(veilWidth)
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

    public static func clampVeilWidth(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxVeilWidth }
            if value == -.infinity { return minVeilWidth }
            return defaultVeilWidth
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minVeilWidth), maxVeilWidth)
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

    public func normalized() -> HornblendeMatchVeilSettings {
        HornblendeMatchVeilSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            veilWidth: veilWidth,
            opacity: opacity,
            minComboCount: minComboCount,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedVeil(
        comboCount: Int,
        scaleMultiplier: Double,
        isReduceMotionEnabled: Bool
    ) -> HornblendeMatchVeilPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, comboCount >= clamped.minComboCount else {
            return HornblendeMatchVeilPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                veilWidth: 0.0,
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

        let resolvedDimension = Self.clampVeilWidth(clamped.veilWidth * safeMultiplier)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return HornblendeMatchVeilPlan(
                isVisible: true,
                style: .soft,
                durationSeconds: 0.0,
                veilWidth: clamped.veilWidth,
                opacity: clamped.opacity
            )
        }

        return HornblendeMatchVeilPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            veilWidth: resolvedDimension,
            opacity: clamped.opacity
        )
    }
}

public struct HornblendeMatchVeilPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: HornblendeMatchVeilStyle
    public let durationSeconds: Double
    public let veilWidth: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: HornblendeMatchVeilStyle,
        durationSeconds: Double,
        veilWidth: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.veilWidth = veilWidth == 0.0 ? 0.0 : veilWidth
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class HornblendeMatchVeilPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.hornblendeMatchVeilPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = HornblendeMatchVeilPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> HornblendeMatchVeilSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(HornblendeMatchVeilSettings.self, from: data) else {
            return HornblendeMatchVeilSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: HornblendeMatchVeilSettings) -> Result<Void, HornblendeMatchVeilError> {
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
