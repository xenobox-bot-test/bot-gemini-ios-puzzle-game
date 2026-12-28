import Foundation

public enum AnnabergiteMatchAuraStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case soft
    case aura
    case radiant
}

public enum AnnabergiteMatchAuraError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct AnnabergiteMatchAuraSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.68
    public static let minDurationSeconds: Double = 0.14
    public static let maxDurationSeconds: Double = 3.1

    public static let defaultAuraSpan: Double = 8.0
    public static let minAuraSpan: Double = 1.5
    public static let maxAuraSpan: Double = 28.0

    public static let defaultOpacity: Double = 0.85
    public static let minOpacity: Double = 0.14
    public static let maxOpacity: Double = 1.0

    public static let defaultMinComboCount: Int = 3
    public static let minAllowedComboCount: Int = 1
    public static let maxAllowedComboCount: Int = 22

    public var isEnabled: Bool
    public var style: AnnabergiteMatchAuraStyle
    public var durationSeconds: Double
    public var auraSpan: Double
    public var opacity: Double
    public var minComboCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: AnnabergiteMatchAuraStyle = .soft,
        durationSeconds: Double = Self.defaultDurationSeconds,
        auraSpan: Double = Self.defaultAuraSpan,
        opacity: Double = Self.defaultOpacity,
        minComboCount: Int = Self.defaultMinComboCount,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.auraSpan = Self.clampAuraSpan(auraSpan)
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

    public static func clampAuraSpan(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxAuraSpan }
            if value == -.infinity { return minAuraSpan }
            return defaultAuraSpan
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minAuraSpan), maxAuraSpan)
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

    public func normalized() -> AnnabergiteMatchAuraSettings {
        AnnabergiteMatchAuraSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            auraSpan: auraSpan,
            opacity: opacity,
            minComboCount: minComboCount,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedAura(
        comboCount: Int,
        scaleMultiplier: Double,
        isReduceMotionEnabled: Bool
    ) -> AnnabergiteMatchAuraPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, comboCount >= clamped.minComboCount else {
            return AnnabergiteMatchAuraPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                auraSpan: 0.0,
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

        let resolvedSpan = Self.clampAuraSpan(clamped.auraSpan * safeMultiplier)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return AnnabergiteMatchAuraPlan(
                isVisible: true,
                style: .soft,
                durationSeconds: 0.0,
                auraSpan: clamped.auraSpan,
                opacity: clamped.opacity
            )
        }

        return AnnabergiteMatchAuraPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            auraSpan: resolvedSpan,
            opacity: clamped.opacity
        )
    }
}

public struct AnnabergiteMatchAuraPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: AnnabergiteMatchAuraStyle
    public let durationSeconds: Double
    public let auraSpan: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: AnnabergiteMatchAuraStyle,
        durationSeconds: Double,
        auraSpan: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.auraSpan = auraSpan == 0.0 ? 0.0 : auraSpan
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class AnnabergiteMatchAuraPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.annabergiteMatchAuraPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = AnnabergiteMatchAuraPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> AnnabergiteMatchAuraSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(AnnabergiteMatchAuraSettings.self, from: data) else {
            return AnnabergiteMatchAuraSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: AnnabergiteMatchAuraSettings) -> Result<Void, AnnabergiteMatchAuraError> {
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
