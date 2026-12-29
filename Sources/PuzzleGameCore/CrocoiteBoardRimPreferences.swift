import Foundation

public enum CrocoiteBoardRimStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case thin
    case rim
    case amber
}

public enum CrocoiteBoardRimError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct CrocoiteBoardRimSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.51
    public static let minDurationSeconds: Double = 0.1
    public static let maxDurationSeconds: Double = 2.4

    public static let defaultRimSpread: Double = 4.2
    public static let minRimSpread: Double = 0.5
    public static let maxRimSpread: Double = 17.5

    public static let defaultOpacity: Double = 0.85
    public static let minOpacity: Double = 0.16
    public static let maxOpacity: Double = 1.0

    public static let defaultMinComboCount: Int = 2
    public static let minAllowedComboCount: Int = 1
    public static let maxAllowedComboCount: Int = 22

    public var isEnabled: Bool
    public var style: CrocoiteBoardRimStyle
    public var durationSeconds: Double
    public var rimSpread: Double
    public var opacity: Double
    public var minComboCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: CrocoiteBoardRimStyle = .thin,
        durationSeconds: Double = Self.defaultDurationSeconds,
        rimSpread: Double = Self.defaultRimSpread,
        opacity: Double = Self.defaultOpacity,
        minComboCount: Int = Self.defaultMinComboCount,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.rimSpread = Self.clampRimSpread(rimSpread)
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

    public static func clampRimSpread(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxRimSpread }
            if value == -.infinity { return minRimSpread }
            return defaultRimSpread
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minRimSpread), maxRimSpread)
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

    public func normalized() -> CrocoiteBoardRimSettings {
        CrocoiteBoardRimSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            rimSpread: rimSpread,
            opacity: opacity,
            minComboCount: minComboCount,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedRim(
        comboCount: Int,
        scaleMultiplier: Double,
        isReduceMotionEnabled: Bool
    ) -> CrocoiteBoardRimPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, comboCount >= clamped.minComboCount else {
            return CrocoiteBoardRimPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                rimSpread: 0.0,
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

        let resolvedDimension = Self.clampRimSpread(clamped.rimSpread * safeMultiplier)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return CrocoiteBoardRimPlan(
                isVisible: true,
                style: .thin,
                durationSeconds: 0.0,
                rimSpread: clamped.rimSpread,
                opacity: clamped.opacity
            )
        }

        return CrocoiteBoardRimPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            rimSpread: resolvedDimension,
            opacity: clamped.opacity
        )
    }
}

public struct CrocoiteBoardRimPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: CrocoiteBoardRimStyle
    public let durationSeconds: Double
    public let rimSpread: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: CrocoiteBoardRimStyle,
        durationSeconds: Double,
        rimSpread: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.rimSpread = rimSpread == 0.0 ? 0.0 : rimSpread
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class CrocoiteBoardRimPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.crocoiteBoardRimPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = CrocoiteBoardRimPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> CrocoiteBoardRimSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(CrocoiteBoardRimSettings.self, from: data) else {
            return CrocoiteBoardRimSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: CrocoiteBoardRimSettings) -> Result<Void, CrocoiteBoardRimError> {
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
