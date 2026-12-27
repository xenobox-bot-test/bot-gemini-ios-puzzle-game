import Foundation

public enum DailyStreakBadgeBounds {
    public static let minReminderDays: Int = 1
    public static let maxReminderDays: Int = 30
    public static let defaultReminderDays: Int = 3

    public static let minGlowThresholdDays: Int = 3
    public static let maxGlowThresholdDays: Int = 100
    public static let defaultGlowThresholdDays: Int = 7

    public static func isValidReminderDays(_ value: Int) -> Bool {
        value >= minReminderDays && value <= maxReminderDays
    }

    public static func clampReminderDays(_ value: Int) -> Int {
        Swift.min(maxReminderDays, Swift.max(minReminderDays, value))
    }

    public static func isValidGlowThresholdDays(_ value: Int) -> Bool {
        value >= minGlowThresholdDays && value <= maxGlowThresholdDays
    }

    public static func clampGlowThresholdDays(_ value: Int) -> Int {
        Swift.min(maxGlowThresholdDays, Swift.max(minGlowThresholdDays, value))
    }
}

public enum DailyStreakBadgePlacement: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case header
    case boardCorner
    case hiddenInGame

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .header:
            return "Header Bar"
        case .boardCorner:
            return "Board Corner"
        case .hiddenInGame:
            return "Hidden in Game"
        }
    }
}

public struct DailyStreakBadgePreferencesSnapshot: Codable, Equatable, Sendable {
    public let isEnabled: Bool
    public let placement: DailyStreakBadgePlacement
    public let reminderDays: Int
    public let glowThresholdDays: Int
    public let showFreezeCount: Bool

    public init(
        isEnabled: Bool = true,
        placement: DailyStreakBadgePlacement = .header,
        reminderDays: Int = DailyStreakBadgeBounds.defaultReminderDays,
        glowThresholdDays: Int = DailyStreakBadgeBounds.defaultGlowThresholdDays,
        showFreezeCount: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.placement = placement
        self.reminderDays = DailyStreakBadgeBounds.clampReminderDays(reminderDays)
        self.glowThresholdDays = DailyStreakBadgeBounds.clampGlowThresholdDays(glowThresholdDays)
        self.showFreezeCount = showFreezeCount
    }

    public static let `default` = DailyStreakBadgePreferencesSnapshot()

    public func shouldGlow(streakDays: Int) -> Bool {
        guard isEnabled, streakDays >= 0 else {
            return false
        }
        return streakDays >= glowThresholdDays
    }

    public func glowIntensity(streakDays: Double) -> Double {
        guard isEnabled, streakDays.isFinite, streakDays >= Double(glowThresholdDays) else {
            return 0
        }
        let threshold = Double(glowThresholdDays)
        guard threshold.isFinite, threshold > 0 else {
            return 0
        }
        let ratio = (streakDays - threshold) / threshold
        guard ratio.isFinite else {
            return 1.0
        }
        return Swift.min(1.0, Swift.max(0.35, 0.35 + ratio * 0.65))
    }

    public func validated() -> DailyStreakBadgePreferencesSnapshot {
        DailyStreakBadgePreferencesSnapshot(
            isEnabled: isEnabled,
            placement: placement,
            reminderDays: reminderDays,
            glowThresholdDays: glowThresholdDays,
            showFreezeCount: showFreezeCount
        )
    }

    private enum CodingKeys: String, CodingKey {
        case isEnabled
        case placement
        case reminderDays
        case glowThresholdDays
        case showFreezeCount
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let isEnabled = try container.decode(Bool.self, forKey: .isEnabled)
        let placement = try container.decode(DailyStreakBadgePlacement.self, forKey: .placement)
        let reminderDays = try container.decode(Int.self, forKey: .reminderDays)
        let glowThresholdDays = try container.decode(Int.self, forKey: .glowThresholdDays)
        let showFreezeCount = try container.decode(Bool.self, forKey: .showFreezeCount)

        guard DailyStreakBadgeBounds.isValidReminderDays(reminderDays) else {
            throw DecodingError.dataCorruptedError(
                forKey: .reminderDays,
                in: container,
                debugDescription: "reminderDays out of range"
            )
        }
        guard DailyStreakBadgeBounds.isValidGlowThresholdDays(glowThresholdDays) else {
            throw DecodingError.dataCorruptedError(
                forKey: .glowThresholdDays,
                in: container,
                debugDescription: "glowThresholdDays out of range"
            )
        }

