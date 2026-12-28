import Foundation

public enum LeuciteComboEdgeStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case subtle
    case edge
    case quartz
}

public enum LeuciteComboEdgeError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct LeuciteComboEdgeSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.56
    public static let minDurationSeconds: Double = 0.1
    public static let maxDurationSeconds: Double = 2.6

    public static let defaultEdgeRadius: Double = 4.6
    public static let minEdgeRadius: Double = 0.6
    public static let maxEdgeRadius: Double = 19.0

    public static let defaultOpacity: Double = 0.84
    public static let minOpacity: Double = 0.16
    public static let maxOpacity: Double = 1.0

    public static let defaultMinComboCount: Int = 2
    public static let minAllowedComboCount: Int = 1
    public static let maxAllowedComboCount: Int = 24

    public var isEnabled: Bool
    public var style: LeuciteComboEdgeStyle
    public var durationSeconds: Double
    public var edgeRadius: Double
    public var opacity: Double
    public var minComboCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: LeuciteComboEdgeStyle = .subtle,
        durationSeconds: Double = Self.defaultDurationSeconds,
        edgeRadius: Double = Self.defaultEdgeRadius,
        opacity: Double = Self.defaultOpacity,
        minComboCount: Int = Self.defaultMinComboCount,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.edgeRadius = Self.clampEdgeRadius(edgeRadius)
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

    public static func clampEdgeRadius(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxEdgeRadius }
            if value == -.infinity { return minEdgeRadius }
            return defaultEdgeRadius
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minEdgeRadius), maxEdgeRadius)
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

    public func normalized() -> LeuciteComboEdgeSettings {
        LeuciteComboEdgeSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            edgeRadius: edgeRadius,
            opacity: opacity,
            minComboCount: minComboCount,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedEdge(
        comboCount: Int,
        scaleMultiplier: Double,
        isReduceMotionEnabled: Bool
    ) -> LeuciteComboEdgePlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, comboCount >= clamped.minComboCount else {
            return LeuciteComboEdgePlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                edgeRadius: 0.0,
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

        let resolvedDimension = Self.clampEdgeRadius(clamped.edgeRadius * safeMultiplier)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return LeuciteComboEdgePlan(
                isVisible: true,
                style: .subtle,
                durationSeconds: 0.0,
                edgeRadius: clamped.edgeRadius,
                opacity: clamped.opacity
            )
        }

        return LeuciteComboEdgePlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            edgeRadius: resolvedDimension,
            opacity: clamped.opacity
        )
    }
}

public struct LeuciteComboEdgePlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: LeuciteComboEdgeStyle
    public let durationSeconds: Double
    public let edgeRadius: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: LeuciteComboEdgeStyle,
        durationSeconds: Double,
        edgeRadius: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.edgeRadius = edgeRadius == 0.0 ? 0.0 : edgeRadius
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class LeuciteComboEdgePreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.leuciteComboEdgePreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = LeuciteComboEdgePreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> LeuciteComboEdgeSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(LeuciteComboEdgeSettings.self, from: data) else {
            return LeuciteComboEdgeSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: LeuciteComboEdgeSettings) -> Result<Void, LeuciteComboEdgeError> {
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
