import Foundation

public enum XenotimeChainFlashStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case amber
    case strobe
    case halo
}

public enum XenotimeChainFlashError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct XenotimeChainFlashSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.26
    public static let minDurationSeconds: Double = 0.05
    public static let maxDurationSeconds: Double = 1.2

    public static let defaultPeakBrightness: Double = 0.72
    public static let minPeakBrightness: Double = 0.0
    public static let maxPeakBrightness: Double = 1.0

    public static let defaultOpacity: Double = 0.76
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinChainCount: Int = 2
    public static let minAllowedChainCount: Int = 1
    public static let maxAllowedChainCount: Int = 15

    public var isEnabled: Bool
    public var style: XenotimeChainFlashStyle
    public var durationSeconds: Double
    public var peakBrightness: Double
    public var opacity: Double
    public var minChainCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: XenotimeChainFlashStyle = .amber,
        durationSeconds: Double = Self.defaultDurationSeconds,
        peakBrightness: Double = Self.defaultPeakBrightness,
        opacity: Double = Self.defaultOpacity,
        minChainCount: Int = Self.defaultMinChainCount,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.peakBrightness = Self.clampPeakBrightness(peakBrightness)
        self.opacity = Self.clampOpacity(opacity)
        self.minChainCount = Self.clampMinChainCount(minChainCount)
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

    public static func clampPeakBrightness(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxPeakBrightness }
            if value == -.infinity { return minPeakBrightness }
            return defaultPeakBrightness
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minPeakBrightness), maxPeakBrightness)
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

    public static func clampMinChainCount(_ value: Int) -> Int {
        min(max(value, minAllowedChainCount), maxAllowedChainCount)
    }

    public func normalized() -> XenotimeChainFlashSettings {
        XenotimeChainFlashSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            peakBrightness: peakBrightness,
            opacity: opacity,
            minChainCount: minChainCount,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedFlash(
        chainCount: Int,
        brightnessScale: Double,
        isReduceMotionEnabled: Bool
    ) -> XenotimeChainFlashPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, chainCount >= clamped.minChainCount else {
            return XenotimeChainFlashPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                peakBrightness: 0.0,
                opacity: 0.0
            )
        }

        let safeScale: Double
        if brightnessScale.isFinite {
            let bounded = min(max(brightnessScale, 0.5), 2.0)
            safeScale = bounded == 0.0 ? 0.5 : bounded
        } else if brightnessScale == .infinity {
            safeScale = 2.0
        } else {
            safeScale = 1.0
        }

        let resolvedBrightness = Self.clampPeakBrightness(clamped.peakBrightness * safeScale)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return XenotimeChainFlashPlan(
                isVisible: true,
                style: .amber,
                durationSeconds: 0.0,
                peakBrightness: 0.0,
                opacity: clamped.opacity
            )
        }

        return XenotimeChainFlashPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            peakBrightness: resolvedBrightness,
            opacity: clamped.opacity
        )
    }
}

public struct XenotimeChainFlashPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: XenotimeChainFlashStyle
    public let durationSeconds: Double
    public let peakBrightness: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: XenotimeChainFlashStyle,
        durationSeconds: Double,
        peakBrightness: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.peakBrightness = peakBrightness == 0.0 ? 0.0 : peakBrightness
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class XenotimeChainFlashPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.xenotimeChainFlashPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = XenotimeChainFlashPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> XenotimeChainFlashSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(XenotimeChainFlashSettings.self, from: data) else {
            return XenotimeChainFlashSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: XenotimeChainFlashSettings) -> Result<Void, XenotimeChainFlashError> {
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
