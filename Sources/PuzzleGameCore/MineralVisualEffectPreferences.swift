import Foundation

public enum MineralVisualEffectError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct MineralMetricBounds<Value: Comparable & Sendable>: Sendable, Equatable {
    public let minValue: Value
    public let defaultValue: Value
    public let maxValue: Value

    public init(min: Value, default: Value, max: Value) {
        let lower = Swift.min(min, max)
        let upper = Swift.max(min, max)
        self.minValue = lower
        self.maxValue = upper
        self.defaultValue = Swift.min(Swift.max(`default`, lower), upper)
    }
}

public struct MineralVisualEffectSpec: Sendable, Equatable {
    public let storageKey: String
    public let metricName: String
    public let allowedStyles: [String]
    public let durationBounds: MineralMetricBounds<Double>
    public let dimensionBounds: MineralMetricBounds<Double>
    public let opacityBounds: MineralMetricBounds<Double>
    public let minComboBounds: MineralMetricBounds<Int>

    public var offStyle: String {
        allowedStyles.first ?? "off"
    }

    public var defaultStyle: String {
        allowedStyles.count > 1 ? allowedStyles[1] : offStyle
    }

    public func clampDouble(_ value: Double, bounds: MineralMetricBounds<Double>) -> Double {
        guard value.isFinite else {
            if value == .infinity { return bounds.maxValue }
            if value == -.infinity { return bounds.minValue }
            return bounds.defaultValue
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, bounds.minValue), bounds.maxValue)
    }

    public func clampInt(_ value: Int, bounds: MineralMetricBounds<Int>) -> Int {
        min(max(value, bounds.minValue), bounds.maxValue)
    }

    public func normalizeStyle(_ rawStyle: String) -> String {
        allowedStyles.contains(rawStyle) ? rawStyle : defaultStyle
    }

    public func defaultSettings() -> MineralVisualEffectSettings {
        MineralVisualEffectSettings(
            isEnabled: true,
            style: defaultStyle,
            durationSeconds: durationBounds.defaultValue,
            dimension: dimensionBounds.defaultValue,
            opacity: opacityBounds.defaultValue,
            minComboCount: minComboBounds.defaultValue,
            respectsReduceMotion: true
        )
    }
}

public enum MineralVisualEffectID: String, CaseIterable, Codable, Sendable, Equatable {
    case brazilianiteBoardGlow
    case cacoxeniteTileVeil
    case caledoniteHintArc
    case carletoniteComboGlow
    case cavansiteMatchRim
    case ceruleiteScoreHalo
    case chioliteBoardMist
    case chondroditeTileGloss
    case clinochloreHintPulse
    case clinozoisiteBoardSheen
    case crandalliteScoreGlow
    case creediteComboEdge

