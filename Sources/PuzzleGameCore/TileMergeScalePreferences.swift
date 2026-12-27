import Foundation

public enum TileMergeScaleBounds {
    public static let minPeakScalePercent: Int = 105
    public static let maxPeakScalePercent: Int = 140
    public static let defaultPeakScalePercent: Int = 118
    public static let minDurationMs: Int = 80
    public static let maxDurationMs: Int = 350
    public static let defaultDurationMs: Int = 160

    public static func isValidPeakScalePercent(_ value: Int) -> Bool {
        value >= minPeakScalePercent && value <= maxPeakScalePercent
    }

    public static func clampPeakScalePercent(_ value: Int) -> Int {
        Swift.min(maxPeakScalePercent, Swift.max(minPeakScalePercent, value))
    }

    public static func isValidDurationMs(_ value: Int) -> Bool {
        value >= minDurationMs && value <= maxDurationMs
    }

    public static func clampDurationMs(_ value: Int) -> Int {
        Swift.min(maxDurationMs, Swift.max(minDurationMs, value))
    }
}

public enum TileMergeScaleStyle: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case subtle
    case bouncy
    case snappy

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .subtle:
            return "Subtle"
        case .bouncy:
            return "Bouncy"
        case .snappy:
            return "Snappy"
        }
    }
}

public struct TileMergeScalePreferencesSnapshot: Codable, Equatable, Sendable {
    public let style: TileMergeScaleStyle
    public let peakScalePercent: Int
    public let durationMs: Int
    public let dampenInLowPowerMode: Bool
    public let includeSparklePulse: Bool

    public init(
        style: TileMergeScaleStyle = .bouncy,
        peakScalePercent: Int = TileMergeScaleBounds.defaultPeakScalePercent,
        durationMs: Int = TileMergeScaleBounds.defaultDurationMs,
        dampenInLowPowerMode: Bool = true,
        includeSparklePulse: Bool = true
    ) {
        self.style = style
        self.peakScalePercent = TileMergeScaleBounds.clampPeakScalePercent(peakScalePercent)
        self.durationMs = TileMergeScaleBounds.clampDurationMs(durationMs)
        self.dampenInLowPowerMode = dampenInLowPowerMode
        self.includeSparklePulse = includeSparklePulse
    }

    public static let `default` = TileMergeScalePreferencesSnapshot()

    public func effectivePeakScale(baseScale: Double = 1.0, isLowPowerMode: Bool) -> Double {
        guard baseScale.isFinite, baseScale > 0 else {
            return 1.0
        }
        let delta = Double(peakScalePercent - 100) / 100.0
        let multiplier: Double = (dampenInLowPowerMode && isLowPowerMode) ? 0.5 : (style == .subtle ? 0.7 : 1.0)
        let scaled = baseScale * (1.0 + delta * multiplier)
        return scaled.isFinite ? scaled : baseScale
    }

    public func validated() -> TileMergeScalePreferencesSnapshot {
        TileMergeScalePreferencesSnapshot(
            style: style,
            peakScalePercent: peakScalePercent,
            durationMs: durationMs,
            dampenInLowPowerMode: dampenInLowPowerMode,
            includeSparklePulse: includeSparklePulse
        )
    }

    private enum CodingKeys: String, CodingKey {
        case style
        case peakScalePercent
        case durationMs
        case dampenInLowPowerMode
        case includeSparklePulse
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let style = try container.decodeIfPresent(TileMergeScaleStyle.self, forKey: .style) ?? .bouncy
        let peak = try container.decodeIfPresent(Int.self, forKey: .peakScalePercent)
            ?? TileMergeScaleBounds.defaultPeakScalePercent
        let duration = try container.decodeIfPresent(Int.self, forKey: .durationMs)
            ?? TileMergeScaleBounds.defaultDurationMs
        let dampen = try container.decodeIfPresent(Bool.self, forKey: .dampenInLowPowerMode) ?? true
        let sparkle = try container.decodeIfPresent(Bool.self, forKey: .includeSparklePulse) ?? true

        guard TileMergeScaleBounds.isValidPeakScalePercent(peak) else {
            throw DecodingError.dataCorruptedError(
                forKey: .peakScalePercent,
                in: container,
                debugDescription: "peakScalePercent out of bounds"
            )
        }
        guard TileMergeScaleBounds.isValidDurationMs(duration) else {
            throw DecodingError.dataCorruptedError(
                forKey: .durationMs,
                in: container,
                debugDescription: "durationMs out of bounds"
            )
        }

        self.init(
            style: style,
            peakScalePercent: peak,
            durationMs: duration,
            dampenInLowPowerMode: dampen,
            includeSparklePulse: sparkle
        )
    }
}

