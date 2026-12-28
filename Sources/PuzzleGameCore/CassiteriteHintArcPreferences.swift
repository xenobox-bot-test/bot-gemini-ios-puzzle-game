import Foundation

public enum CassiteriteHintArcStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case subtle
    case arc
    case bright
}

public enum CassiteriteHintArcError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct CassiteriteHintArcSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.52
    public static let minDurationSeconds: Double = 0.1
    public static let maxDurationSeconds: Double = 2.4

    public static let defaultArcSpan: Double = 4.2
    public static let minArcSpan: Double = 0.6
    public static let maxArcSpan: Double = 18.0

    public static let defaultOpacity: Double = 0.8
    public static let minOpacity: Double = 0.14
    public static let maxOpacity: Double = 1.0

    public static let defaultMinComboCount: Int = 2
    public static let minAllowedComboCount: Int = 1
    public static let maxAllowedComboCount: Int = 24

    public var isEnabled: Bool
    public var style: CassiteriteHintArcStyle
    public var durationSeconds: Double
    public var arcSpan: Double
    public var opacity: Double
    public var minComboCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: CassiteriteHintArcStyle = .subtle,
        durationSeconds: Double = Self.defaultDurationSeconds,
        arcSpan: Double = Self.defaultArcSpan,
        opacity: Double = Self.defaultOpacity,
        minComboCount: Int = Self.defaultMinComboCount,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.arcSpan = Self.clampArcSpan(arcSpan)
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

    public static func clampArcSpan(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxArcSpan }
            if value == -.infinity { return minArcSpan }
            return defaultArcSpan
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minArcSpan), maxArcSpan)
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

    public func normalized() -> CassiteriteHintArcSettings {
        CassiteriteHintArcSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            arcSpan: arcSpan,
            opacity: opacity,
            minComboCount: minComboCount,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedArc(
        comboCount: Int,
        scaleMultiplier: Double,
        isReduceMotionEnabled: Bool
    ) -> CassiteriteHintArcPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, comboCount >= clamped.minComboCount else {
            return CassiteriteHintArcPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                arcSpan: 0.0,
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

        let resolvedSpan = Self.clampArcSpan(clamped.arcSpan * safeMultiplier)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return CassiteriteHintArcPlan(
                isVisible: true,
                style: .subtle,
                durationSeconds: 0.0,
                arcSpan: clamped.arcSpan,
                opacity: clamped.opacity
            )
        }

        return CassiteriteHintArcPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            arcSpan: resolvedSpan,
            opacity: clamped.opacity
        )
    }
}

public struct CassiteriteHintArcPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: CassiteriteHintArcStyle
    public let durationSeconds: Double
    public let arcSpan: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: CassiteriteHintArcStyle,
        durationSeconds: Double,
        arcSpan: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.arcSpan = arcSpan == 0.0 ? 0.0 : arcSpan
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class CassiteriteHintArcPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.cassiteriteHintArcPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = CassiteriteHintArcPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> CassiteriteHintArcSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(CassiteriteHintArcSettings.self, from: data) else {
            return CassiteriteHintArcSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: CassiteriteHintArcSettings) -> Result<Void, CassiteriteHintArcError> {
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
