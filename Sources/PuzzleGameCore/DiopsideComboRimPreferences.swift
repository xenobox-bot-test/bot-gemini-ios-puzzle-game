import Foundation

public enum DiopsideComboRimStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case emerald
    case crisp
    case flare
}

public enum DiopsideComboRimError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct DiopsideComboRimSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.5
    public static let minDurationSeconds: Double = 0.1
    public static let maxDurationSeconds: Double = 2.0

    public static let defaultBorderWidth: Double = 2.0
    public static let minBorderWidth: Double = 0.0
    public static let maxBorderWidth: Double = 10.0

    public static let defaultOpacity: Double = 0.8
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinComboDepth: Int = 2
    public static let minAllowedComboDepth: Int = 1
    public static let maxAllowedComboDepth: Int = 15

    public var isEnabled: Bool
    public var style: DiopsideComboRimStyle
    public var durationSeconds: Double
    public var borderWidth: Double
    public var opacity: Double
    public var minComboDepth: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: DiopsideComboRimStyle = .emerald,
        durationSeconds: Double = Self.defaultDurationSeconds,
        borderWidth: Double = Self.defaultBorderWidth,
        opacity: Double = Self.defaultOpacity,
        minComboDepth: Int = Self.defaultMinComboDepth,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.borderWidth = Self.clampBorderWidth(borderWidth)
        self.opacity = Self.clampOpacity(opacity)
        self.minComboDepth = Self.clampMinComboDepth(minComboDepth)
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

    public static func clampBorderWidth(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxBorderWidth }
            if value == -.infinity { return minBorderWidth }
            return defaultBorderWidth
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minBorderWidth), maxBorderWidth)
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

    public static func clampMinComboDepth(_ value: Int) -> Int {
        min(max(value, minAllowedComboDepth), maxAllowedComboDepth)
    }

    public func normalized() -> DiopsideComboRimSettings {
        DiopsideComboRimSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            borderWidth: borderWidth,
            opacity: opacity,
            minComboDepth: minComboDepth,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedRim(
        comboDepth: Int,
        widthScale: Double,
        isReduceMotionEnabled: Bool
    ) -> DiopsideComboRimPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, comboDepth >= clamped.minComboDepth else {
            return DiopsideComboRimPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                borderWidth: 0.0,
                opacity: 0.0
            )
        }

        let safeScale: Double
        if widthScale.isFinite {
            let bounded = min(max(widthScale, 0.5), 2.0)
            safeScale = bounded == 0.0 ? 0.5 : bounded
        } else if widthScale == .infinity {
            safeScale = 2.0
        } else {
            safeScale = 1.0
        }

        let resolvedWidth = Self.clampBorderWidth(clamped.borderWidth * safeScale)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return DiopsideComboRimPlan(
                isVisible: true,
                style: .emerald,
                durationSeconds: 0.0,
                borderWidth: 0.0,
                opacity: clamped.opacity
            )
        }

        return DiopsideComboRimPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            borderWidth: resolvedWidth,
            opacity: clamped.opacity
        )
    }
}

public struct DiopsideComboRimPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: DiopsideComboRimStyle
    public let durationSeconds: Double
    public let borderWidth: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: DiopsideComboRimStyle,
        durationSeconds: Double,
        borderWidth: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.borderWidth = borderWidth == 0.0 ? 0.0 : borderWidth
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class DiopsideComboRimPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.diopsideComboRimPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = DiopsideComboRimPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> DiopsideComboRimSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(DiopsideComboRimSettings.self, from: data) else {
            return DiopsideComboRimSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: DiopsideComboRimSettings) -> Result<Void, DiopsideComboRimError> {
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
