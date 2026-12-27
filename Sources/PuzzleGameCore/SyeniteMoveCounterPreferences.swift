import Foundation

public enum SyeniteCounterFormat: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case remaining
    case elapsed
    case both

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .remaining:
            return "Remaining"
        case .elapsed:
            return "Elapsed"
        case .both:
            return "Both"
        }
    }

    public var widthMultiplier: Double {
        switch self {
        case .remaining:
            return 1.0
        case .elapsed:
            return 1.0
        case .both:
            return 1.45
        }
    }
}

public enum SyeniteMoveCounterBounds {
    public static let minBadgeScale: Double = 0.75
    public static let maxBadgeScale: Double = 1.5
    public static let defaultBadgeScale: Double = 1.0

    public static let minLowMovesThreshold: Double = 1.0
    public static let maxLowMovesThreshold: Double = 20.0
    public static let defaultLowMovesThreshold: Double = 5.0

    public static let defaultCounterFormat: SyeniteCounterFormat = .remaining
    public static let defaultPulseOnLowMovesEnabled: Bool = true

    public static let maxRemainingMoves: Double = 999.0

    public static func isValidBadgeScale(_ value: Double) -> Bool {
        value.isFinite && value >= minBadgeScale && value <= maxBadgeScale
    }

    public static func clampBadgeScale(_ value: Double) -> Double {
        guard value.isFinite else { return defaultBadgeScale }
        let clamped = min(max(value, minBadgeScale), maxBadgeScale)
        return clamped == 0.0 ? 0.0 : clamped
    }

    public static func isValidLowMovesThreshold(_ value: Double) -> Bool {
        value.isFinite && value >= minLowMovesThreshold && value <= maxLowMovesThreshold
    }

    public static func clampLowMovesThreshold(_ value: Double) -> Double {
        guard value.isFinite else { return defaultLowMovesThreshold }
        let clamped = min(max(value, minLowMovesThreshold), maxLowMovesThreshold)
        return clamped == 0.0 ? 0.0 : clamped
    }
}

public struct SyeniteMoveCounterPreferencesSnapshot: Codable, Equatable, Sendable {
    public var counterFormat: SyeniteCounterFormat
    public var badgeScale: Double
    public var lowMovesThreshold: Double
    public var pulseOnLowMovesEnabled: Bool

    public static let `default` = SyeniteMoveCounterPreferencesSnapshot(
        counterFormat: SyeniteMoveCounterBounds.defaultCounterFormat,
        badgeScale: SyeniteMoveCounterBounds.defaultBadgeScale,
        lowMovesThreshold: SyeniteMoveCounterBounds.defaultLowMovesThreshold,
        pulseOnLowMovesEnabled: SyeniteMoveCounterBounds.defaultPulseOnLowMovesEnabled
    )

    public init(
        counterFormat: SyeniteCounterFormat = SyeniteMoveCounterBounds.defaultCounterFormat,
        badgeScale: Double = SyeniteMoveCounterBounds.defaultBadgeScale,
        lowMovesThreshold: Double = SyeniteMoveCounterBounds.defaultLowMovesThreshold,
        pulseOnLowMovesEnabled: Bool = SyeniteMoveCounterBounds.defaultPulseOnLowMovesEnabled
    ) {
        self.counterFormat = counterFormat
        self.badgeScale = SyeniteMoveCounterBounds.clampBadgeScale(badgeScale)
        self.lowMovesThreshold = SyeniteMoveCounterBounds.clampLowMovesThreshold(lowMovesThreshold)
        self.pulseOnLowMovesEnabled = pulseOnLowMovesEnabled
    }

    private enum CodingKeys: String, CodingKey {
        case counterFormat
        case badgeScale
        case lowMovesThreshold
        case pulseOnLowMovesEnabled
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let decodedFormat = try container.decode(SyeniteCounterFormat.self, forKey: .counterFormat)
        let decodedScale = try container.decode(Double.self, forKey: .badgeScale)
        let decodedThreshold = try container.decode(Double.self, forKey: .lowMovesThreshold)
        let decodedPulse = try container.decode(Bool.self, forKey: .pulseOnLowMovesEnabled)

        guard SyeniteMoveCounterBounds.isValidBadgeScale(decodedScale) else {
            throw DecodingError.dataCorruptedError(
                forKey: .badgeScale,
                in: container,
                debugDescription: "badgeScale must be finite and within [0.75, 1.5]."
            )
        }
        guard SyeniteMoveCounterBounds.isValidLowMovesThreshold(decodedThreshold) else {
            throw DecodingError.dataCorruptedError(
                forKey: .lowMovesThreshold,
                in: container,
                debugDescription: "lowMovesThreshold must be finite and within [1.0, 20.0]."
            )
        }