    public var spec: MineralVisualEffectSpec {
        switch self {
        case .brazilianiteBoardGlow:
            return MineralVisualEffectSpec(
                storageKey: "com.puzzlegame.brazilianiteBoardGlowPreferences.v1",
                metricName: "glowRadius",
                allowedStyles: ["off", "soft", "glow", "chartreuse"],
                durationBounds: MineralMetricBounds(min: 0.1, default: 0.62, max: 2.8),
                dimensionBounds: MineralMetricBounds(min: 0.8, default: 5.2, max: 22.0),
                opacityBounds: MineralMetricBounds(min: 0.16, default: 0.88, max: 1.0),
                minComboBounds: MineralMetricBounds(min: 1, default: 2, max: 24)
            )
        case .cacoxeniteTileVeil:
            return MineralVisualEffectSpec(
                storageKey: "com.puzzlegame.cacoxeniteTileVeilPreferences.v1",
                metricName: "veilDepth",
                allowedStyles: ["off", "subtle", "veil", "amber"],
                durationBounds: MineralMetricBounds(min: 0.1, default: 0.54, max: 2.6),
                dimensionBounds: MineralMetricBounds(min: 0.5, default: 4.4, max: 18.0),
                opacityBounds: MineralMetricBounds(min: 0.15, default: 0.85, max: 1.0),
                minComboBounds: MineralMetricBounds(min: 1, default: 2, max: 22)
            )
        case .caledoniteHintArc:
            return MineralVisualEffectSpec(
                storageKey: "com.puzzlegame.caledoniteHintArcPreferences.v1",
                metricName: "arcWidth",
                allowedStyles: ["off", "fine", "arc", "teal"],
                durationBounds: MineralMetricBounds(min: 0.1, default: 0.57, max: 2.7),
                dimensionBounds: MineralMetricBounds(min: 0.6, default: 3.8, max: 16.0),
                opacityBounds: MineralMetricBounds(min: 0.18, default: 0.9, max: 1.0),
                minComboBounds: MineralMetricBounds(min: 1, default: 2, max: 25)
            )
        case .carletoniteComboGlow:
            return MineralVisualEffectSpec(
                storageKey: "com.puzzlegame.carletoniteComboGlowPreferences.v1",
                metricName: "glowSpread",
                allowedStyles: ["off", "gentle", "glow", "cyan"],
                durationBounds: MineralMetricBounds(min: 0.1, default: 0.61, max: 2.9),
                dimensionBounds: MineralMetricBounds(min: 0.7, default: 5.0, max: 21.0),
                opacityBounds: MineralMetricBounds(min: 0.17, default: 0.89, max: 1.0),
                minComboBounds: MineralMetricBounds(min: 1, default: 2, max: 26)
            )
        case .cavansiteMatchRim:
            return MineralVisualEffectSpec(
                storageKey: "com.puzzlegame.cavansiteMatchRimPreferences.v1",
                metricName: "rimThickness",
                allowedStyles: ["off", "thin", "rim", "azure"],
                durationBounds: MineralMetricBounds(min: 0.1, default: 0.56, max: 2.7),
                dimensionBounds: MineralMetricBounds(min: 0.5, default: 3.6, max: 15.0),
                opacityBounds: MineralMetricBounds(min: 0.16, default: 0.87, max: 1.0),
                minComboBounds: MineralMetricBounds(min: 1, default: 2, max: 24)
            )
        case .ceruleiteScoreHalo:
            return MineralVisualEffectSpec(
                storageKey: "com.puzzlegame.ceruleiteScoreHaloPreferences.v1",
                metricName: "haloRadius",
                allowedStyles: ["off", "quiet", "halo", "sky"],
                durationBounds: MineralMetricBounds(min: 0.1, default: 0.63, max: 2.8),
                dimensionBounds: MineralMetricBounds(min: 0.6, default: 4.9, max: 19.0),
                opacityBounds: MineralMetricBounds(min: 0.19, default: 0.92, max: 1.0),
                minComboBounds: MineralMetricBounds(min: 1, default: 2, max: 28)
            )
        case .chioliteBoardMist:
            return MineralVisualEffectSpec(
                storageKey: "com.puzzlegame.chioliteBoardMistPreferences.v1",
                metricName: "mistSpread",
                allowedStyles: ["off", "calm", "mist", "frost"],
                durationBounds: MineralMetricBounds(min: 0.1, default: 0.58, max: 2.8),
                dimensionBounds: MineralMetricBounds(min: 0.6, default: 4.6, max: 20.0),
                opacityBounds: MineralMetricBounds(min: 0.15, default: 0.86, max: 1.0),
                minComboBounds: MineralMetricBounds(min: 1, default: 2, max: 24)
            )
        case .chondroditeTileGloss:
            return MineralVisualEffectSpec(
                storageKey: "com.puzzlegame.chondroditeTileGlossPreferences.v1",
                metricName: "glossRadius",
                allowedStyles: ["off", "satin", "gloss", "ochre"],
                durationBounds: MineralMetricBounds(min: 0.1, default: 0.55, max: 2.6),
                dimensionBounds: MineralMetricBounds(min: 0.5, default: 4.2, max: 17.0),
                opacityBounds: MineralMetricBounds(min: 0.18, default: 0.88, max: 1.0),
                minComboBounds: MineralMetricBounds(min: 1, default: 2, max: 23)
            )
        case .clinochloreHintPulse:
            return MineralVisualEffectSpec(
                storageKey: "com.puzzlegame.clinochloreHintPulsePreferences.v1",
                metricName: "pulseRadius",
                allowedStyles: ["off", "soft", "pulse", "jade"],
                durationBounds: MineralMetricBounds(min: 0.1, default: 0.6, max: 2.9),
                dimensionBounds: MineralMetricBounds(min: 0.7, default: 4.8, max: 19.0),
                opacityBounds: MineralMetricBounds(min: 0.17, default: 0.9, max: 1.0),
                minComboBounds: MineralMetricBounds(min: 1, default: 2, max: 26)
            )
        case .clinozoisiteBoardSheen:
            return MineralVisualEffectSpec(
                storageKey: "com.puzzlegame.clinozoisiteBoardSheenPreferences.v1",
                metricName: "sheenWidth",
                allowedStyles: ["off", "muted", "sheen", "olive"],
                durationBounds: MineralMetricBounds(min: 0.1, default: 0.59, max: 2.8),
                dimensionBounds: MineralMetricBounds(min: 0.6, default: 4.5, max: 19.0),
                opacityBounds: MineralMetricBounds(min: 0.16, default: 0.87, max: 1.0),
                minComboBounds: MineralMetricBounds(min: 1, default: 2, max: 25)
            )
        case .crandalliteScoreGlow:
            return MineralVisualEffectSpec(
                storageKey: "com.puzzlegame.crandalliteScoreGlowPreferences.v1",
                metricName: "glowSpread",
                allowedStyles: ["off", "warm", "glow", "ivory"],
                durationBounds: MineralMetricBounds(min: 0.1, default: 0.61, max: 2.9),
                dimensionBounds: MineralMetricBounds(min: 0.7, default: 4.9, max: 21.0),
                opacityBounds: MineralMetricBounds(min: 0.18, default: 0.91, max: 1.0),
                minComboBounds: MineralMetricBounds(min: 1, default: 2, max: 27)
            )
        case .creediteComboEdge:
            return MineralVisualEffectSpec(
                storageKey: "com.puzzlegame.creediteComboEdgePreferences.v1",
                metricName: "edgeWidth",
                allowedStyles: ["off", "crisp", "edge", "peach"],
                durationBounds: MineralMetricBounds(min: 0.1, default: 0.56, max: 2.7),
                dimensionBounds: MineralMetricBounds(min: 0.6, default: 3.9, max: 16.0),
                opacityBounds: MineralMetricBounds(min: 0.17, default: 0.89, max: 1.0),
                minComboBounds: MineralMetricBounds(min: 1, default: 2, max: 24)
            )
        }
    }
}