        self.isEnabled = isEnabled
        self.placement = placement
        self.reminderDays = reminderDays
        self.glowThresholdDays = glowThresholdDays
        self.showFreezeCount = showFreezeCount
    }
}

public enum DailyStreakBadgePreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed(String)

    public var displayMessage: String {
        switch self {
        case .corruptedData:
            return "Saved daily streak badge preferences are corrupted. Defaults were restored."
        case .saveFailed(let reason):
            return "Could not save daily streak badge preferences: \(reason)"
        }
    }
}

public protocol DailyStreakBadgePreferencesStore: AnyObject {
    func load() -> Result<DailyStreakBadgePreferencesSnapshot?, DailyStreakBadgePreferencesError>
    func save(_ snapshot: DailyStreakBadgePreferencesSnapshot) -> Result<Void, DailyStreakBadgePreferencesError>
    func clear() -> Result<Void, DailyStreakBadgePreferencesError>
}

public final class InMemoryDailyStreakBadgePreferencesStore: DailyStreakBadgePreferencesStore {
    private var stored: DailyStreakBadgePreferencesSnapshot?
    public var nextLoadError: DailyStreakBadgePreferencesError?
    public var nextSaveError: DailyStreakBadgePreferencesError?
    public var nextClearError: DailyStreakBadgePreferencesError?
    public private(set) var saveCount: Int = 0
    public private(set) var clearCount: Int = 0

    public init(initial: DailyStreakBadgePreferencesSnapshot? = nil) {
        self.stored = initial
    }

    public func load() -> Result<DailyStreakBadgePreferencesSnapshot?, DailyStreakBadgePreferencesError> {
        if let error = nextLoadError {
            nextLoadError = nil
            return .failure(error)
        }
        return .success(stored)
    }

    public func save(_ snapshot: DailyStreakBadgePreferencesSnapshot) -> Result<Void, DailyStreakBadgePreferencesError> {
        if let error = nextSaveError {
            nextSaveError = nil
            return .failure(error)
        }
        stored = snapshot.validated()
        saveCount += 1
        return .success(())
    }

    public func clear() -> Result<Void, DailyStreakBadgePreferencesError> {
        if let error = nextClearError {
            nextClearError = nil
            return .failure(error)
        }
        stored = nil
        clearCount += 1
        return .success(())
    }
}

public final class UserDefaultsDailyStreakBadgePreferencesStore: DailyStreakBadgePreferencesStore {
    public static let defaultStorageKey = "com.puzzlegame.dailyStreakBadgePreferences.v1"

    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = UserDefaultsDailyStreakBadgePreferencesStore.defaultStorageKey
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() -> Result<DailyStreakBadgePreferencesSnapshot?, DailyStreakBadgePreferencesError> {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return .success(nil)
        }
        do {
            let decoded = try decoder.decode(DailyStreakBadgePreferencesSnapshot.self, from: data)
            return .success(decoded)
        } catch {
            return .failure(.corruptedData)
        }
    }

    public func save(_ snapshot: DailyStreakBadgePreferencesSnapshot) -> Result<Void, DailyStreakBadgePreferencesError> {
        do {
            let data = try encoder.encode(snapshot.validated())
            userDefaults.set(data, forKey: storageKey)
            return .success(())
        } catch {
            return .failure(.saveFailed(error.localizedDescription))
        }
    }

    public func clear() -> Result<Void, DailyStreakBadgePreferencesError> {
        userDefaults.removeObject(forKey: storageKey)
        return .success(())
    }
}

@MainActor
public final class DailyStreakBadgePreferencesController: ObservableObject {
    @Published public private(set) var snapshot: DailyStreakBadgePreferencesSnapshot
    @Published public private(set) var error: DailyStreakBadgePreferencesError?

    private let store: DailyStreakBadgePreferencesStore

    public init(store: DailyStreakBadgePreferencesStore = UserDefaultsDailyStreakBadgePreferencesStore()) {
        self.store = store
        switch store.load() {
        case .success(let loaded):
            self.snapshot = loaded ?? .default
            self.error = nil
        case .failure(let loadError):
            self.snapshot = .default
            self.error = loadError
        }
    }

    @discardableResult
    public func setEnabled(_ value: Bool) -> Bool {
        apply(DailyStreakBadgePreferencesSnapshot(
            isEnabled: value,
            placement: snapshot.placement,
            reminderDays: snapshot.reminderDays,
            glowThresholdDays: snapshot.glowThresholdDays,
            showFreezeCount: snapshot.showFreezeCount
        ))
    }