        self.counterFormat = decodedFormat
        self.badgeScale = decodedScale == 0.0 ? 0.0 : decodedScale
        self.lowMovesThreshold = decodedThreshold == 0.0 ? 0.0 : decodedThreshold
        self.pulseOnLowMovesEnabled = decodedPulse
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(counterFormat, forKey: .counterFormat)
        try container.encode(badgeScale == 0.0 ? 0.0 : badgeScale, forKey: .badgeScale)
        try container.encode(lowMovesThreshold == 0.0 ? 0.0 : lowMovesThreshold, forKey: .lowMovesThreshold)
        try container.encode(pulseOnLowMovesEnabled, forKey: .pulseOnLowMovesEnabled)
    }

    public func effectiveWidthPoints(baseWidthPoints: Double) -> Double {
        guard baseWidthPoints.isFinite, baseWidthPoints > 0.0 else { return 0.0 }
        let safeScale = SyeniteMoveCounterBounds.clampBadgeScale(badgeScale)
        let result = baseWidthPoints * safeScale * counterFormat.widthMultiplier
        guard result.isFinite, result > 0.0 else { return 0.0 }
        return result == 0.0 ? 0.0 : result
    }

    public func effectiveBadgeScale(remainingMoves: Double) -> Double {
        let baseScale = SyeniteMoveCounterBounds.clampBadgeScale(badgeScale)
        guard pulseOnLowMovesEnabled else {
            return baseScale
        }
        let safeRemaining: Double
        if remainingMoves == .infinity {
            safeRemaining = SyeniteMoveCounterBounds.maxRemainingMoves
        } else if remainingMoves == -.infinity {
            safeRemaining = 0.0
        } else if remainingMoves.isFinite {
            safeRemaining = min(max(remainingMoves, 0.0), SyeniteMoveCounterBounds.maxRemainingMoves)
        } else {
            return baseScale
        }
        let threshold = SyeniteMoveCounterBounds.clampLowMovesThreshold(lowMovesThreshold)
        let boosted = safeRemaining <= threshold ? baseScale * 1.15 : baseScale
        guard boosted.isFinite else { return baseScale }
        return boosted == 0.0 ? 0.0 : boosted
    }
}

public enum SyeniteMoveCounterPreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed(String)

    public var message: String {
        switch self {
        case .corruptedData:
            return "Saved move counter preferences are corrupted."
        case .saveFailed(let reason):
            return "Failed to save move counter preferences: \(reason)"
        }
    }
}

public protocol SyeniteMoveCounterPreferencesStore: Sendable {
    func load() -> Result<SyeniteMoveCounterPreferencesSnapshot, SyeniteMoveCounterPreferencesError>
    func save(_ snapshot: SyeniteMoveCounterPreferencesSnapshot) -> Result<Void, SyeniteMoveCounterPreferencesError>
    func clear() -> Result<Void, SyeniteMoveCounterPreferencesError>
}

public final class UserDefaultsSyeniteMoveCounterPreferencesStore: SyeniteMoveCounterPreferencesStore, @unchecked Sendable {
    public static let defaultStorageKey = "com.puzzlegame.syeniteMoveCounterPreferences.v1"

    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = UserDefaultsSyeniteMoveCounterPreferencesStore.defaultStorageKey
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() -> Result<SyeniteMoveCounterPreferencesSnapshot, SyeniteMoveCounterPreferencesError> {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return .success(.default)
        }
        do {
            let decoded = try decoder.decode(SyeniteMoveCounterPreferencesSnapshot.self, from: data)
            return .success(decoded)
        } catch {
            return .failure(.corruptedData)
        }
    }

    public func save(_ snapshot: SyeniteMoveCounterPreferencesSnapshot) -> Result<Void, SyeniteMoveCounterPreferencesError> {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: storageKey)
            return .success(())
        } catch {
            return .failure(.saveFailed(error.localizedDescription))
        }
    }

    public func clear() -> Result<Void, SyeniteMoveCounterPreferencesError> {
        userDefaults.removeObject(forKey: storageKey)
        return .success(())
    }
}

public final class InMemorySyeniteMoveCounterPreferencesStore: SyeniteMoveCounterPreferencesStore, @unchecked Sendable {
    private let lock = NSLock()
    private var snapshot: SyeniteMoveCounterPreferencesSnapshot?
    private var forcedLoadError: SyeniteMoveCounterPreferencesError?
    private var forcedSaveError: SyeniteMoveCounterPreferencesError?

    public init(initialSnapshot: SyeniteMoveCounterPreferencesSnapshot? = nil) {
        self.snapshot = initialSnapshot
    }

    public func setForcedLoadError(_ error: SyeniteMoveCounterPreferencesError?) {
        lock.lock()
        defer { lock.unlock() }
        forcedLoadError = error
    }

    public func setForcedSaveError(_ error: SyeniteMoveCounterPreferencesError?) {
        lock.lock()
        defer { lock.unlock() }
        forcedSaveError = error
    }