public enum TileMergeScalePreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed(String)

    public var userMessage: String {
        switch self {
        case .corruptedData:
            return "Saved merge scale settings could not be read."
        case .saveFailed(let detail):
            return "Could not save merge scale settings: \(detail)"
        }
    }
}

public protocol TileMergeScalePreferencesStore: AnyObject {
    func load() -> Result<TileMergeScalePreferencesSnapshot?, TileMergeScalePreferencesError>
    func save(_ snapshot: TileMergeScalePreferencesSnapshot) -> Result<Void, TileMergeScalePreferencesError>
    func clear() -> Result<Void, TileMergeScalePreferencesError>
}

public final class InMemoryTileMergeScalePreferencesStore: TileMergeScalePreferencesStore {
    public private(set) var stored: TileMergeScalePreferencesSnapshot?
    public private(set) var saveCallCount: Int = 0
    public private(set) var clearCallCount: Int = 0
    public var nextLoadError: TileMergeScalePreferencesError?
    public var nextSaveError: TileMergeScalePreferencesError?
    public var nextClearError: TileMergeScalePreferencesError?

    public init(initial: TileMergeScalePreferencesSnapshot? = nil) {
        self.stored = initial
    }

    public func load() -> Result<TileMergeScalePreferencesSnapshot?, TileMergeScalePreferencesError> {
        if let error = nextLoadError {
            nextLoadError = nil
            return .failure(error)
        }
        return .success(stored?.validated())
    }

    public func save(_ snapshot: TileMergeScalePreferencesSnapshot) -> Result<Void, TileMergeScalePreferencesError> {
        saveCallCount += 1
        if let error = nextSaveError {
            nextSaveError = nil
            return .failure(error)
        }
        stored = snapshot.validated()
        return .success(())
    }

    public func clear() -> Result<Void, TileMergeScalePreferencesError> {
        clearCallCount += 1
        if let error = nextClearError {
            nextClearError = nil
            return .failure(error)
        }
        stored = nil
        return .success(())
    }
}

public final class UserDefaultsTileMergeScalePreferencesStore: TileMergeScalePreferencesStore {
    public static let defaultStorageKey = "com.puzzlegame.tileMergeScalePreferences.v1"

    private let defaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        defaults: UserDefaults = .standard,
        storageKey: String = UserDefaultsTileMergeScalePreferencesStore.defaultStorageKey
    ) {
        self.defaults = defaults
        self.storageKey = storageKey
    }

    public func load() -> Result<TileMergeScalePreferencesSnapshot?, TileMergeScalePreferencesError> {
        guard let data = defaults.data(forKey: storageKey) else {
            return .success(nil)
        }
        do {
            let decoded = try decoder.decode(TileMergeScalePreferencesSnapshot.self, from: data)
            return .success(decoded.validated())
        } catch {
            return .failure(.corruptedData)
        }
    }

    public func save(_ snapshot: TileMergeScalePreferencesSnapshot) -> Result<Void, TileMergeScalePreferencesError> {
        do {
            let data = try encoder.encode(snapshot.validated())
            defaults.set(data, forKey: storageKey)
            return .success(())
        } catch {
            return .failure(.saveFailed(error.localizedDescription))
        }
    }

    public func clear() -> Result<Void, TileMergeScalePreferencesError> {
        defaults.removeObject(forKey: storageKey)
        return .success(())
    }
}

@MainActor
public final class TileMergeScalePreferencesController: ObservableObject {
    @Published public private(set) var snapshot: TileMergeScalePreferencesSnapshot
    @Published public private(set) var error: TileMergeScalePreferencesError?

    private let store: TileMergeScalePreferencesStore

    public init(store: TileMergeScalePreferencesStore = InMemoryTileMergeScalePreferencesStore()) {
        self.store = store
        switch store.load() {
        case .success(let loaded):
            self.snapshot = loaded?.validated() ?? .default
            self.error = nil
        case .failure(let loadError):
            self.snapshot = .default
            self.error = loadError
        }
    }

    @discardableResult
    public func setStyle(_ style: TileMergeScaleStyle) -> Bool {
        apply(
            TileMergeScalePreferencesSnapshot(
                style: style,
                peakScalePercent: snapshot.peakScalePercent,
                durationMs: snapshot.durationMs,
                dampenInLowPowerMode: snapshot.dampenInLowPowerMode,
                includeSparklePulse: snapshot.includeSparklePulse
            )
        )
    }