public struct MineralVisualEffectSettings: Codable, Sendable, Equatable {
    public var isEnabled: Bool
    public var style: String
    public var durationSeconds: Double
    public var dimension: Double
    public var opacity: Double
    public var minComboCount: Int
    public var respectsReduceMotion: Bool

    public init(
        isEnabled: Bool,
        style: String,
        durationSeconds: Double,
        dimension: Double,
        opacity: Double,
        minComboCount: Int,
        respectsReduceMotion: Bool
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationSeconds = durationSeconds
        self.dimension = dimension
        self.opacity = opacity
        self.minComboCount = minComboCount
        self.respectsReduceMotion = respectsReduceMotion
    }

    public func normalized(for spec: MineralVisualEffectSpec) -> MineralVisualEffectSettings {
        MineralVisualEffectSettings(
            isEnabled: isEnabled,
            style: spec.normalizeStyle(style),
            durationSeconds: spec.clampDouble(durationSeconds, bounds: spec.durationBounds),
            dimension: spec.clampDouble(dimension, bounds: spec.dimensionBounds),
            opacity: spec.clampDouble(opacity, bounds: spec.opacityBounds),
            minComboCount: spec.clampInt(minComboCount, bounds: spec.minComboBounds),
            respectsReduceMotion: respectsReduceMotion
        )
    }

