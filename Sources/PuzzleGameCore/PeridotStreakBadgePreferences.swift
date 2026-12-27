import Foundation

public enum PeridotBadgeShape: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case circle
    case hexagon
    case shield

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .circle:
            return "Circle"
        case .hexagon:
            return "Hexagon"
        case .shield:
            return "Shield"
        }
    }

    public var scaleMultiplier: Double {
        switch self {
        case .circle:
            return 1.0
        case .hexagon:
            return 1.05
        case .shield:
            return 1.1
        }
    }
}

public enum PeridotStreakBadgeBounds {
    public static let minBadgeScale: Double = 0.75
    public static let maxBadgeScale: Double = 1.5
    public static let defaultBadgeScale: Double = 1.0
    public static let maxEffectiveScale: Double = 1.75

    public static let minPulseThreshold: Double = 2.0
    public static let maxPulseThreshold: Double = 15.0
    public static let defaultPulseThreshold: Double = 5.0

    public static let minStreakCount: Double = 0.0
    public static let maxStreakCount: Double = 100.0

    public static let defaultBadgeShape: PeridotBadgeShape = .hexagon
    public static let defaultAnimateOnMilestoneEnabled: Bool = true

    public static func isValidBadgeScale(_ value: Double) -> Bool {
        value.isFinite && value >= minBadgeScale && value <= maxBadgeScale
    }

    public static func clampBadgeScale(_ value: Double) -> Double {
        guard value.isFinite else { return defaultBadgeScale }
        let clamped = min(max(value, minBadgeScale), maxBadgeScale)
        return clamped == 0.0 ? 0.0 : clamped
    }

    public static func isValidPulseThreshold(_ value: Double) -> Bool {
        value.isFinite && value >= minPulseThreshold && value <= maxPulseThreshold
    }

    public static func clampPulseThreshold(_ value: Double) -> Double {
        guard value.isFinite else { return defaultPulseThreshold }
        let clamped = min(max(value, minPulseThreshold), maxPulseThreshold)
        return clamped == 0.0 ? 0.0 : clamped
    }
}

public struct PeridotStreakBadgePreferencesSnapshot: Codable, Equatable, Sendable {
    public var badgeShape: PeridotBadgeShape
    public var badgeScale: Double
    public var pulseThreshold: Double
    public var animateOnMilestoneEnabled: Bool

    public static let `default` = PeridotStreakBadgePreferencesSnapshot(
        badgeShape: PeridotStreakBadgeBounds.defaultBadgeShape,
        badgeScale: PeridotStreakBadgeBounds.defaultBadgeScale,
        pulseThreshold: PeridotStreakBadgeBounds.defaultPulseThreshold,
        animateOnMilestoneEnabled: PeridotStreakBadgeBounds.defaultAnimateOnMilestoneEnabled
    )

    public init(
        badgeShape: PeridotBadgeShape = PeridotStreakBadgeBounds.defaultBadgeShape,
        badgeScale: Double = PeridotStreakBadgeBounds.defaultBadgeScale,
        pulseThreshold: Double = PeridotStreakBadgeBounds.defaultPulseThreshold,
        animateOnMilestoneEnabled: Bool = PeridotStreakBadgeBounds.defaultAnimateOnMilestoneEnabled
    ) {
        self.badgeShape = badgeShape
        self.badgeScale = PeridotStreakBadgeBounds.clampBadgeScale(badgeScale)
        self.pulseThreshold = PeridotStreakBadgeBounds.clampPulseThreshold(pulseThreshold)
        self.animateOnMilestoneEnabled = animateOnMilestoneEnabled
    }

    private enum CodingKeys: String, CodingKey {
        case badgeShape
        case badgeScale
        case pulseThreshold
        case animateOnMilestoneEnabled
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let decodedShape = try container.decode(PeridotBadgeShape.self, forKey: .badgeShape)
        let decodedScale = try container.decode(Double.self, forKey: .badgeScale)
        let decodedThreshold = try container.decode(Double.self, forKey: .pulseThreshold)
        let decodedAnimate = try container.decode(Bool.self, forKey: .animateOnMilestoneEnabled)

        guard PeridotStreakBadgeBounds.isValidBadgeScale(decodedScale) else {
            throw DecodingError.dataCorruptedError(
                forKey: .badgeScale,
                in: container,
                debugDescription: "badgeScale must be finite and within [0.75, 1.5]."
            )
        }
        guard PeridotStreakBadgeBounds.isValidPulseThreshold(decodedThreshold) else {
            throw DecodingError.dataCorruptedError(
                forKey: .pulseThreshold,
                in: container,
                debugDescription: "pulseThreshold must be finite and within [2.0, 15.0]."
            )
        }

