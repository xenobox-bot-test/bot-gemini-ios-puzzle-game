import Foundation

public enum LapisUndoTrailStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case ribbon
    case ghost
    case sparkle
}

public enum LapisUndoTrailError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct LapisUndoTrailSettings: Codable, Sendable, Equatable {
    public static let defaultDurationMs: Double = 240.0
    public static let minDurationMs: Double = 80.0
    public static let maxDurationMs: Double = 600.0

    public static let defaultOpacity: Double = 0.65
    public static let minOpacity: Double = 0.1
    public static let maxOpacity: Double = 1.0

    public static let defaultArcHeightPoints: Double = 18.0
    public static let minArcHeightPoints: Double = 0.0
    public static let maxArcHeightPoints: Double = 48.0

    public static let defaultGhostCount: Int = 3
    public static let minGhostCount: Int = 1
    public static let maxGhostCount: Int = 6

    public var isEnabled: Bool
    public var style: LapisUndoTrailStyle
    public var durationMs: Double
    public var opacity: Double
    public var arcHeightPoints: Double
    public var ghostCount: Int
    public var respectsReduceMotion: Bool
    public var dimDestinationTile: Bool

    public init(
        isEnabled: Bool = true,
        style: LapisUndoTrailStyle = .ribbon,
        durationMs: Double = Self.defaultDurationMs,
        opacity: Double = Self.defaultOpacity,
        arcHeightPoints: Double = Self.defaultArcHeightPoints,
        ghostCount: Int = Self.defaultGhostCount,
        respectsReduceMotion: Bool = true,
        dimDestinationTile: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationMs = Self.clampDurationMs(durationMs)
        self.opacity = Self.clampOpacity(opacity)
        self.arcHeightPoints = Self.clampArcHeightPoints(arcHeightPoints)
        self.ghostCount = Self.clampGhostCount(ghostCount)
        self.respectsReduceMotion = respectsReduceMotion
        self.dimDestinationTile = dimDestinationTile
    }

    public static func clampDurationMs(_ value: Double) -> Double {
        let fallback = defaultDurationMs
        guard value.isFinite else {
            if value == .infinity { return maxDurationMs }
            if value == -.infinity { return minDurationMs }
            return fallback
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minDurationMs), maxDurationMs)
    }

    public static func clampOpacity(_ value: Double) -> Double {
        let fallback = defaultOpacity
        guard value.isFinite else {
            if value == .infinity { return maxOpacity }
            if value == -.infinity { return minOpacity }
            return fallback
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minOpacity), maxOpacity)
    }

    public static func clampArcHeightPoints(_ value: Double) -> Double {
        let fallback = defaultArcHeightPoints
        guard value.isFinite else {
            if value == .infinity { return maxArcHeightPoints }
            if value == -.infinity { return minArcHeightPoints }
            return fallback
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minArcHeightPoints), maxArcHeightPoints)
    }

    public static func clampGhostCount(_ value: Int) -> Int {
        min(max(value, minGhostCount), maxGhostCount)
    }

    public func normalized() -> LapisUndoTrailSettings {
        LapisUndoTrailSettings(
            isEnabled: isEnabled,
            style: style,
            durationMs: durationMs,
            opacity: opacity,
            arcHeightPoints: arcHeightPoints,
            ghostCount: ghostCount,
            respectsReduceMotion: respectsReduceMotion,
            dimDestinationTile: dimDestinationTile
        )
    }

    public func effectivePlan(
        distanceTiles: Double,
        isReduceMotionEnabled: Bool
    ) -> LapisUndoTrailPlan {
        let normalizedDistance: Double
        if distanceTiles.isFinite {
            let positive = max(distanceTiles, 0.0)
            normalizedDistance = positive == 0.0 ? 0.0 : positive
        } else if distanceTiles == .infinity {
            normalizedDistance = 12.0
        } else {
            normalizedDistance = 0.0
        }

        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, normalizedDistance > 0.0 else {
            return LapisUndoTrailPlan(
                isVisible: false,
                style: .off,
                durationMs: 0.0,
                opacity: 0.0,
                arcHeightPoints: 0.0,
                ghostCount: 0,
                dimDestinationTile: false
            )
        }

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return LapisUndoTrailPlan(
                isVisible: true,
                style: .ghost,
                durationMs: min(clamped.durationMs, 160.0),
                opacity: min(clamped.opacity, 0.45),
                arcHeightPoints: 0.0,
                ghostCount: 1,
                dimDestinationTile: false
            )
        }

        let scaledDuration = Self.clampDurationMs(
            clamped.durationMs + min(normalizedDistance, 8.0) * 20.0
        )
        let scaledArc = Self.clampArcHeightPoints(
            clamped.arcHeightPoints * min(1.0 + normalizedDistance * 0.08, 1.6)
        )

        return LapisUndoTrailPlan(
            isVisible: true,
            style: clamped.style,
            durationMs: scaledDuration,
            opacity: clamped.opacity,
            arcHeightPoints: clamped.style == .ribbon ? scaledArc : 0.0,
            ghostCount: clamped.style == .ghost ? clamped.ghostCount : 1,
            dimDestinationTile: clamped.dimDestinationTile
        )
    }
}

public struct LapisUndoTrailPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: LapisUndoTrailStyle
    public let durationMs: Double
    public let opacity: Double
    public let arcHeightPoints: Double
    public let ghostCount: Int
    public let dimDestinationTile: Bool

    public init(
        isVisible: Bool,
        style: LapisUndoTrailStyle,
        durationMs: Double,
        opacity: Double,
        arcHeightPoints: Double,
        ghostCount: Int,
        dimDestinationTile: Bool
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationMs = durationMs == 0.0 ? 0.0 : durationMs
        self.opacity = opacity == 0.0 ? 0.0 : opacity
        self.arcHeightPoints = arcHeightPoints == 0.0 ? 0.0 : arcHeightPoints
        self.ghostCount = ghostCount
        self.dimDestinationTile = dimDestinationTile
    }
}

public final class LapisUndoTrailPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.lapisUndoTrailPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = LapisUndoTrailPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> LapisUndoTrailSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(LapisUndoTrailSettings.self, from: data) else {
            return LapisUndoTrailSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: LapisUndoTrailSettings) -> Result<Void, LapisUndoTrailError> {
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
