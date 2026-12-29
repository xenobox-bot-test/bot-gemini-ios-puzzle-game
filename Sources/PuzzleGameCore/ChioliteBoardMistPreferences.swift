import Foundation

public enum ChioliteBoardMistStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case calm
    case mist
    case frost
}

public enum ChioliteBoardMistError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct ChioliteBoardMistSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.58
    public static let minDurationSeconds: Double = 0.1
    public static let maxDurationSeconds: Double = 2.8

    public static let defaultMistSpread: Double = 4.6
    public static let minMistSpread: Double = 0.6
    public static let maxMistSpread: Double = 20.0

    public static let defaultOpacity: Double = 0.86
    public static let minOpacity: Double = 0.15
    public static let maxOpacity: Double = 1.0

    public static let defaultMinComboCount: Int = 2
    public static let minAllowedComboCount: Int = 1
    public static let maxAllowedComboCount: Int = 24

    public var isEnabled: Bool
    public var style: ChioliteBoardMistStyle
    public var durationSeconds: Double
    public var mistSpread: Double
    public var opacity: Double
    public var minComboCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: ChioliteBoardMistStyle = .calm,
        durationSeconds: Double = Self.defaultDurationSeconds,
        mistSpread: Double = Self.defaultMistSpread,
        opacity: Double = Self.defaultOpacity,
        minComboCount: Int = Self.defaultMinComboCount,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.mistSpread = Self.clampMistSpread(mistSpread)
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

    public static func clampMistSpread(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxMistSpread }
            if value == -.infinity { return minMistSpread }
            return defaultMistSpread
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minMistSpread), maxMistSpread)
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

    public func normalized() -> ChioliteBoardMistSettings {
        ChioliteBoardMistSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            mistSpread: mistSpread,
            opacity: opacity,
            minComboCount: minComboCount,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedMist(
        comboCount: Int,
        scaleMultiplier: Double,
        isReduceMotionEnabled: Bool
    ) -> ChioliteBoardMistPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, comboCount >= clamped.minComboCount else {
            return ChioliteBoardMistPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                mistSpread: 0.0,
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

        let resolvedDimension = Self.clampMistSpread(clamped.mistSpread * safeMultiplier)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return ChioliteBoardMistPlan(
                isVisible: true,
                style: .calm,
                durationSeconds: 0.0,
                mistSpread: clamped.mistSpread,
                opacity: clamped.opacity
            )
        }

        return ChioliteBoardMistPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            mistSpread: resolvedDimension,
            opacity: clamped.opacity
        )
    }
}

public struct ChioliteBoardMistPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: ChioliteBoardMistStyle
    public let durationSeconds: Double
    public let mistSpread: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: ChioliteBoardMistStyle,
        durationSeconds: Double,
        mistSpread: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.mistSpread = mistSpread == 0.0 ? 0.0 : mistSpread
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class ChioliteBoardMistPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.chioliteBoardMistPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = ChioliteBoardMistPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> ChioliteBoardMistSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(ChioliteBoardMistSettings.self, from: data) else {
            return ChioliteBoardMistSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: ChioliteBoardMistSettings) -> Result<Void, ChioliteBoardMistError> {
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
