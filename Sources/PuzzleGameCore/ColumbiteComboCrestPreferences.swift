import Foundation

public enum ColumbiteComboCrestStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case soft
    case crest
    case radiant
}

public enum ColumbiteComboCrestError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct ColumbiteComboCrestSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.56
    public static let minDurationSeconds: Double = 0.1
    public static let maxDurationSeconds: Double = 2.6

    public static let defaultCrestSpread: Double = 4.6
    public static let minCrestSpread: Double = 0.8
    public static let maxCrestSpread: Double = 20.0

    public static let defaultOpacity: Double = 0.84
    public static let minOpacity: Double = 0.16
    public static let maxOpacity: Double = 1.0

    public static let defaultMinComboCount: Int = 2
    public static let minAllowedComboCount: Int = 1
    public static let maxAllowedComboCount: Int = 24

    public var isEnabled: Bool
    public var style: ColumbiteComboCrestStyle
    public var durationSeconds: Double
    public var crestSpread: Double
    public var opacity: Double
    public var minComboCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: ColumbiteComboCrestStyle = .soft,
        durationSeconds: Double = Self.defaultDurationSeconds,
        crestSpread: Double = Self.defaultCrestSpread,
        opacity: Double = Self.defaultOpacity,
        minComboCount: Int = Self.defaultMinComboCount,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.crestSpread = Self.clampCrestSpread(crestSpread)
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

    public static func clampCrestSpread(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxCrestSpread }
            if value == -.infinity { return minCrestSpread }
            return defaultCrestSpread
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minCrestSpread), maxCrestSpread)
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

    public func normalized() -> ColumbiteComboCrestSettings {
        ColumbiteComboCrestSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            crestSpread: crestSpread,
            opacity: opacity,
            minComboCount: minComboCount,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedCrest(
        comboCount: Int,
        scaleMultiplier: Double,
        isReduceMotionEnabled: Bool
    ) -> ColumbiteComboCrestPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, comboCount >= clamped.minComboCount else {
            return ColumbiteComboCrestPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                crestSpread: 0.0,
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

        let resolvedDimension = Self.clampCrestSpread(clamped.crestSpread * safeMultiplier)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return ColumbiteComboCrestPlan(
                isVisible: true,
                style: .soft,
                durationSeconds: 0.0,
                crestSpread: clamped.crestSpread,
                opacity: clamped.opacity
            )
        }

        return ColumbiteComboCrestPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            crestSpread: resolvedDimension,
            opacity: clamped.opacity
        )
    }
}

public struct ColumbiteComboCrestPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: ColumbiteComboCrestStyle
    public let durationSeconds: Double
    public let crestSpread: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: ColumbiteComboCrestStyle,
        durationSeconds: Double,
        crestSpread: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.crestSpread = crestSpread == 0.0 ? 0.0 : crestSpread
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class ColumbiteComboCrestPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.columbiteComboCrestPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = ColumbiteComboCrestPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> ColumbiteComboCrestSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(ColumbiteComboCrestSettings.self, from: data) else {
            return ColumbiteComboCrestSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: ColumbiteComboCrestSettings) -> Result<Void, ColumbiteComboCrestError> {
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
