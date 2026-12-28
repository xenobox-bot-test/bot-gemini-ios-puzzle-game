import Foundation

public enum SamsoniteComboFlashStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case dim
    case bright
    case peak
}

public enum SamsoniteComboFlashError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct SamsoniteComboFlashSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.62
    public static let minDurationSeconds: Double = 0.12
    public static let maxDurationSeconds: Double = 2.6

    public static let defaultFlashSpread: Double = 2.9
    public static let minFlashSpread: Double = 0.5
    public static let maxFlashSpread: Double = 11.5

    public static let defaultOpacity: Double = 0.86
    public static let minOpacity: Double = 0.15
    public static let maxOpacity: Double = 1.0

    public static let defaultMinComboCount: Int = 3
    public static let minAllowedComboCount: Int = 1
    public static let maxAllowedComboCount: Int = 30

    public var isEnabled: Bool
    public var style: SamsoniteComboFlashStyle
    public var durationSeconds: Double
    public var flashSpread: Double
    public var opacity: Double
    public var minComboCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: SamsoniteComboFlashStyle = .dim,
        durationSeconds: Double = Self.defaultDurationSeconds,
        flashSpread: Double = Self.defaultFlashSpread,
        opacity: Double = Self.defaultOpacity,
        minComboCount: Int = Self.defaultMinComboCount,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.flashSpread = Self.clampFlashSpread(flashSpread)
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

    public static func clampFlashSpread(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxFlashSpread }
            if value == -.infinity { return minFlashSpread }
            return defaultFlashSpread
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minFlashSpread), maxFlashSpread)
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

    public func normalized() -> SamsoniteComboFlashSettings {
        SamsoniteComboFlashSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            flashSpread: flashSpread,
            opacity: opacity,
            minComboCount: minComboCount,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedFlash(
        comboCount: Int,
        scaleMultiplier: Double,
        isReduceMotionEnabled: Bool
    ) -> SamsoniteComboFlashPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, comboCount >= clamped.minComboCount else {
            return SamsoniteComboFlashPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                flashSpread: 0.0,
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

        let resolvedWidth = Self.clampFlashSpread(clamped.flashSpread * safeMultiplier)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return SamsoniteComboFlashPlan(
                isVisible: true,
                style: .dim,
                durationSeconds: 0.0,
                flashSpread: clamped.flashSpread,
                opacity: clamped.opacity
            )
        }

        return SamsoniteComboFlashPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            flashSpread: resolvedWidth,
            opacity: clamped.opacity
        )
    }
}

public struct SamsoniteComboFlashPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: SamsoniteComboFlashStyle
    public let durationSeconds: Double
    public let flashSpread: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: SamsoniteComboFlashStyle,
        durationSeconds: Double,
        flashSpread: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.flashSpread = flashSpread == 0.0 ? 0.0 : flashSpread
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class SamsoniteComboFlashPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.samsoniteComboFlashPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = SamsoniteComboFlashPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> SamsoniteComboFlashSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(SamsoniteComboFlashSettings.self, from: data) else {
            return SamsoniteComboFlashSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: SamsoniteComboFlashSettings) -> Result<Void, SamsoniteComboFlashError> {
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
