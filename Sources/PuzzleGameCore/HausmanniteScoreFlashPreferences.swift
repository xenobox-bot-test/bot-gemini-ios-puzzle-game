import Foundation

public enum HausmanniteScoreFlashStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case subtle
    case pulse
    case burst
}

public enum HausmanniteScoreFlashError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct HausmanniteScoreFlashSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.56
    public static let minDurationSeconds: Double = 0.1
    public static let maxDurationSeconds: Double = 2.6

    public static let defaultFlashIntensity: Double = 0.5
    public static let minFlashIntensity: Double = 0.05
    public static let maxFlashIntensity: Double = 1.0

    public static let defaultOpacity: Double = 0.78
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinScoreDelta: Int = 50
    public static let minAllowedScoreDelta: Int = 10
    public static let maxAllowedScoreDelta: Int = 5000

    public var isEnabled: Bool
    public var style: HausmanniteScoreFlashStyle
    public var durationSeconds: Double
    public var flashIntensity: Double
    public var opacity: Double
    public var minScoreDelta: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: HausmanniteScoreFlashStyle = .subtle,
        durationSeconds: Double = Self.defaultDurationSeconds,
        flashIntensity: Double = Self.defaultFlashIntensity,
        opacity: Double = Self.defaultOpacity,
        minScoreDelta: Int = Self.defaultMinScoreDelta,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.flashIntensity = Self.clampFlashIntensity(flashIntensity)
        self.opacity = Self.clampOpacity(opacity)
        self.minScoreDelta = Self.clampMinScoreDelta(minScoreDelta)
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

    public static func clampFlashIntensity(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxFlashIntensity }
            if value == -.infinity { return minFlashIntensity }
            return defaultFlashIntensity
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minFlashIntensity), maxFlashIntensity)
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

    public static func clampMinScoreDelta(_ value: Int) -> Int {
        min(max(value, minAllowedScoreDelta), maxAllowedScoreDelta)
    }

    public func normalized() -> HausmanniteScoreFlashSettings {
        HausmanniteScoreFlashSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            flashIntensity: flashIntensity,
            opacity: opacity,
            minScoreDelta: minScoreDelta,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedFlash(
        scoreDelta: Int,
        scaleMultiplier: Double,
        isReduceMotionEnabled: Bool
    ) -> HausmanniteScoreFlashPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, scoreDelta >= clamped.minScoreDelta else {
            return HausmanniteScoreFlashPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                flashIntensity: 0.0,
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

        let resolvedIntensity = Self.clampFlashIntensity(clamped.flashIntensity * safeMultiplier)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return HausmanniteScoreFlashPlan(
                isVisible: true,
                style: .subtle,
                durationSeconds: 0.0,
                flashIntensity: clamped.flashIntensity,
                opacity: clamped.opacity
            )
        }

        return HausmanniteScoreFlashPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            flashIntensity: resolvedIntensity,
            opacity: clamped.opacity
        )
    }
}

public struct HausmanniteScoreFlashPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: HausmanniteScoreFlashStyle
    public let durationSeconds: Double
    public let flashIntensity: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: HausmanniteScoreFlashStyle,
        durationSeconds: Double,
        flashIntensity: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.flashIntensity = flashIntensity == 0.0 ? 0.0 : flashIntensity
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class HausmanniteScoreFlashPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.hausmanniteScoreFlashPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = HausmanniteScoreFlashPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> HausmanniteScoreFlashSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(HausmanniteScoreFlashSettings.self, from: data) else {
            return HausmanniteScoreFlashSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: HausmanniteScoreFlashSettings) -> Result<Void, HausmanniteScoreFlashError> {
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