        self.badgeShape = decodedShape
        self.badgeScale = decodedScale == 0.0 ? 0.0 : decodedScale
        self.pulseThreshold = decodedThreshold == 0.0 ? 0.0 : decodedThreshold
        self.animateOnMilestoneEnabled = decodedAnimate
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(badgeShape, forKey: .badgeShape)
        try container.encode(badgeScale == 0.0 ? 0.0 : badgeScale, forKey: .badgeScale)
        try container.encode(pulseThreshold == 0.0 ? 0.0 : pulseThreshold, forKey: .pulseThreshold)
        try container.encode(animateOnMilestoneEnabled, forKey: .animateOnMilestoneEnabled)
    }

    public func effectiveBadgeScale(streakCount: Double) -> Double {
        let baseScale = PeridotStreakBadgeBounds.clampBadgeScale(badgeScale)
        let safeStreak: Double
        if streakCount == .infinity {
            safeStreak = PeridotStreakBadgeBounds.maxStreakCount
        } else if streakCount == -.infinity {
            safeStreak = PeridotStreakBadgeBounds.minStreakCount
        } else if streakCount.isFinite {
            safeStreak = min(max(streakCount, PeridotStreakBadgeBounds.minStreakCount), PeridotStreakBadgeBounds.maxStreakCount)
        } else {
            safeStreak = 0.0
        }
        let milestoneBoost = safeStreak >= PeridotStreakBadgeBounds.clampPulseThreshold(pulseThreshold) ? 1.08 : 1.0
        let raw = baseScale * badgeShape.scaleMultiplier * milestoneBoost
        guard raw.isFinite, raw > 0.0 else { return 0.0 }
        let clamped = min(raw, PeridotStreakBadgeBounds.maxEffectiveScale)
        return clamped == 0.0 ? 0.0 : clamped
    }

    public func shouldPulse(streakCount: Double, isReduceMotionActive: Bool) -> Bool {
        guard animateOnMilestoneEnabled, !isReduceMotionActive else {
            return false
        }
        if streakCount == .infinity {
            return true
        }
        guard streakCount.isFinite else {
            return false
        }
        let safeStreak = streakCount == 0.0 ? 0.0 : streakCount
        return safeStreak >= PeridotStreakBadgeBounds.clampPulseThreshold(pulseThreshold)
    }
}

public enum PeridotStreakBadgePreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed(String)

    public var message: String {
        switch self {
        case .corruptedData:
            return "Saved streak badge preferences are corrupted."
        case .saveFailed(let reason):
            return "Failed to save streak badge preferences: \(reason)"
        }
    }
}

public protocol PeridotStreakBadgePreferencesStore: Sendable {
    func load() -> Result<PeridotStreakBadgePreferencesSnapshot, PeridotStreakBadgePreferencesError>
    func save(_ snapshot: PeridotStreakBadgePreferencesSnapshot) -> Result<Void, PeridotStreakBadgePreferencesError>
    func clear() -> Result<Void, PeridotStreakBadgePreferencesError>
}

public final class UserDefaultsPeridotStreakBadgePreferencesStore: PeridotStreakBadgePreferencesStore, @unchecked Sendable {
    public static let defaultStorageKey = "com.puzzlegame.peridotStreakBadgePreferences.v1"

    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = UserDefaultsPeridotStreakBadgePreferencesStore.defaultStorageKey
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() -> Result<PeridotStreakBadgePreferencesSnapshot, PeridotStreakBadgePreferencesError> {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return .success(.default)
        }
        do {
            let decoded = try decoder.decode(PeridotStreakBadgePreferencesSnapshot.self, from: data)
            return .success(decoded)
        } catch {
            return .failure(.corruptedData)
        }
    }

    public func save(_ snapshot: PeridotStreakBadgePreferencesSnapshot) -> Result<Void, PeridotStreakBadgePreferencesError> {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: storageKey)
            return .success(())
        } catch {
            return .failure(.saveFailed(error.localizedDescription))
        }
    }

    public func clear() -> Result<Void, PeridotStreakBadgePreferencesError> {
        userDefaults.removeObject(forKey: storageKey)
        return .success(())
    }
}

public final class InMemoryPeridotStreakBadgePreferencesStore: PeridotStreakBadgePreferencesStore, @unchecked Sendable {
    private let lock = NSLock()
    private var snapshot: PeridotStreakBadgePreferencesSnapshot?
    private var forcedLoadError: PeridotStreakBadgePreferencesError?
    private var forcedSaveError: PeridotStreakBadgePreferencesError?

