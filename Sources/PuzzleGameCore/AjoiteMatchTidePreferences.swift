import Foundation

public enum AjoiteMatchTideStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case calm
    case tide
    case crest
}

public enum AjoiteMatchTideError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct AjoiteMatchTideSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.64
    public static let minDurationSeconds: Double = 0.1
    public static let maxDurationSeconds: Double = 2.7

    public static let defaultTideReach: Double = 8.0
    public static let minTideReach: Double = 1.2
    public static let maxTideReach: Double = 28.0

    public static let defaultOpacity: Double = 0.82
    public static let minOpacity: Double = 0.14
    public static let maxOpacity: Double = 1.0

    public static let defaultMinComboCount: Int = 2
    public static let minAllowedComboCount: Int = 1
    public static let maxAllowedComboCount: Int = 24

    public var isEnabled: Bool
    public var style: AjoiteMatchTideStyle
    public var durationSeconds: Double
    public var tideReach: Double
    public var opacity: Double
    public var minComboCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: AjoiteMatchTideStyle = .calm,
        durationSeconds: Double = Self.defaultDurationSeconds,
        tideReach: Double = Self.defaultTideReach,
        opacity: Double = Self.defaultOpacity,
        minComboCount: Int = Self.defaultMinComboCount,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.tideReach = Self.clampTideReach(tideReach)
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

    public static func clampTideReach(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxTideReach }
            if value == -.infinity { return minTideReach }
            return defaultTideReach
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minTideReach), maxTideReach)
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

    public func normalized() -> AjoiteMatchTideSettings {
        AjoiteMatchTideSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            tideReach: tideReach,
            opacity: opacity,
            minComboCount: minComboCount,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedTide(
        comboCount: Int,
        scaleMultiplier: Double,
        isReduceMotionEnabled: Bool
    ) -> AjoiteMatchTidePlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, comboCount >= clamped.minComboCount else {
            return AjoiteMatchTidePlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                tideReach: 0.0,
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

        let resolvedReach = Self.clampTideReach(clamped.tideReach * safeMultiplier)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return AjoiteMatchTidePlan(
                isVisible: true,
                style: .calm,
                durationSeconds: 0.0,
                tideReach: clamped.tideReach,
                opacity: clamped.opacity
            )
        }

        return AjoiteMatchTidePlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            tideReach: resolvedReach,
            opacity: clamped.opacity
        )
    }
}

public struct AjoiteMatchTidePlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: AjoiteMatchTideStyle
    public let durationSeconds: Double
    public let tideReach: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: AjoiteMatchTideStyle,
        durationSeconds: Double,
        tideReach: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.tideReach = tideReach == 0.0 ? 0.0 : tideReach
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class AjoiteMatchTidePreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.ajoiteMatchTidePreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = AjoiteMatchTidePreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> AjoiteMatchTideSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(AjoiteMatchTideSettings.self, from: data) else {
            return AjoiteMatchTideSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: AjoiteMatchTideSettings) -> Result<Void, AjoiteMatchTideError> {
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