    @discardableResult
    public func setPlacement(_ value: DailyStreakBadgePlacement) -> Bool {
        apply(DailyStreakBadgePreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            placement: value,
            reminderDays: snapshot.reminderDays,
            glowThresholdDays: snapshot.glowThresholdDays,
            showFreezeCount: snapshot.showFreezeCount
        ))
    }

    @discardableResult
    public func setReminderDays(_ value: Int) -> Bool {
        apply(DailyStreakBadgePreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            placement: snapshot.placement,
            reminderDays: value,
            glowThresholdDays: snapshot.glowThresholdDays,
            showFreezeCount: snapshot.showFreezeCount
        ))
    }

    @discardableResult
    public func setGlowThresholdDays(_ value: Int) -> Bool {
        apply(DailyStreakBadgePreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            placement: snapshot.placement,
            reminderDays: snapshot.reminderDays,
            glowThresholdDays: value,
            showFreezeCount: snapshot.showFreezeCount
        ))
    }

    @discardableResult
    public func setShowFreezeCount(_ value: Bool) -> Bool {
        apply(DailyStreakBadgePreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            placement: snapshot.placement,
            reminderDays: snapshot.reminderDays,
            glowThresholdDays: snapshot.glowThresholdDays,
            showFreezeCount: value
        ))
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

    private func apply(_ candidate: DailyStreakBadgePreferencesSnapshot) -> Bool {
        if candidate == snapshot {
            return true
        }
        switch store.save(candidate) {
        case .success:
            snapshot = candidate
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

public struct DailyStreakBadgePreferencesErrorBannerView: View {
    public let message: String
    public let onDismiss: () -> Void

    public init(message: String, onDismiss: @escaping () -> Void) {
        self.message = message
        self.onDismiss = onDismiss
    }

    public var body: some View {
        HStack(spacing: 12) {
            Text(message)
                .font(.footnote)
                .foregroundColor(.primary)
            Spacer()
            Button("Dismiss", action: onDismiss)
                .font(.footnote.weight(.semibold))
        }
        .padding(12)
        .background(Color.red.opacity(0.12))
        .cornerRadius(10)
    }
}

public struct DailyStreakBadgePreferencesCardView: View {
    @ObservedObject private var controller: DailyStreakBadgePreferencesController

    public init(controller: DailyStreakBadgePreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Daily Streak Badge")
                .font(.headline)

            if let error = controller.error {
                DailyStreakBadgePreferencesErrorBannerView(
                    message: error.displayMessage,
                    onDismiss: { controller.dismissError() }
                )
            }

            Toggle(
                "Show Daily Streak Badge",
                isOn: Binding(
                    get: { controller.snapshot.isEnabled },
                    set: { controller.setEnabled($0) }
                )
            )

            Picker(
                "Placement",
                selection: Binding(
                    get: { controller.snapshot.placement },
                    set: { controller.setPlacement($0) }
                )
            ) {
                ForEach(DailyStreakBadgePlacement.allCases) { placement in
                    Text(placement.displayName).tag(placement)
                }
            }
            .disabled(!controller.snapshot.isEnabled)

            Stepper(
                value: Binding(
                    get: { controller.snapshot.reminderDays },
                    set: { controller.setReminderDays($0) }
                ),
                in: DailyStreakBadgeBounds.minReminderDays...DailyStreakBadgeBounds.maxReminderDays
            ) {
                Text("Milestone Reminder: \(controller.snapshot.reminderDays) d")
            }
            .disabled(!controller.snapshot.isEnabled)

            Stepper(
                value: Binding(
                    get: { controller.snapshot.glowThresholdDays },
                    set: { controller.setGlowThresholdDays($0) }
                ),
                in: DailyStreakBadgeBounds.minGlowThresholdDays...DailyStreakBadgeBounds.maxGlowThresholdDays
            ) {
                Text("Glow Threshold: \(controller.snapshot.glowThresholdDays) d")
            }
            .disabled(!controller.snapshot.isEnabled)

            Toggle(
                "Show Freeze Count",
                isOn: Binding(
                    get: { controller.snapshot.showFreezeCount },
                    set: { controller.setShowFreezeCount($0) }
                )
            )
            .disabled(!controller.snapshot.isEnabled)

            HStack {
                Spacer()
                Button("Reset Defaults") {
                    controller.reset()
                }
                .font(.subheadline)
            }
        }
        .padding(16)
        .background(Color.secondary.opacity(0.08))
        .cornerRadius(14)
    }
}
#endif