    public func resolvedPlan(
        for spec: MineralVisualEffectSpec,
        comboCount: Int,
        scaleMultiplier: Double,
        isReduceMotionEnabled: Bool
    ) -> MineralVisualEffectPlan {
        let clamped = normalized(for: spec)
        guard clamped.isEnabled, clamped.style != spec.offStyle, comboCount >= clamped.minComboCount else {
            return MineralVisualEffectPlan(
                isVisible: false,
                style: spec.offStyle,
                durationSeconds: 0.0,
                dimension: 0.0,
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

        let resolvedDimension = spec.clampDouble(clamped.dimension * safeMultiplier, bounds: spec.dimensionBounds)

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            return MineralVisualEffectPlan(
                isVisible: true,
                style: spec.defaultStyle,
                durationSeconds: 0.0,
                dimension: clamped.dimension,
                opacity: clamped.opacity
            )
        }

        return MineralVisualEffectPlan(
            isVisible: true,
            style: clamped.style,
            durationSeconds: clamped.durationSeconds,
            dimension: resolvedDimension,
            opacity: clamped.opacity
        )
    }
}

public struct MineralVisualEffectPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: String
    public let durationSeconds: Double
    public let dimension: Double
    public let opacity: Double

    public init(
        isVisible: Bool,
        style: String,
        durationSeconds: Double,
        dimension: Double,
        opacity: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.durationSeconds = Self.sanitizeNonNegativeFinite(durationSeconds)
        self.dimension = Self.sanitizeNonNegativeFinite(dimension)
        self.opacity = Self.sanitizeNonNegativeFinite(opacity)
    }

    private static func sanitizeNonNegativeFinite(_ value: Double) -> Double {
        guard value.isFinite, value > 0.0 else {
            return 0.0
        }
        return value
    }
}

private struct PartialMineralVisualEffectPayload: Decodable {
    let isEnabled: Bool?
    let style: String?
    let durationSeconds: Double?
    let dimension: Double?
    let opacity: Double?
    let minComboCount: Int?
    let respectsReduceMotion: Bool?
}

public final class MineralVisualEffectPreferences: @unchecked Sendable {
    public let effectID: MineralVisualEffectID
    public let spec: MineralVisualEffectSpec

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        id: MineralVisualEffectID,
        userDefaults: UserDefaults = .standard,
        storageKey: String? = nil
    ) {
        self.effectID = id
        self.spec = id.spec
        self.userDefaults = userDefaults
        self.key = storageKey ?? id.spec.storageKey
    }

    public func load() -> MineralVisualEffectSettings {
        let fallback = spec.defaultSettings()
        guard let data = userDefaults.data(forKey: key),
              let payload = try? decoder.decode(PartialMineralVisualEffectPayload.self, from: data) else {
            return fallback
        }
        let merged = MineralVisualEffectSettings(
            isEnabled: payload.isEnabled ?? fallback.isEnabled,
            style: payload.style ?? fallback.style,
            durationSeconds: payload.durationSeconds ?? fallback.durationSeconds,
            dimension: payload.dimension ?? fallback.dimension,
            opacity: payload.opacity ?? fallback.opacity,
            minComboCount: payload.minComboCount ?? fallback.minComboCount,
            respectsReduceMotion: payload.respectsReduceMotion ?? fallback.respectsReduceMotion
        )
        return merged.normalized(for: spec)
    }

    @discardableResult
    public func save(_ settings: MineralVisualEffectSettings) -> Result<Void, MineralVisualEffectError> {
        let normalized = settings.normalized(for: spec)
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
