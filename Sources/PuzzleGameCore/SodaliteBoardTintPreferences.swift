import Foundation

public enum SodaliteBoardTintStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case slate
    case dusk
    case velvet
}

public enum SodaliteBoardTintError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct SodaliteBoardTintSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.6
    public static let minDurationSeconds: Double = 0.15
    public static let maxDurationSeconds: Double = 2.0

    public static let defaultSaturation: Double = 0.45
    public static let minSaturation: Double = 0.0
    public static let maxSaturation: Double = 1.0

    public static let defaultOpacity: Double = 0.55
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 0.95

    public static let defaultMinStageIndex: Int = 1
    public static let minAllowedStageIndex: Int = 1
    public static let maxAllowedStageIndex: Int = 100

    public var isEnabled: Bool
    public var style: SodaliteBoardTintStyle
    public var durationSeconds: Double
    public var saturation: Double
    public var opacity: Double
    public var minStageIndex: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: SodaliteBoardTintStyle = .slate,
        durationSeconds: Double = Self.defaultDurationSeconds,
        saturation: Double = Self.defaultSaturation,
        opacity: Double = Self.defaultOpacity,
        minStageIndex: Int = Self.defaultMinStageIndex,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.saturation = Self.clampSaturation(saturation)
        self.opacity = Self.clampOpacity(opacity)
        self.minStageIndex = Self.clampMinStageIndex(minStageIndex)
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

    public static func clampSaturation(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxSaturation }
            if value == -.infinity { return minSaturation }
            return defaultSaturation
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minSaturation), maxSaturation)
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

    public static func clampMinStageIndex(_ value: Int) -> Int {
        min(max(value, minAllowedStageIndex), maxAllowedStageIndex)
    }

    public func normalized() -> SodaliteBoardTintSettings {
        SodaliteBoardTintSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            saturation: saturation,
            opacity: opacity,
            minStageIndex: minStageIndex,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedTint(
        stageIndex: Int,
        saturationScale: Double,
        isReduceMotionEnabled: Bool
    ) -> SodaliteBoardTintPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, stageIndex >= clamped.minStageIndex else {
            return SodaliteBoardTintPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                saturation: 0.0,
                opacity: 0.0
            )
        }

        let safeScale: Double
        if saturationScale.isFinite {
            let bounded = min(max(saturationScale, 0.5), 2.0)
            safeScale = bounded == 0.0 ? 0.5 : bounded
        } else if saturationScale == .infinity {
            safeScale = 2.0
        } else {
            safeScale = 1.0
        }

        let resolvedSaturation = Self.clampSaturation(clamped.saturation * safeScale)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return SodaliteBoardTintPlan(
                isVisible: true,
                style: .slate,
                durationSeconds: 0.0,
                saturation: clamped.saturation,
                opacity: clamped.opacity
            )
        }

        return SodaliteBoardTintPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            saturation: resolvedSaturation,
            opacity: clamped.opacity
        )
    }
}

public struct SodaliteBoardTintPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: SodaliteBoardTintStyle
    public let durationSeconds: Double
    public let saturation: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: SodaliteBoardTintStyle,
        durationSeconds: Double,
        saturation: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.saturation = saturation == 0.0 ? 0.0 : saturation
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class SodaliteBoardTintPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.sodaliteBoardTintPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = SodaliteBoardTintPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> SodaliteBoardTintSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(SodaliteBoardTintSettings.self, from: data) else {
            return SodaliteBoardTintSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: SodaliteBoardTintSettings) -> Result<Void, SodaliteBoardTintError> {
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
