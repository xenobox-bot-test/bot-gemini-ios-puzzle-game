import Foundation

public enum ZinnwalditeMatchFlareStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case warm
    case flare
    case bronze
}

public enum ZinnwalditeMatchFlareError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct ZinnwalditeMatchFlareSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.51
    public static let minDurationSeconds: Double = 0.1
    public static let maxDurationSeconds: Double = 2.4

    public static let defaultFlareSpread: Double = 4.1
    public static let minFlareSpread: Double = 0.5
    public static let maxFlareSpread: Double = 17.5

    public static let defaultOpacity: Double = 0.85
    public static let minOpacity: Double = 0.16
    public static let maxOpacity: Double = 1.0

    public static let defaultMinComboCount: Int = 3
    public static let minAllowedComboCount: Int = 1
    public static let maxAllowedComboCount: Int = 22

    public var isEnabled: Bool
    public var style: ZinnwalditeMatchFlareStyle
    public var durationSeconds: Double
    public var flareSpread: Double
    public var opacity: Double
    public var minComboCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: ZinnwalditeMatchFlareStyle = .warm,
        durationSeconds: Double = Self.defaultDurationSeconds,
        flareSpread: Double = Self.defaultFlareSpread,
        opacity: Double = Self.defaultOpacity,
        minComboCount: Int = Self.defaultMinComboCount,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.flareSpread = Self.clampFlareSpread(flareSpread)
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

    public static func clampFlareSpread(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxFlareSpread }
            if value == -.infinity { return minFlareSpread }
            return defaultFlareSpread
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minFlareSpread), maxFlareSpread)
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

    public func normalized() -> ZinnwalditeMatchFlareSettings {
        ZinnwalditeMatchFlareSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            flareSpread: flareSpread,
            opacity: opacity,
            minComboCount: minComboCount,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedFlare(
        comboCount: Int,
        scaleMultiplier: Double,
        isReduceMotionEnabled: Bool
    ) -> ZinnwalditeMatchFlarePlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, comboCount >= clamped.minComboCount else {
            return ZinnwalditeMatchFlarePlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                flareSpread: 0.0,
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

        let resolvedDimension = Self.clampFlareSpread(clamped.flareSpread * safeMultiplier)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return ZinnwalditeMatchFlarePlan(
                isVisible: true,
                style: .warm,
                durationSeconds: 0.0,
                flareSpread: clamped.flareSpread,
                opacity: clamped.opacity
            )
        }

        return ZinnwalditeMatchFlarePlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            flareSpread: resolvedDimension,
            opacity: clamped.opacity
        )
    }
}

public struct ZinnwalditeMatchFlarePlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: ZinnwalditeMatchFlareStyle
    public let durationSeconds: Double
    public let flareSpread: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: ZinnwalditeMatchFlareStyle,
        durationSeconds: Double,
        flareSpread: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.flareSpread = flareSpread == 0.0 ? 0.0 : flareSpread
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class ZinnwalditeMatchFlarePreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.zinnwalditeMatchFlarePreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = ZinnwalditeMatchFlarePreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> ZinnwalditeMatchFlareSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(ZinnwalditeMatchFlareSettings.self, from: data) else {
            return ZinnwalditeMatchFlareSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: ZinnwalditeMatchFlareSettings) -> Result<Void, ZinnwalditeMatchFlareError> {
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
