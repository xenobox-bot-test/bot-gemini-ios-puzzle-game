import Foundation

public enum BrochantiteHintFlareStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case calm
    case flare
    case beacon
}

public enum BrochantiteHintFlareError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct BrochantiteHintFlareSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.54
    public static let minDurationSeconds: Double = 0.1
    public static let maxDurationSeconds: Double = 2.5

    public static let defaultFlareSpan: Double = 4.2
    public static let minFlareSpan: Double = 0.6
    public static let maxFlareSpan: Double = 18.0

    public static let defaultOpacity: Double = 0.8
    public static let minOpacity: Double = 0.14
    public static let maxOpacity: Double = 1.0

    public static let defaultMinComboCount: Int = 2
    public static let minAllowedComboCount: Int = 1
    public static let maxAllowedComboCount: Int = 24

    public var isEnabled: Bool
    public var style: BrochantiteHintFlareStyle
    public var durationSeconds: Double
    public var flareSpan: Double
    public var opacity: Double
    public var minComboCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: BrochantiteHintFlareStyle = .calm,
        durationSeconds: Double = Self.defaultDurationSeconds,
        flareSpan: Double = Self.defaultFlareSpan,
        opacity: Double = Self.defaultOpacity,
        minComboCount: Int = Self.defaultMinComboCount,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.flareSpan = Self.clampFlareSpan(flareSpan)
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

    public static func clampFlareSpan(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxFlareSpan }
            if value == -.infinity { return minFlareSpan }
            return defaultFlareSpan
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minFlareSpan), maxFlareSpan)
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

    public func normalized() -> BrochantiteHintFlareSettings {
        BrochantiteHintFlareSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            flareSpan: flareSpan,
            opacity: opacity,
            minComboCount: minComboCount,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedFlare(
        comboCount: Int,
        scaleMultiplier: Double,
        isReduceMotionEnabled: Bool
    ) -> BrochantiteHintFlarePlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, comboCount >= clamped.minComboCount else {
            return BrochantiteHintFlarePlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                flareSpan: 0.0,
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

        let resolvedSpan = Self.clampFlareSpan(clamped.flareSpan * safeMultiplier)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return BrochantiteHintFlarePlan(
                isVisible: true,
                style: .calm,
                durationSeconds: 0.0,
                flareSpan: clamped.flareSpan,
                opacity: clamped.opacity
            )
        }

        return BrochantiteHintFlarePlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            flareSpan: resolvedSpan,
            opacity: clamped.opacity
        )
    }
}

public struct BrochantiteHintFlarePlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: BrochantiteHintFlareStyle
    public let durationSeconds: Double
    public let flareSpan: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: BrochantiteHintFlareStyle,
        durationSeconds: Double,
        flareSpan: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.flareSpan = flareSpan == 0.0 ? 0.0 : flareSpan
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class BrochantiteHintFlarePreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.brochantiteHintFlarePreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = BrochantiteHintFlarePreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> BrochantiteHintFlareSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(BrochantiteHintFlareSettings.self, from: data) else {
            return BrochantiteHintFlareSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: BrochantiteHintFlareSettings) -> Result<Void, BrochantiteHintFlareError> {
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
