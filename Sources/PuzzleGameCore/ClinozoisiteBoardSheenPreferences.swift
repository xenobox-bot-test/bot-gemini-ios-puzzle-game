import Foundation

public enum ClinozoisiteBoardSheenStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case muted
    case sheen
    case olive
}

public enum ClinozoisiteBoardSheenError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct ClinozoisiteBoardSheenSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.59
    public static let minDurationSeconds: Double = 0.1
    public static let maxDurationSeconds: Double = 2.8

    public static let defaultSheenWidth: Double = 4.5
    public static let minSheenWidth: Double = 0.6
    public static let maxSheenWidth: Double = 19.0

    public static let defaultOpacity: Double = 0.87
    public static let minOpacity: Double = 0.16
    public static let maxOpacity: Double = 1.0

    public static let defaultMinComboCount: Int = 2
    public static let minAllowedComboCount: Int = 1
    public static let maxAllowedComboCount: Int = 25

    public var isEnabled: Bool
    public var style: ClinozoisiteBoardSheenStyle
    public var durationSeconds: Double
    public var sheenWidth: Double
    public var opacity: Double
    public var minComboCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: ClinozoisiteBoardSheenStyle = .muted,
        durationSeconds: Double = Self.defaultDurationSeconds,
        sheenWidth: Double = Self.defaultSheenWidth,
        opacity: Double = Self.defaultOpacity,
        minComboCount: Int = Self.defaultMinComboCount,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.sheenWidth = Self.clampSheenWidth(sheenWidth)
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

    public static func clampSheenWidth(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxSheenWidth }
            if value == -.infinity { return minSheenWidth }
            return defaultSheenWidth
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minSheenWidth), maxSheenWidth)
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

    public func normalized() -> ClinozoisiteBoardSheenSettings {
        ClinozoisiteBoardSheenSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            sheenWidth: sheenWidth,
            opacity: opacity,
            minComboCount: minComboCount,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedSheen(
        comboCount: Int,
        scaleMultiplier: Double,
        isReduceMotionEnabled: Bool
    ) -> ClinozoisiteBoardSheenPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, comboCount >= clamped.minComboCount else {
            return ClinozoisiteBoardSheenPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                sheenWidth: 0.0,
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

        let resolvedDimension = Self.clampSheenWidth(clamped.sheenWidth * safeMultiplier)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return ClinozoisiteBoardSheenPlan(
                isVisible: true,
                style: .muted,
                durationSeconds: 0.0,
                sheenWidth: clamped.sheenWidth,
                opacity: clamped.opacity
            )
        }

        return ClinozoisiteBoardSheenPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            sheenWidth: resolvedDimension,
            opacity: clamped.opacity
        )
    }
}

public struct ClinozoisiteBoardSheenPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: ClinozoisiteBoardSheenStyle
    public let durationSeconds: Double
    public let sheenWidth: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: ClinozoisiteBoardSheenStyle,
        durationSeconds: Double,
        sheenWidth: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.sheenWidth = sheenWidth == 0.0 ? 0.0 : sheenWidth
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class ClinozoisiteBoardSheenPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.clinozoisiteBoardSheenPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = ClinozoisiteBoardSheenPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> ClinozoisiteBoardSheenSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(ClinozoisiteBoardSheenSettings.self, from: data) else {
            return ClinozoisiteBoardSheenSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: ClinozoisiteBoardSheenSettings) -> Result<Void, ClinozoisiteBoardSheenError> {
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
