import Foundation

public enum OwyheeiteStreakEdgeStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case hairline
    case crisp
    case bold
}

public enum OwyheeiteStreakEdgeError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct OwyheeiteStreakEdgeSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.68
    public static let minDurationSeconds: Double = 0.12
    public static let maxDurationSeconds: Double = 2.9

    public static let defaultEdgeWidth: Double = 2.8
    public static let minEdgeWidth: Double = 0.5
    public static let maxEdgeWidth: Double = 11.5

    public static let defaultOpacity: Double = 0.85
    public static let minOpacity: Double = 0.15
    public static let maxOpacity: Double = 1.0

    public static let defaultMinComboCount: Int = 3
    public static let minAllowedComboCount: Int = 1
    public static let maxAllowedComboCount: Int = 30

    public var isEnabled: Bool
    public var style: OwyheeiteStreakEdgeStyle
    public var durationSeconds: Double
    public var edgeWidth: Double
    public var opacity: Double
    public var minComboCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: OwyheeiteStreakEdgeStyle = .hairline,
        durationSeconds: Double = Self.defaultDurationSeconds,
        edgeWidth: Double = Self.defaultEdgeWidth,
        opacity: Double = Self.defaultOpacity,
        minComboCount: Int = Self.defaultMinComboCount,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.edgeWidth = Self.clampEdgeWidth(edgeWidth)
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

    public static func clampEdgeWidth(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxEdgeWidth }
            if value == -.infinity { return minEdgeWidth }
            return defaultEdgeWidth
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minEdgeWidth), maxEdgeWidth)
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

    public func normalized() -> OwyheeiteStreakEdgeSettings {
        OwyheeiteStreakEdgeSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            edgeWidth: edgeWidth,
            opacity: opacity,
            minComboCount: minComboCount,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedEdge(
        comboCount: Int,
        scaleMultiplier: Double,
        isReduceMotionEnabled: Bool
    ) -> OwyheeiteStreakEdgePlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, comboCount >= clamped.minComboCount else {
            return OwyheeiteStreakEdgePlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                edgeWidth: 0.0,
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

        let resolvedWidth = Self.clampEdgeWidth(clamped.edgeWidth * safeMultiplier)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return OwyheeiteStreakEdgePlan(
                isVisible: true,
                style: .hairline,
                durationSeconds: 0.0,
                edgeWidth: clamped.edgeWidth,
                opacity: clamped.opacity
            )
        }

        return OwyheeiteStreakEdgePlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            edgeWidth: resolvedWidth,
            opacity: clamped.opacity
        )
    }
}

public struct OwyheeiteStreakEdgePlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: OwyheeiteStreakEdgeStyle
    public let durationSeconds: Double
    public let edgeWidth: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: OwyheeiteStreakEdgeStyle,
        durationSeconds: Double,
        edgeWidth: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.edgeWidth = edgeWidth == 0.0 ? 0.0 : edgeWidth
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class OwyheeiteStreakEdgePreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.owyheeiteStreakEdgePreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = OwyheeiteStreakEdgePreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> OwyheeiteStreakEdgeSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(OwyheeiteStreakEdgeSettings.self, from: data) else {
            return OwyheeiteStreakEdgeSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: OwyheeiteStreakEdgeSettings) -> Result<Void, OwyheeiteStreakEdgeError> {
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
