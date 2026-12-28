import Foundation

public enum VlasoviteBoardBloomStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case soft
    case glow
    case flare
}

public enum VlasoviteBoardBloomError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct VlasoviteBoardBloomSettings: Codable, Sendable, Equatable {
    public static let defaultDurationSeconds: Double = 0.68
    public static let minDurationSeconds: Double = 0.14
    public static let maxDurationSeconds: Double = 3.0

    public static let defaultBloomSpread: Double = 20.0
    public static let minBloomSpread: Double = 4.0
    public static let maxBloomSpread: Double = 64.0

    public static let defaultOpacity: Double = 0.66
    public static let minOpacity: Double = 0.08
    public static let maxOpacity: Double = 1.0

    public static let defaultMinScoreDelta: Int = 50
    public static let minAllowedScoreDelta: Int = 10
    public static let maxAllowedScoreDelta: Int = 5000

    public var isEnabled: Bool
    public var style: VlasoviteBoardBloomStyle
    public var durationSeconds: Double
    public var bloomSpread: Double
    public var opacity: Double
    public var minScoreDelta: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        style: VlasoviteBoardBloomStyle = .soft,
        durationSeconds: Double = Self.defaultDurationSeconds,
        bloomSpread: Double = Self.defaultBloomSpread,
        opacity: Double = Self.defaultOpacity,
        minScoreDelta: Int = Self.defaultMinScoreDelta,
        respectsReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = Self.clampDurationSeconds(durationSeconds)
        self.bloomSpread = Self.clampBloomSpread(bloomSpread)
        self.opacity = Self.clampOpacity(opacity)
        self.minScoreDelta = Self.clampMinScoreDelta(minScoreDelta)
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

    public static func clampBloomSpread(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxBloomSpread }
            if value == -.infinity { return minBloomSpread }
            return defaultBloomSpread
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minBloomSpread), maxBloomSpread)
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

    public static func clampMinScoreDelta(_ value: Int) -> Int {
        min(max(value, minAllowedScoreDelta), maxAllowedScoreDelta)
    }

    public func normalized() -> VlasoviteBoardBloomSettings {
        VlasoviteBoardBloomSettings(
            isEnabled: isEnabled,
            style: style,
            durationSeconds: durationSeconds,
            bloomSpread: bloomSpread,
            opacity: opacity,
            minScoreDelta: minScoreDelta,
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedBloom(
        scoreDelta: Int,
        scaleMultiplier: Double,
        isReduceMotionEnabled: Bool
    ) -> VlasoviteBoardBloomPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, scoreDelta >= clamped.minScoreDelta else {
            return VlasoviteBoardBloomPlan(
                isVisible: false,
                style: .off,
                durationSeconds: 0.0,
                bloomSpread: 0.0,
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

        let resolvedSpread = Self.clampBloomSpread(clamped.bloomSpread * safeMultiplier)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return VlasoviteBoardBloomPlan(
                isVisible: true,
                style: .soft,
                durationSeconds: 0.0,
                bloomSpread: clamped.bloomSpread,
                opacity: clamped.opacity
            )
        }

        return VlasoviteBoardBloomPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            bloomSpread: resolvedSpread,
            opacity: clamped.opacity
        )
    }
}

public struct VlasoviteBoardBloomPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: VlasoviteBoardBloomStyle
    public let durationSeconds: Double
    public let bloomSpread: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: VlasoviteBoardBloomStyle,
        durationSeconds: Double,
        bloomSpread: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = durationSeconds == 0.0 ? 0.0 : durationSeconds
        self.bloomSpread = bloomSpread == 0.0 ? 0.0 : bloomSpread
        self.opacity = opacity == 0.0 ? 0.0 : opacity
    }
}

public final class VlasoviteBoardBloomPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.vlasoviteBoardBloomPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = VlasoviteBoardBloomPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> VlasoviteBoardBloomSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(VlasoviteBoardBloomSettings.self, from: data) else {
            return VlasoviteBoardBloomSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: VlasoviteBoardBloomSettings) -> Result<Void, VlasoviteBoardBloomError> {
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
