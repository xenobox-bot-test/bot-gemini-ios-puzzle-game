import Foundation

public enum BariteHintEdgeStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case hairline
    case frame
    case beacon
}

public enum BariteHintEdgeError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct BariteHintEdgeSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.55
    public static let minDurationSeconds: Double = 0.1
    public static let maxDurationSeconds: Double = 2.2

    public static let defaultStrokeWidth: Double = 2.5
    public static let minStrokeWidth: Double = 0.0
    public static let maxStrokeWidth: Double = 10.0

    public static let defaultOpacity: Double = 0.8
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultMinHintCooldownSeconds: Int = 4
    public static let minAllowedHintCooldownSeconds: Int = 1
    public static let maxAllowedHintCooldownSeconds: Int = 45

    public var isEnabled: Bool
    public var style: BariteHintEdgeStyle
    public var durationSeconds: Double
    public var strokeWidth: Double
    public var opacity: Double
    public var minHintCooldownSeconds: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: BariteHintEdgeStyle = .hairline,
        durationSeconds: Double = Self.defaultDurationSeconds,
        strokeWidth: Double = Self.defaultStrokeWidth,
        opacity: Double = Self.defaultOpacity,
        minHintCooldownSeconds: Int = Self.defaultMinHintCooldownSeconds,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.strokeWidth = Self.clampStrokeWidth(strokeWidth)
        self.opacity = Self.clampOpacity(opacity)
        self.minHintCooldownSeconds = Self.clampMinHintCooldownSeconds(minHintCooldownSeconds)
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

    public static func clampStrokeWidth(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxStrokeWidth }
            if value == -.infinity { return minStrokeWidth }
            return defaultStrokeWidth
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minStrokeWidth), maxStrokeWidth)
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

    public static func clampMinHintCooldownSeconds(_ value: Int) -> Int {
        min(max(value, minAllowedHintCooldownSeconds), maxAllowedHintCooldownSeconds)
    }

    public func normalized() -> BariteHintEdgeSettings {
        BariteHintEdgeSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            strokeWidth: strokeWidth,
            opacity: opacity,
            minHintCooldownSeconds: minHintCooldownSeconds,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedEdge(
        elapsedCooldownSeconds: Int,
        strokeScale: Double,
        isReduceMotionEnabled: Bool
    ) -> BariteHintEdgePlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, elapsedCooldownSeconds >= clamped.minHintCooldownSeconds else {
            return BariteHintEdgePlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                strokeWidth: 0.0,
                opacity: 0.0
            )
        }

        let safeScale: Double
        if strokeScale.isFinite {
            let bounded = min(max(strokeScale, 0.5), 2.0)
            safeScale = bounded == 0.0 ? 0.5 : bounded
        } else if strokeScale == .infinity {
            safeScale = 2.0
        } else {
            safeScale = 1.0
        }

        let resolvedStroke = Self.clampStrokeWidth(clamped.strokeWidth * safeScale)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return BariteHintEdgePlan(
                isVisible: true,
                style: .hairline,
                durationSeconds: 0.0,
                strokeWidth: 0.0,
                opacity: clamped.opacity
            )
        }

        return BariteHintEdgePlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            strokeWidth: resolvedStroke,
            opacity: clamped.opacity
        )
    }
}

public struct BariteHintEdgePlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: BariteHintEdgeStyle
    public let durationSeconds: Double
    public let strokeWidth: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: BariteHintEdgeStyle,
        durationSeconds: Double,
        strokeWidth: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.strokeWidth = strokeWidth == 0.0 ? 0.0 : strokeWidth
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class BariteHintEdgePreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.bariteHintEdgePreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = BariteHintEdgePreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> BariteHintEdgeSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(BariteHintEdgeSettings.self, from: data) else {
            return BariteHintEdgeSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: BariteHintEdgeSettings) -> Result<Void, BariteHintEdgeError> {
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
