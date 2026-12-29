import Foundation

public enum BaveniteScoreHaloStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case soft
    case halo
    case quartz
}

public enum BaveniteScoreHaloError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct BaveniteScoreHaloSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.52
    public static let minDurationSeconds: Double = 0.1
    public static let maxDurationSeconds: Double = 2.5

    public static let defaultHaloRadius: Double = 4.2
    public static let minHaloRadius: Double = 0.5
    public static let maxHaloRadius: Double = 18.0

    public static let defaultOpacity: Double = 0.86
    public static let minOpacity: Double = 0.16
    public static let maxOpacity: Double = 1.0

    public static let defaultMinComboCount: Int = 2
    public static let minAllowedComboCount: Int = 1
    public static let maxAllowedComboCount: Int = 23

    public var isEnabled: Bool
    public var style: BaveniteScoreHaloStyle
    public var durationSeconds: Double
    public var haloRadius: Double
    public var opacity: Double
    public var minComboCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: BaveniteScoreHaloStyle = .soft,
        durationSeconds: Double = Self.defaultDurationSeconds,
        haloRadius: Double = Self.defaultHaloRadius,
        opacity: Double = Self.defaultOpacity,
        minComboCount: Int = Self.defaultMinComboCount,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.haloRadius = Self.clampHaloRadius(haloRadius)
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

    public static func clampHaloRadius(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxHaloRadius }
            if value == -.infinity { return minHaloRadius }
            return defaultHaloRadius
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minHaloRadius), maxHaloRadius)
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

    public func normalized() -> BaveniteScoreHaloSettings {
        BaveniteScoreHaloSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            haloRadius: haloRadius,
            opacity: opacity,
            minComboCount: minComboCount,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedHalo(
        comboCount: Int,
        scaleMultiplier: Double,
        isReduceMotionEnabled: Bool
    ) -> BaveniteScoreHaloPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, comboCount >= clamped.minComboCount else {
            return BaveniteScoreHaloPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                haloRadius: 0.0,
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

        let resolvedDimension = Self.clampHaloRadius(clamped.haloRadius * safeMultiplier)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return BaveniteScoreHaloPlan(
                isVisible: true,
                style: .soft,
                durationSeconds: 0.0,
                haloRadius: clamped.haloRadius,
                opacity: clamped.opacity
            )
        }

        return BaveniteScoreHaloPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            haloRadius: resolvedDimension,
            opacity: clamped.opacity
        )
    }
}

public struct BaveniteScoreHaloPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: BaveniteScoreHaloStyle
    public let durationSeconds: Double
    public let haloRadius: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: BaveniteScoreHaloStyle,
        durationSeconds: Double,
        haloRadius: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.haloRadius = haloRadius == 0.0 ? 0.0 : haloRadius
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class BaveniteScoreHaloPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.baveniteScoreHaloPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = BaveniteScoreHaloPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> BaveniteScoreHaloSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(BaveniteScoreHaloSettings.self, from: data) else {
            return BaveniteScoreHaloSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: BaveniteScoreHaloSettings) -> Result<Void, BaveniteScoreHaloError> {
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