    @discardableResult
    public func setPeakScalePercent(_ percent: Int) -> Bool {
        apply(
            TileMergeScalePreferencesSnapshot(
                style: snapshot.style,
                peakScalePercent: percent,
                durationMs: snapshot.durationMs,
                dampenInLowPowerMode: snapshot.dampenInLowPowerMode,
                includeSparklePulse: snapshot.includeSparklePulse
            )
        )
    }

    @discardableResult
    public func setDurationMs(_ ms: Int) -> Bool {
        apply(
            TileMergeScalePreferencesSnapshot(
                style: snapshot.style,
                peakScalePercent: snapshot.peakScalePercent,
                durationMs: ms,
                dampenInLowPowerMode: snapshot.dampenInLowPowerMode,
                includeSparklePulse: snapshot.includeSparklePulse
            )
        )
    }

    @discardableResult
    public func setDampenInLowPowerMode(_ enabled: Bool) -> Bool {
        apply(
            TileMergeScalePreferencesSnapshot(
                style: snapshot.style,
                peakScalePercent: snapshot.peakScalePercent,
                durationMs: snapshot.durationMs,
                dampenInLowPowerMode: enabled,
                includeSparklePulse: snapshot.includeSparklePulse
            )
        )
    }

    @discardableResult
    public func setIncludeSparklePulse(_ enabled: Bool) -> Bool {
        apply(
            TileMergeScalePreferencesSnapshot(
                style: snapshot.style,
                peakScalePercent: snapshot.peakScalePercent,
                durationMs: snapshot.durationMs,
                dampenInLowPowerMode: snapshot.dampenInLowPowerMode,
                includeSparklePulse: enabled
            )
        )
    }

    @discardableResult
    public func reset() -> Bool {
        switch store.clear() {
        case .success:
            snapshot = .default
            error = nil
            return true
        case .failure(let clearError):
            error = clearError
            return false
        }
    }

    public func dismissError() {
        error = nil
    }

    private func apply(_ candidate: TileMergeScalePreferencesSnapshot) -> Bool {
        let validated = candidate.validated()
        if validated == snapshot {
            error = nil
            return true
        }
        switch store.save(validated) {
        case .success:
            snapshot = validated
            error = nil
            return true
        case .failure(let saveError):
            error = saveError
            return false
        }
    }
}

#if canImport(SwiftUI)
import SwiftUI

public struct TileMergeScalePreferencesErrorBannerView: View {
    public let message: String
    public let onDismiss: () -> Void

    public init(message: String, onDismiss: @escaping () -> Void) {
        self.message = message
        self.onDismiss = onDismiss
    }

    public var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundColor(.orange)
            Text(message)
                .font(.footnote)
                .foregroundColor(.primary)
            Spacer()
            Button("Dismiss", action: onDismiss)
                .font(.footnote)
        }
        .padding(12)
        .background(Color.orange.opacity(0.12))
        .cornerRadius(10)
    }
}

public struct TileMergeScalePreferencesCardView: View {
    @ObservedObject public var controller: TileMergeScalePreferencesController

    public init(controller: TileMergeScalePreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let error = controller.error {
                TileMergeScalePreferencesErrorBannerView(
                    message: error.userMessage,
                    onDismiss: { controller.dismissError() }
                )
            }
            Picker(
                "Merge Scale Style",
                selection: Binding(
                    get: { controller.snapshot.style },
                    set: { _ = controller.setStyle($0) }
                )
            ) {
                ForEach(TileMergeScaleStyle.allCases) { option in
                    Text(option.displayName).tag(option)
                }
            }
            Stepper(
                "Peak Scale: \(controller.snapshot.peakScalePercent)%",
                value: Binding(
                    get: { controller.snapshot.peakScalePercent },
                    set: { _ = controller.setPeakScalePercent($0) }
                ),
                in: TileMergeScaleBounds.minPeakScalePercent...TileMergeScaleBounds.maxPeakScalePercent,
                step: 5
            )
            Stepper(
                "Duration: \(controller.snapshot.durationMs)ms",
                value: Binding(
                    get: { controller.snapshot.durationMs },
                    set: { _ = controller.setDurationMs($0) }
                ),
                in: TileMergeScaleBounds.minDurationMs...TileMergeScaleBounds.maxDurationMs,
                step: 20
            )
            Toggle(
                "Dampen in Low Power Mode",
                isOn: Binding(
                    get: { controller.snapshot.dampenInLowPowerMode },
                    set: { _ = controller.setDampenInLowPowerMode($0) }
                )
            )
            Toggle(
                "Include Sparkle Pulse",
                isOn: Binding(
                    get: { controller.snapshot.includeSparklePulse },
                    set: { _ = controller.setIncludeSparklePulse($0) }
                )
            )
        }
    }
}
#endif
