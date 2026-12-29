import Foundation

public enum BerauniteTileGlossStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case mild
    case gloss
    case ochre
}

public enum BerauniteTileGlossError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct BerauniteTileGlossSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.48
    public static let minDurationSeconds: Double = 0.1
    public static let maxDurationSeconds: Double = 2.3

    public static let defaultGlossWidth: Double = 3.9
    public static let minGlossWidth: Double = 0.4
    public static let maxGlossWidth: Double = 16.0

    public static let defaultOpacity: Double = 0.84
    public static let minOpacity: Double = 0.15
    public static let maxOpacity: Double = 1.0

    public static let defaultMinComboCount: Int = 3
    public static let minAllowedComboCount: Int = 1
    public static let maxAllowedComboCount: Int = 21

    public var isEnabled: Bool
    public var style: BerauniteTileGlossStyle
    public var durationSeconds: Double
    public var glossWidth: Double
    public var opacity: Double
    public var minComboCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: BerauniteTileGlossStyle = .mild,
        durationSeconds: Double = Self.defaultDurationSeconds,
        glossWidth: Double = Self.defaultGlossWidth,
        opacity: Double = Self.defaultOpacity,
        minComboCount: Int = Self.defaultMinComboCount,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.glossWidth = Self.clampGlossWidth(glossWidth)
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

    public static func clampGlossWidth(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxGlossWidth }
            if value == -.infinity { return minGlossWidth }
            return defaultGlossWidth
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minGlossWidth), maxGlossWidth)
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

    public func normalized() -> BerauniteTileGlossSettings {
        BerauniteTileGlossSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            glossWidth: glossWidth,
            opacity: opacity,
            minComboCount: minComboCount,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedGloss(
        comboCount: Int,
        scaleMultiplier: Double,
        isReduceMotionEnabled: Bool
    ) -> BerauniteTileGlossPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, comboCount >= clamped.minComboCount else {
            return BerauniteTileGlossPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                glossWidth: 0.0,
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

        let resolvedDimension = Self.clampGlossWidth(clamped.glossWidth * safeMultiplier)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return BerauniteTileGlossPlan(
                isVisible: true,
                style: .mild,
                durationSeconds: 0.0,
                glossWidth: clamped.glossWidth,
                opacity: clamped.opacity
            )
        }

        return BerauniteTileGlossPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            glossWidth: resolvedDimension,
            opacity: clamped.opacity
        )
    }
}

public struct BerauniteTileGlossPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: BerauniteTileGlossStyle
    public let durationSeconds: Double
    public let glossWidth: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: BerauniteTileGlossStyle,
        durationSeconds: Double,
        glossWidth: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.glossWidth = glossWidth == 0.0 ? 0.0 : glossWidth
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class BerauniteTileGlossPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.berauniteTileGlossPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = BerauniteTileGlossPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> BerauniteTileGlossSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(BerauniteTileGlossSettings.self, from: data) else {
            return BerauniteTileGlossSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: BerauniteTileGlossSettings) -> Result<Void, BerauniteTileGlossError> {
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
