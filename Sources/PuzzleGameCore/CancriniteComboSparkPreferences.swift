import Foundation

public enum CancriniteComboSparkStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case subtle
    case spark
    case vivid
}

public enum CancriniteComboSparkError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct CancriniteComboSparkSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.52
    public static let minDurationSeconds: Double = 0.1
    public static let maxDurationSeconds: Double = 2.4

    public static let defaultSparkSpan: Double = 4.4
    public static let minSparkSpan: Double = 0.6
    public static let maxSparkSpan: Double = 18.0

    public static let defaultOpacity: Double = 0.78
    public static let minOpacity: Double = 0.14
    public static let maxOpacity: Double = 1.0

    public static let defaultMinComboCount: Int = 2
    public static let minAllowedComboCount: Int = 1
    public static let maxAllowedComboCount: Int = 24

    public var isEnabled: Bool
    public var style: CancriniteComboSparkStyle
    public var durationSeconds: Double
    public var sparkSpan: Double
    public var opacity: Double
    public var minComboCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: CancriniteComboSparkStyle = .subtle,
        durationSeconds: Double = Self.defaultDurationSeconds,
        sparkSpan: Double = Self.defaultSparkSpan,
        opacity: Double = Self.defaultOpacity,
        minComboCount: Int = Self.defaultMinComboCount,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.sparkSpan = Self.clampSparkSpan(sparkSpan)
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

    public static func clampSparkSpan(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxSparkSpan }
            if value == -.infinity { return minSparkSpan }
            return defaultSparkSpan
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minSparkSpan), maxSparkSpan)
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

    public func normalized() -> CancriniteComboSparkSettings {
        CancriniteComboSparkSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            sparkSpan: sparkSpan,
            opacity: opacity,
            minComboCount: minComboCount,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedSpark(
        comboCount: Int,
        scaleMultiplier: Double,
        isReduceMotionEnabled: Bool
    ) -> CancriniteComboSparkPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, comboCount >= clamped.minComboCount else {
            return CancriniteComboSparkPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                sparkSpan: 0.0,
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

        let resolvedSpan = Self.clampSparkSpan(clamped.sparkSpan * safeMultiplier)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return CancriniteComboSparkPlan(
                isVisible: true,
                style: .subtle,
                durationSeconds: 0.0,
                sparkSpan: clamped.sparkSpan,
                opacity: clamped.opacity
            )
        }

        return CancriniteComboSparkPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            sparkSpan: resolvedSpan,
            opacity: clamped.opacity
        )
    }
}

public struct CancriniteComboSparkPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: CancriniteComboSparkStyle
    public let durationSeconds: Double
    public let sparkSpan: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: CancriniteComboSparkStyle,
        durationSeconds: Double,
        sparkSpan: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.sparkSpan = sparkSpan == 0.0 ? 0.0 : sparkSpan
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class CancriniteComboSparkPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.cancriniteComboSparkPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = CancriniteComboSparkPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> CancriniteComboSparkSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(CancriniteComboSparkSettings.self, from: data) else {
            return CancriniteComboSparkSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: CancriniteComboSparkSettings) -> Result<Void, CancriniteComboSparkError> {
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
