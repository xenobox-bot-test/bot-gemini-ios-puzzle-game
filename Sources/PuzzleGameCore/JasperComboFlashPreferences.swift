import Foundation

public enum JasperComboFlashStyle: String, Codable, CaseIterable, Sendable, Equatable {
    case off
    case frame
    case cornerBurst
    case softWash
}

public enum JasperComboFlashError: Error, Sendable, Equatable {
    case storageEncodingFailed
    case storageWriteFailed
}

public struct JasperComboFlashSettings: Codable, Sendable, Equatable {
    public static let defaultMinComboCount: Int = 3
    public static let minAllowedComboCount: Int = 2
    public static let maxAllowedComboCount: Int = 12

    public static let defaultPeakOpacity: Double = 0.45
    public static let minPeakOpacity: Double = 0.05
    public static let maxPeakOpacity: Double = 0.9

    public static let defaultDurationMs: Double = 190.0
    public static let minDurationMs: Double = 70.0
    public static let maxDurationMs: Double = 450.0

    public static let defaultEdgeWidthPoints: Double = 6.0
    public static let minEdgeWidthPoints: Double = 1.0
    public static let maxEdgeWidthPoints: Double = 24.0

    public var isEnabled: Bool
    public var style: JasperComboFlashStyle
    public var minComboCount: Int
    public var peakOpacity: Double
    public var durationMs: Double
    public var edgeWidthPoints: Double
    public var respectsReduceMotion: Bool
    public var dimsWithLowBattery: Bool

    public init(
        isEnabled: Bool = true,
        style: JasperComboFlashStyle = .frame,
        minComboCount: Int = Self.defaultMinComboCount,
        peakOpacity: Double = Self.defaultPeakOpacity,
        durationMs: Double = Self.defaultDurationMs,
        edgeWidthPoints: Double = Self.defaultEdgeWidthPoints,
        respectsReduceMotion: Bool = true,
        dimsWithLowBattery: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.minComboCount = Self.clampMinComboCount(minComboCount)
        self.peakOpacity = Self.clampPeakOpacity(peakOpacity)
        self.durationMs = Self.clampDurationMs(durationMs)
        self.edgeWidthPoints = Self.clampEdgeWidthPoints(edgeWidthPoints)
        self.respectsReduceMotion = respectsReduceMotion
        self.dimsWithLowBattery = dimsWithLowBattery
    }

    public static func clampMinComboCount(_ value: Int) -> Int {
        min(max(value, minAllowedComboCount), maxAllowedComboCount)
    }

    public static func clampPeakOpacity(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxPeakOpacity }
            if value == -.infinity { return minPeakOpacity }
            return defaultPeakOpacity
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minPeakOpacity), maxPeakOpacity)
    }

    public static func clampDurationMs(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxDurationMs }
            if value == -.infinity { return minDurationMs }
            return defaultDurationMs
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minDurationMs), maxDurationMs)
    }

    public static func clampEdgeWidthPoints(_ value: Double) -> Double {
        guard value.isFinite else {
            if value == .infinity { return maxEdgeWidthPoints }
            if value == -.infinity { return minEdgeWidthPoints }
            return defaultEdgeWidthPoints
        }
        let normalized = value == 0.0 ? 0.0 : value
        return min(max(normalized, minEdgeWidthPoints), maxEdgeWidthPoints)
    }

    public func normalized() -> JasperComboFlashSettings {
        JasperComboFlashSettings(
            isEnabled: isEnabled,
            style: style,
            minComboCount: minComboCount,
            peakOpacity: peakOpacity,
            durationMs: durationMs,
            edgeWidthPoints: edgeWidthPoints,
            respectsReduceMotion: respectsReduceMotion,
            dimsWithLowBattery: dimsWithLowBattery
        )
    }

    public func resolvedFlash(
        comboCount: Int,
        intensityScale: Double,
        isReduceMotionEnabled: Bool,
        isLowPowerModeEnabled: Bool
    ) -> JasperComboFlashPlan {
        let clamped = normalized()
        guard clamped.isEnabled, clamped.style != .off, comboCount >= clamped.minComboCount else {
            return JasperComboFlashPlan(
                isVisible: false,
                style: .off,
                opacity: 0.0,
                durationMs: 0.0,
                edgeWidthPoints: 0.0
            )
        }

        let safeScale: Double
        if intensityScale.isFinite {
            let positive = min(max(intensityScale, 0.25), 2.0)
            safeScale = positive == 0.0 ? 0.25 : positive
        } else if intensityScale == .infinity {
            safeScale = 2.0
        } else {
            safeScale = 1.0
        }

        let comboBoost = min(1.0 + Double(comboCount - clamped.minComboCount) * 0.08, 1.5)
        var resolvedOpacity = Self.clampPeakOpacity(clamped.peakOpacity * safeScale * comboBoost)
        var resolvedDuration = clamped.durationMs
        var resolvedStyle = clamped.style

        if clamped.dimsWithLowBattery && isLowPowerModeEnabled {
            resolvedOpacity = Self.clampPeakOpacity(resolvedOpacity * 0.6)
        }

        if clamped.respectsReduceMotion && isReduceMotionEnabled {
            resolvedStyle = .frame
            resolvedOpacity = min(resolvedOpacity, 0.25)
            resolvedDuration = min(resolvedDuration, 130.0)
        }

        return JasperComboFlashPlan(
            isVisible: true,
            style: resolvedStyle,
            opacity: resolvedOpacity,
            durationMs: resolvedDuration,
            edgeWidthPoints: clamped.edgeWidthPoints
        )
    }
}

public struct JasperComboFlashPlan: Sendable, Equatable {
    public let isVisible: Bool
    public let style: JasperComboFlashStyle
    public let opacity: Double
    public let durationMs: Double
    public let edgeWidthPoints: Double

    public init(
        isVisible: Bool,
        style: JasperComboFlashStyle,
        opacity: Double,
        durationMs: Double,
        edgeWidthPoints: Double
    ) {
        self.isVisible = isVisible
        self.style = style
        self.opacity = opacity == 0.0 ? 0.0 : opacity
        self.durationMs = durationMs == 0.0 ? 0.0 : durationMs
        self.edgeWidthPoints = edgeWidthPoints == 0.0 ? 0.0 : edgeWidthPoints
    }
}

public final class JasperComboFlashPreferences: @unchecked Sendable {
    public static let storageKey = "com.puzzlegame.jasperComboFlashPreferences.v1"

    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = JasperComboFlashPreferences.storageKey
    ) {
        self.userDefaults = userDefaults
        self.key = storageKey
    }

    public func load() -> JasperComboFlashSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(JasperComboFlashSettings.self, from: data) else {
            return JasperComboFlashSettings()
        }
        return decoded.normalized()
    }

    @discardableResult
    public func save(_ settings: JasperComboFlashSettings) -> Result<Void, JasperComboFlashError> {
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
