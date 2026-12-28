import Foundation

public enum PsilomelaneBoardMistStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case calm
    case mist
    case graphite
}

public enum PsilomelaneBoardMistError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct PsilomelaneBoardMistSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.48
    public static let minDurationSeconds: Double = 0.1
    public static let maxDurationSeconds: Double = 2.2

    public static let defaultMistRadius: Double = 3.8
    public static let minMistRadius: Double = 0.5
    public static let maxMistRadius: Double = 16.0

    public static let defaultOpacity: Double = 0.78
    public static let minOpacity: Double = 0.12
    public static let maxOpacity: Double = 1.0

    public static let defaultMinComboCount: Int = 2
    public static let minAllowedComboCount: Int = 1
    public static let maxAllowedComboCount: Int = 24

    public var isEnabled: Bool
    public var style: PsilomelaneBoardMistStyle
    public var durationSeconds: Double
    public var mistRadius: Double
    public var opacity: Double
    public var minComboCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: PsilomelaneBoardMistStyle = .calm,
        durationSeconds: Double = Self.defaultDurationSeconds,
        mistRadius: Double = Self.defaultMistRadius,
        opacity: Double = Self.defaultOpacity,
        minComboCount: Int = Self.defaultMinComboCount,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.mistRadius = Self.clampMistRadius(mistRadius)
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

    public static func clampMistRadius(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxMistRadius }
            if value == -.infinity { return minMistRadius }
            return defaultMistRadius
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minMistRadius), maxMistRadius)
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

    public func normalized() -> PsilomelaneBoardMistSettings {
        PsilomelaneBoardMistSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            mistRadius: mistRadius,
            opacity: opacity,
            minComboCount: minComboCount,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedMist(
        comboCount: Int,
        scaleMultiplier: Double,
        isReduceMotionEnabled: Bool
    ) -> PsilomelaneBoardMistPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, comboCount >= clamped.minComboCount else {
            return PsilomelaneBoardMistPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                mistRadius: 0.0,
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

        let resolvedDimension = Self.clampMistRadius(clamped.mistRadius * safeMultiplier)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return PsilomelaneBoardMistPlan(
                isVisible: true,
                style: .calm,
                durationSeconds: 0.0,
                mistRadius: clamped.mistRadius,
                opacity: clamped.opacity
            )
        }

        return PsilomelaneBoardMistPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            mistRadius: resolvedDimension,
            opacity: clamped.opacity
        )
    }
}

public struct PsilomelaneBoardMistPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: PsilomelaneBoardMistStyle
    public let durationSeconds: Double
    public let mistRadius: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: PsilomelaneBoardMistStyle,
        durationSeconds: Double,
        mistRadius: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.mistRadius = mistRadius == 0.0 ? 0.0 : mistRadius
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class PsilomelaneBoardMistPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.psilomelaneBoardMistPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = PsilomelaneBoardMistPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> PsilomelaneBoardMistSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(PsilomelaneBoardMistSettings.self, from: data) else {
            return PsilomelaneBoardMistSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: PsilomelaneBoardMistSettings) -> Result<Void, PsilomelaneBoardMistError> {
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
