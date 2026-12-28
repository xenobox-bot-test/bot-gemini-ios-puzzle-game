import Foundation

public enum UllmanniteMatchBloomStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case soft
    case warm
    case full
}

public enum UllmanniteMatchBloomError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct UllmanniteMatchBloomSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.74
    public static let minDurationSeconds: Double = 0.15
    public static let maxDurationSeconds: Double = 3.2

    public static let defaultBloomSpread: Double = 3.0
    public static let minBloomSpread: Double = 0.6
    public static let maxBloomSpread: Double = 12.0

    public static let defaultOpacity: Double = 0.82
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinComboCount: Int = 2
    public static let minAllowedComboCount: Int = 1
    public static let maxAllowedComboCount: Int = 28

    public var isEnabled: Bool
    public var style: UllmanniteMatchBloomStyle
    public var durationSeconds: Double
    public var bloomSpread: Double
    public var opacity: Double
    public var minComboCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: UllmanniteMatchBloomStyle = .soft,
        durationSeconds: Double = Self.defaultDurationSeconds,
        bloomSpread: Double = Self.defaultBloomSpread,
        opacity: Double = Self.defaultOpacity,
        minComboCount: Int = Self.defaultMinComboCount,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.bloomSpread = Self.clampBloomSpread(bloomSpread)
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

    public static func clampBloomSpread(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxBloomSpread }
            if value == -.infinity { return minBloomSpread }
            return defaultBloomSpread
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minBloomSpread), maxBloomSpread)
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

    public func normalized() -> UllmanniteMatchBloomSettings {
        UllmanniteMatchBloomSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            bloomSpread: bloomSpread,
            opacity: opacity,
            minComboCount: minComboCount,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedBloom(
        comboCount: Int,
        scaleMultiplier: Double,
        isReduceMotionEnabled: Bool
    ) -> UllmanniteMatchBloomPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, comboCount >= clamped.minComboCount else {
            return UllmanniteMatchBloomPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                bloomSpread: 0.0,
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

        let resolvedWidth = Self.clampBloomSpread(clamped.bloomSpread * safeMultiplier)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return UllmanniteMatchBloomPlan(
                isVisible: true,
                style: .soft,
                durationSeconds: 0.0,
                bloomSpread: clamped.bloomSpread,
                opacity: clamped.opacity
            )
        }

        return UllmanniteMatchBloomPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            bloomSpread: resolvedWidth,
            opacity: clamped.opacity
        )
    }
}

public struct UllmanniteMatchBloomPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: UllmanniteMatchBloomStyle
    public let durationSeconds: Double
    public let bloomSpread: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: UllmanniteMatchBloomStyle,
        durationSeconds: Double,
        bloomSpread: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.bloomSpread = bloomSpread == 0.0 ? 0.0 : bloomSpread
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class UllmanniteMatchBloomPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.ullmanniteMatchBloomPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = UllmanniteMatchBloomPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> UllmanniteMatchBloomSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(UllmanniteMatchBloomSettings.self, from: data) else {
            return UllmanniteMatchBloomSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: UllmanniteMatchBloomSettings) -> Result<Void, UllmanniteMatchBloomError> {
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
