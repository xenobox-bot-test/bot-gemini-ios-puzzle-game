import Foundation

public enum ZinkeniteBoardEdgeStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case hairline
    case crisp
    case bold
}

public enum ZinkeniteBoardEdgeError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct ZinkeniteBoardEdgeSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.64
    public static let minDurationSeconds: Double = 0.14
    public static let maxDurationSeconds: Double = 2.8

    public static let defaultEdgeWidth: Double = 2.5
    public static let minEdgeWidth: Double = 0.5
    public static let maxEdgeWidth: Double = 10.0

    public static let defaultOpacity: Double = 0.78
    public static let minOpacity: Double = 0.12
    public static let maxOpacity: Double = 1.0

    public static let defaultMinComboCount: Int = 2
    public static let minAllowedComboCount: Int = 1
    public static let maxAllowedComboCount: Int = 25

    public var isEnabled: Bool
    public var style: ZinkeniteBoardEdgeStyle
    public var durationSeconds: Double
    public var edgeWidth: Double
    public var opacity: Double
    public var minComboCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: ZinkeniteBoardEdgeStyle = .hairline,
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

    public func normalized() -> ZinkeniteBoardEdgeSettings {
        ZinkeniteBoardEdgeSettings(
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
    ) -> ZinkeniteBoardEdgePlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, comboCount >= clamped.minComboCount else {
            return ZinkeniteBoardEdgePlan(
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
            return ZinkeniteBoardEdgePlan(
                isVisible: true,
                style: .hairline,
                durationSeconds: 0.0,
                edgeWidth: clamped.edgeWidth,
                opacity: clamped.opacity
            )
        }

        return ZinkeniteBoardEdgePlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            edgeWidth: resolvedWidth,
            opacity: clamped.opacity
        )
    }
}

public struct ZinkeniteBoardEdgePlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: ZinkeniteBoardEdgeStyle
    public let durationSeconds: Double
    public let edgeWidth: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: ZinkeniteBoardEdgeStyle,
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

public final class ZinkeniteBoardEdgePreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.zinkeniteBoardEdgePreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = ZinkeniteBoardEdgePreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> ZinkeniteBoardEdgeSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(ZinkeniteBoardEdgeSettings.self, from: data) else {
            return ZinkeniteBoardEdgeSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: ZinkeniteBoardEdgeSettings) -> Result<Void, ZinkeniteBoardEdgeError> {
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
