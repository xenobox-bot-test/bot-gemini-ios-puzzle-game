import Foundation

public enum AragoniteScoreCrestStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case calm
    case crest
    case peak
}

public enum AragoniteScoreCrestError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct AragoniteScoreCrestSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.7
    public static let minDurationSeconds: Double = 0.15
    public static let maxDurationSeconds: Double = 3.0

    public static let defaultCrestHeight: Double = 7.0
    public static let minCrestHeight: Double = 1.2
    public static let maxCrestHeight: Double = 26.0

    public static let defaultOpacity: Double = 0.84
    public static let minOpacity: Double = 0.12
    public static let maxOpacity: Double = 1.0

    public static let defaultMinComboCount: Int = 3
    public static let minAllowedComboCount: Int = 1
    public static let maxAllowedComboCount: Int = 24

    public var isEnabled: Bool
    public var style: AragoniteScoreCrestStyle
    public var durationSeconds: Double
    public var crestHeight: Double
    public var opacity: Double
    public var minComboCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: AragoniteScoreCrestStyle = .calm,
        durationSeconds: Double = Self.defaultDurationSeconds,
        crestHeight: Double = Self.defaultCrestHeight,
        opacity: Double = Self.defaultOpacity,
        minComboCount: Int = Self.defaultMinComboCount,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.crestHeight = Self.clampCrestHeight(crestHeight)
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

    public static func clampCrestHeight(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxCrestHeight }
            if value == -.infinity { return minCrestHeight }
            return defaultCrestHeight
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minCrestHeight), maxCrestHeight)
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

    public func normalized() -> AragoniteScoreCrestSettings {
        AragoniteScoreCrestSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            crestHeight: crestHeight,
            opacity: opacity,
            minComboCount: minComboCount,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedCrest(
        comboCount: Int,
        scaleMultiplier: Double,
        isReduceMotionEnabled: Bool
    ) -> AragoniteScoreCrestPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, comboCount >= clamped.minComboCount else {
            return AragoniteScoreCrestPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                crestHeight: 0.0,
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

        let resolvedHeight = Self.clampCrestHeight(clamped.crestHeight * safeMultiplier)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return AragoniteScoreCrestPlan(
                isVisible: true,
                style: .calm,
                durationSeconds: 0.0,
                crestHeight: clamped.crestHeight,
                opacity: clamped.opacity
            )
        }

        return AragoniteScoreCrestPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            crestHeight: resolvedHeight,
            opacity: clamped.opacity
        )
    }
}

public struct AragoniteScoreCrestPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: AragoniteScoreCrestStyle
    public let durationSeconds: Double
    public let crestHeight: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: AragoniteScoreCrestStyle,
        durationSeconds: Double,
        crestHeight: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.crestHeight = crestHeight == 0.0 ? 0.0 : crestHeight
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class AragoniteScoreCrestPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.aragoniteScoreCrestPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = AragoniteScoreCrestPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> AragoniteScoreCrestSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(AragoniteScoreCrestSettings.self, from: data) else {
            return AragoniteScoreCrestSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: AragoniteScoreCrestSettings) -> Result<Void, AragoniteScoreCrestError> {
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
