import Foundation

public enum FluoriteGridAuraStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case mist
    case prism
    case bloom
}

public enum FluoriteGridAuraError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct FluoriteGridAuraSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.52
    public static let minDurationSeconds: Double = 0.12
    public static let maxDurationSeconds: Double = 2.0

    public static let defaultSpreadRatio: Double = 0.35
    public static let minSpreadRatio: Double = 0.0
    public static let maxSpreadRatio: Double = 1.0

    public static let defaultOpacity: Double = 0.7
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinFilledCells: Int = 4
    public static let minAllowedFilledCells: Int = 1
    public static let maxAllowedFilledCells: Int = 16

    public var isEnabled: Bool
    public var style: FluoriteGridAuraStyle
    public var durationSeconds: Double
    public var spreadRatio: Double
    public var opacity: Double
    public var minFilledCells: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: FluoriteGridAuraStyle = .mist,
        durationSeconds: Double = Self.defaultDurationSeconds,
        spreadRatio: Double = Self.defaultSpreadRatio,
        opacity: Double = Self.defaultOpacity,
        minFilledCells: Int = Self.defaultMinFilledCells,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.spreadRatio = Self.clampSpreadRatio(spreadRatio)
        self.opacity = Self.clampOpacity(opacity)
        self.minFilledCells = Self.clampMinFilledCells(minFilledCells)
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

    public static func clampSpreadRatio(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxSpreadRatio }
            if value == -.infinity { return minSpreadRatio }
            return defaultSpreadRatio
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minSpreadRatio), maxSpreadRatio)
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

    public static func clampMinFilledCells(_ value: Int) -> Int {
        min(max(value, minAllowedFilledCells), maxAllowedFilledCells)
    }

    public func normalized() -> FluoriteGridAuraSettings {
        FluoriteGridAuraSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            spreadRatio: spreadRatio,
            opacity: opacity,
            minFilledCells: minFilledCells,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedAura(
        filledCells: Int,
        spreadScale: Double,
        isReduceMotionEnabled: Bool
    ) -> FluoriteGridAuraPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, filledCells >= clamped.minFilledCells else {
            return FluoriteGridAuraPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                spreadRatio: 0.0,
                opacity: 0.0
            )
        }

        let safeScale: Double
        if spreadScale.isFinite {
            let bounded = min(max(spreadScale, 0.5), 2.0)
            safeScale = bounded == 0.0 ? 0.5 : bounded
        } else if spreadScale == .infinity {
            safeScale = 2.0
        } else {
            safeScale = 1.0
        }

        let resolvedSpread = Self.clampSpreadRatio(clamped.spreadRatio * safeScale)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return FluoriteGridAuraPlan(
                isVisible: true,
                style: .mist,
                durationSeconds: 0.0,
                spreadRatio: 0.0,
                opacity: clamped.opacity
            )
        }

        return FluoriteGridAuraPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            spreadRatio: resolvedSpread,
            opacity: clamped.opacity
        )
    }
}

public struct FluoriteGridAuraPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: FluoriteGridAuraStyle
    public let durationSeconds: Double
    public let spreadRatio: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: FluoriteGridAuraStyle,
        durationSeconds: Double,
        spreadRatio: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.spreadRatio = spreadRatio == 0.0 ? 0.0 : spreadRatio
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class FluoriteGridAuraPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.fluoriteGridAuraPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = FluoriteGridAuraPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> FluoriteGridAuraSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(FluoriteGridAuraSettings.self, from: data) else {
            return FluoriteGridAuraSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: FluoriteGridAuraSettings) -> Result<Void, FluoriteGridAuraError> {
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
