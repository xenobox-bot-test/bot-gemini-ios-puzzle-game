import Foundation

public enum StephaniteMatchFlareStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case subtle
    case spark
    case burst
}

public enum StephaniteMatchFlareError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct StephaniteMatchFlareSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.62
    public static let minDurationSeconds: Double = 0.1
    public static let maxDurationSeconds: Double = 2.6

    public static let defaultFlareSpan: Double = 8.5
    public static let minFlareSpan: Double = 1.5
    public static let maxFlareSpan: Double = 28.0

    public static let defaultOpacity: Double = 0.88
    public static let minOpacity: Double = 0.15
    public static let maxOpacity: Double = 1.0

    public static let defaultMinComboCount: Int = 2
    public static let minAllowedComboCount: Int = 1
    public static let maxAllowedComboCount: Int = 20

    public var isEnabled: Bool
    public var style: StephaniteMatchFlareStyle
    public var durationSeconds: Double
    public var flareSpan: Double
    public var opacity: Double
    public var minComboCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: StephaniteMatchFlareStyle = .subtle,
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

    public func normalized() -> StephaniteMatchFlareSettings {
        StephaniteMatchFlareSettings(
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
    ) -> StephaniteMatchFlarePlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, comboCount >= clamped.minComboCount else {
            return StephaniteMatchFlarePlan(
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
            return StephaniteMatchFlarePlan(
                isVisible: true,
                style: .subtle,
                durationSeconds: 0.0,
                flareSpan: clamped.flareSpan,
                opacity: clamped.opacity
            )
        }

        return StephaniteMatchFlarePlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            flareSpan: resolvedSpan,
            opacity: clamped.opacity
        )
    }
}

public struct StephaniteMatchFlarePlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: StephaniteMatchFlareStyle
    public let durationSeconds: Double
    public let flareSpan: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: StephaniteMatchFlareStyle,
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

public final class StephaniteMatchFlarePreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.stephaniteMatchFlarePreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = StephaniteMatchFlarePreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> StephaniteMatchFlareSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(StephaniteMatchFlareSettings.self, from: data) else {
            return StephaniteMatchFlareSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: StephaniteMatchFlareSettings) -> Result<Void, StephaniteMatchFlareError> {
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
