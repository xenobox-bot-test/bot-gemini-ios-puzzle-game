import Foundation

public enum CreediteComboEdgeStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case crisp
    case edge
    case peach
}

public enum CreediteComboEdgeError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct CreediteComboEdgeSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.56
    public static let minDurationSeconds: Double = 0.1
    public static let maxDurationSeconds: Double = 2.7

    public static let defaultEdgeWidth: Double = 3.9
    public static let minEdgeWidth: Double = 0.6
    public static let maxEdgeWidth: Double = 16.0

    public static let defaultOpacity: Double = 0.89
    public static let minOpacity: Double = 0.17
    public static let maxOpacity: Double = 1.0

    public static let defaultMinComboCount: Int = 2
    public static let minAllowedComboCount: Int = 1
    public static let maxAllowedComboCount: Int = 24

    public var isEnabled: Bool
    public var style: CreediteComboEdgeStyle
    public var durationSeconds: Double
    public var edgeWidth: Double
    public var opacity: Double
    public var minComboCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: CreediteComboEdgeStyle = .crisp,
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

    public func normalized() -> CreediteComboEdgeSettings {
        CreediteComboEdgeSettings(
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
    ) -> CreediteComboEdgePlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, comboCount >= clamped.minComboCount else {
            return CreediteComboEdgePlan(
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

        let resolvedDimension = Self.clampEdgeWidth(clamped.edgeWidth * safeMultiplier)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return CreediteComboEdgePlan(
                isVisible: true,
                style: .crisp,
                durationSeconds: 0.0,
                edgeWidth: clamped.edgeWidth,
                opacity: clamped.opacity
            )
        }

        return CreediteComboEdgePlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            edgeWidth: resolvedDimension,
            opacity: clamped.opacity
        )
    }
}

public struct CreediteComboEdgePlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: CreediteComboEdgeStyle
    public let durationSeconds: Double
    public let edgeWidth: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: CreediteComboEdgeStyle,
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

public final class CreediteComboEdgePreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.creediteComboEdgePreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = CreediteComboEdgePreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> CreediteComboEdgeSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(CreediteComboEdgeSettings.self, from: data) else {
            return CreediteComboEdgeSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: CreediteComboEdgeSettings) -> Result<Void, CreediteComboEdgeError> {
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
