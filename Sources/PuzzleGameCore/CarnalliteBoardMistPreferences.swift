import Foundation

public enum CarnalliteBoardMistStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case light
    case mist
    case dense
}

public enum CarnalliteBoardMistError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct CarnalliteBoardMistSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.58
    public static let minDurationSeconds: Double = 0.12
    public static let maxDurationSeconds: Double = 2.6

    public static let defaultMistSpread: Double = 4.6
    public static let minMistSpread: Double = 0.8
    public static let maxMistSpread: Double = 20.0

    public static let defaultOpacity: Double = 0.78
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinComboCount: Int = 2
    public static let minAllowedComboCount: Int = 1
    public static let maxAllowedComboCount: Int = 20

    public var isEnabled: Bool
    public var style: CarnalliteBoardMistStyle
    public var durationSeconds: Double
    public var mistSpread: Double
    public var opacity: Double
    public var minComboCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: CarnalliteBoardMistStyle = .light,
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

    public func normalized() -> CarnalliteBoardMistSettings {
        CarnalliteBoardMistSettings(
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
    ) -> CarnalliteBoardMistPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, comboCount >= clamped.minComboCount else {
            return CarnalliteBoardMistPlan(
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

        let resolvedSpread = Self.clampMistSpread(clamped.mistSpread * safeMultiplier)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return CarnalliteBoardMistPlan(
                isVisible: true,
                style: .light,
                durationSeconds: 0.0,
                mistSpread: clamped.mistSpread,
                opacity: clamped.opacity
            )
        }

        return CarnalliteBoardMistPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            mistSpread: resolvedSpread,
            opacity: clamped.opacity
        )
    }
}

public struct CarnalliteBoardMistPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: CarnalliteBoardMistStyle
    public let durationSeconds: Double
    public let mistSpread: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: CarnalliteBoardMistStyle,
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

public final class CarnalliteBoardMistPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.carnalliteBoardMistPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = CarnalliteBoardMistPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> CarnalliteBoardMistSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(CarnalliteBoardMistSettings.self, from: data) else {
            return CarnalliteBoardMistSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: CarnalliteBoardMistSettings) -> Result<Void, CarnalliteBoardMistError> {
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