    public init(initialSnapshot: PeridotStreakBadgePreferencesSnapshot? = nil) {
        self.snapshot = initialSnapshot
    }

    public func setForcedLoadError(_ error: PeridotStreakBadgePreferencesError?) {
        lock.lock()
        defer { lock.unlock() }
        forcedLoadError = error
    }

    public func setForcedSaveError(_ error: PeridotStreakBadgePreferencesError?) {
        lock.lock()
        defer { lock.unlock() }
        forcedSaveError = error
    }

    public func load() -> Result<PeridotStreakBadgePreferencesSnapshot, PeridotStreakBadgePreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        if let error = forcedLoadError {
            return .failure(error)
        }
        return .success(snapshot ?? .default)
    }

    public func save(_ snapshot: PeridotStreakBadgePreferencesSnapshot) -> Result<Void, PeridotStreakBadgePreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        if let error = forcedSaveError {
            return .failure(error)
        }
        self.snapshot = snapshot
        return .success(())
    }

    public func clear() -> Result<Void, PeridotStreakBadgePreferencesError> {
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
public final class PeridotStreakBadgePreferencesController: ObservableObject {
    @Published public private(set) var snapshot: PeridotStreakBadgePreferencesSnapshot
    @Published public private(set) var error: PeridotStreakBadgePreferencesError?

    private let store: PeridotStreakBadgePreferencesStore

    public init(store: PeridotStreakBadgePreferencesStore = UserDefaultsPeridotStreakBadgePreferencesStore()) {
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

    public func setBadgeShape(_ shape: PeridotBadgeShape) {
        var next = snapshot
        next.badgeShape = shape
        persist(next)
    }

    public func setBadgeScale(_ scale: Double) {
        var next = snapshot
        next.badgeScale = PeridotStreakBadgeBounds.clampBadgeScale(scale)
        persist(next)
    }

    public func setPulseThreshold(_ threshold: Double) {
        var next = snapshot
        next.pulseThreshold = PeridotStreakBadgeBounds.clampPulseThreshold(threshold)
        persist(next)
    }

    public func setAnimateOnMilestoneEnabled(_ enabled: Bool) {
        var next = snapshot
        next.animateOnMilestoneEnabled = enabled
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

    private func persist(_ next: PeridotStreakBadgePreferencesSnapshot) {
        switch store.save(next) {
        case .success:
            snapshot = next
            error = nil
        case .failure(let saveError):
            error = saveError
        }
    }
}

public struct PeridotStreakBadgeErrorBannerView: View {
    public let error: PeridotStreakBadgePreferencesError
    public let onDismiss: () -> Void

    public init(error: PeridotStreakBadgePreferencesError, onDismiss: @escaping () -> Void) {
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

public struct PeridotStreakBadgePreferencesCardView: View {
    @ObservedObject public var controller: PeridotStreakBadgePreferencesController

    public init(controller: PeridotStreakBadgePreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Streak Badge")
                .font(.headline)

            if let error = controller.error {
                PeridotStreakBadgeErrorBannerView(error: error) {
                    controller.dismissError()
                }
            }

            Picker(
                "Shape",
                selection: Binding(
                    get: { controller.snapshot.badgeShape },
                    set: { controller.setBadgeShape($0) }
                )
            ) {
                ForEach(PeridotBadgeShape.allCases) { shape in
                    Text(shape.displayName).tag(shape)
                }
            }
            .pickerStyle(.segmented)

            VStack(alignment: .leading, spacing: 4) {
                Text(String(format: "Scale: %.2fx", controller.snapshot.badgeScale))
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.badgeScale },
                        set: { controller.setBadgeScale($0) }
                    ),
                    in: PeridotStreakBadgeBounds.minBadgeScale...PeridotStreakBadgeBounds.maxBadgeScale
                )
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("Pulse Threshold: \(Int(controller.snapshot.pulseThreshold.rounded()))")
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.pulseThreshold },
                        set: { controller.setPulseThreshold($0) }
                    ),
                    in: PeridotStreakBadgeBounds.minPulseThreshold...PeridotStreakBadgeBounds.maxPulseThreshold
                )
            }

            Toggle(
                "Animate on Milestone",
                isOn: Binding(
                    get: { controller.snapshot.animateOnMilestoneEnabled },
                    set: { controller.setAnimateOnMilestoneEnabled($0) }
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