    public func load() -> Result<SyeniteMoveCounterPreferencesSnapshot, SyeniteMoveCounterPreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        if let error = forcedLoadError {
            return .failure(error)
        }
        return .success(snapshot ?? .default)
    }

    public func save(_ snapshot: SyeniteMoveCounterPreferencesSnapshot) -> Result<Void, SyeniteMoveCounterPreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        if let error = forcedSaveError {
            return .failure(error)
        }
        self.snapshot = snapshot
        return .success(())
    }

    public func clear() -> Result<Void, SyeniteMoveCounterPreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        if let error = forcedSaveError {
            return .failure(error)
        }
        snapshot = nil
        return .success(())
    }
}

#if canImport(Combine) && canImport(SwiftUI)
import Combine
import SwiftUI

@MainActor
public final class SyeniteMoveCounterPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: SyeniteMoveCounterPreferencesSnapshot
    @Published public private(set) var error: SyeniteMoveCounterPreferencesError?

    private let store: SyeniteMoveCounterPreferencesStore

    public init(store: SyeniteMoveCounterPreferencesStore = UserDefaultsSyeniteMoveCounterPreferencesStore()) {
        self.store = store
        switch store.load() {
        case .success(let loaded):
            self.snapshot = loaded
            self.error = nil
        case .failure(let loadError):
            self.snapshot = .default
            self.error = loadError
        }
    }

    public func setCounterFormat(_ format: SyeniteCounterFormat) {
        var next = snapshot
        next.counterFormat = format
        persist(next)
    }

    public func setBadgeScale(_ scale: Double) {
        var next = snapshot
        next.badgeScale = SyeniteMoveCounterBounds.clampBadgeScale(scale)
        persist(next)
    }

    public func setLowMovesThreshold(_ threshold: Double) {
        var next = snapshot
        next.lowMovesThreshold = SyeniteMoveCounterBounds.clampLowMovesThreshold(threshold)
        persist(next)
    }

    public func setPulseOnLowMovesEnabled(_ enabled: Bool) {
        var next = snapshot
        next.pulseOnLowMovesEnabled = enabled
        persist(next)
    }

    public func reset() {
        switch store.clear() {
        case .success:
            snapshot = .default
            error = nil
        case .failure(let clearError):
            error = clearError
        }
    }

    public func dismissError() {
        error = nil
    }

    private func persist(_ next: SyeniteMoveCounterPreferencesSnapshot) {
        switch store.save(next) {
        case .success:
            snapshot = next
            error = nil
        case .failure(let saveError):
            error = saveError
        }
    }
}

public struct SyeniteMoveCounterErrorBannerView: View {
    public let error: SyeniteMoveCounterPreferencesError
    public let onDismiss: () -> Void

    public init(error: SyeniteMoveCounterPreferencesError, onDismiss: @escaping () -> Void) {
        self.error = error
        self.onDismiss = onDismiss
    }

    public var body: some View {
        HStack {
            Text(error.message)
                .font(.footnote)
                .foregroundColor(.red)
            Spacer()
            Button("Dismiss", action: onDismiss)
                .font(.footnote)
        }
        .padding(8)
        .background(Color.red.opacity(0.1))
        .cornerRadius(8)
    }
}

public struct SyeniteMoveCounterPreferencesCardView: View {
    @ObservedObject public var controller: SyeniteMoveCounterPreferencesController

    public init(controller: SyeniteMoveCounterPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Move Counter")
                .font(.headline)

            if let error = controller.error {
                SyeniteMoveCounterErrorBannerView(error: error) {
                    controller.dismissError()
                }
            }

            Picker(
                "Format",
                selection: Binding(
                    get: { controller.snapshot.counterFormat },
                    set: { controller.setCounterFormat($0) }
                )
            ) {
                ForEach(SyeniteCounterFormat.allCases) { format in
                    Text(format.displayName).tag(format)
                }
            }
            .pickerStyle(.segmented)

            VStack(alignment: .leading, spacing: 4) {
                Text("Scale: \(Int((controller.snapshot.badgeScale * 100.0).rounded()))%")
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.badgeScale },
                        set: { controller.setBadgeScale($0) }
                    ),
                    in: SyeniteMoveCounterBounds.minBadgeScale...SyeniteMoveCounterBounds.maxBadgeScale
                )
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("Low-moves warning: \(Int(controller.snapshot.lowMovesThreshold.rounded()))")
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.lowMovesThreshold },
                        set: { controller.setLowMovesThreshold($0) }
                    ),
                    in: SyeniteMoveCounterBounds.minLowMovesThreshold...SyeniteMoveCounterBounds.maxLowMovesThreshold
                )
            }

            Toggle(
                "Pulse on low moves",
                isOn: Binding(
                    get: { controller.snapshot.pulseOnLowMovesEnabled },
                    set: { controller.setPulseOnLowMovesEnabled($0) }
                )
            )

            Button("Reset to Default") {
                controller.reset()
            }
            .font(.subheadline)
        }
        .padding()
        .background(Color.secondary.opacity(0.08))
        .cornerRadius(12)
    }
}
#endif
