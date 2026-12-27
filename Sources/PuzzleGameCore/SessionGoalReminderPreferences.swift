import Foundation

public enum SessionGoalReminderBounds {
    public static let minTargetScore: Int = 500
    public static let maxTargetScore: Int = 100_000
    public static let defaultTargetScore: Int = 5000
    public static let minRemindIntervalPercent: Int = 25
    public static let maxRemindIntervalPercent: Int = 50
    public static let defaultRemindIntervalPercent: Int = 25

    public static func isValidTargetScore(_ value: Int) -> Bool {
        value >= minTargetScore && value <= maxTargetScore
    }

    public static func clampTargetScore(_ value: Int) -> Int {
        Swift.min(maxTargetScore, Swift.max(minTargetScore, value))
    }

    public static func isValidRemindIntervalPercent(_ value: Int) -> Bool {
        value >= minRemindIntervalPercent && value <= maxRemindIntervalPercent
    }

    public static func clampRemindIntervalPercent(_ value: Int) -> Int {
        Swift.min(maxRemindIntervalPercent, Swift.max(minRemindIntervalPercent, value))
    }
}

public enum SessionGoalReminderMode: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case off
    case progressBar
    case milestoneAlert

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .off:
            return "Off"
        case .progressBar:
            return "Progress Bar"
        case .milestoneAlert:
            return "Milestone Alert"
        }
    }
}

public struct SessionGoalReminderPreferencesSnapshot: Codable, Equatable, Sendable {
    public let mode: SessionGoalReminderMode
    public let targetScore: Int
    public let remindIntervalPercent: Int
    public let showRemainingPoints: Bool
    public let playChimeOnReach: Bool

    public init(
        mode: SessionGoalReminderMode = .progressBar,
        targetScore: Int = SessionGoalReminderBounds.defaultTargetScore,
        remindIntervalPercent: Int = SessionGoalReminderBounds.defaultRemindIntervalPercent,
        showRemainingPoints: Bool = true,
        playChimeOnReach: Bool = true
    ) {
        self.mode = mode
        self.targetScore = SessionGoalReminderBounds.clampTargetScore(targetScore)
        self.remindIntervalPercent = SessionGoalReminderBounds.clampRemindIntervalPercent(remindIntervalPercent)
        self.showRemainingPoints = showRemainingPoints
        self.playChimeOnReach = playChimeOnReach
    }

    public static let `default` = SessionGoalReminderPreferencesSnapshot()

    public func progressRatio(forScore score: Int) -> Double {
        guard mode != .off, score > 0 else {
            return 0
        }
        return Swift.min(1.0, Double(score) / Double(targetScore))
    }

    public func remainingPoints(forScore score: Int) -> Int {
        Swift.max(0, targetScore - Swift.max(0, score))
    }

    public func validated() -> SessionGoalReminderPreferencesSnapshot {
        SessionGoalReminderPreferencesSnapshot(
            mode: mode,
            targetScore: targetScore,
            remindIntervalPercent: remindIntervalPercent,
            showRemainingPoints: showRemainingPoints,
            playChimeOnReach: playChimeOnReach
        )
    }

    private enum CodingKeys: String, CodingKey {
        case mode
        case targetScore
        case remindIntervalPercent
        case showRemainingPoints
        case playChimeOnReach
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let mode = try container.decodeIfPresent(SessionGoalReminderMode.self, forKey: .mode) ?? .progressBar
        let target = try container.decodeIfPresent(Int.self, forKey: .targetScore)
            ?? SessionGoalReminderBounds.defaultTargetScore
        let interval = try container.decodeIfPresent(Int.self, forKey: .remindIntervalPercent)
            ?? SessionGoalReminderBounds.defaultRemindIntervalPercent
        let showRemaining = try container.decodeIfPresent(Bool.self, forKey: .showRemainingPoints) ?? true
        let chime = try container.decodeIfPresent(Bool.self, forKey: .playChimeOnReach) ?? true

        guard SessionGoalReminderBounds.isValidTargetScore(target) else {
            throw DecodingError.dataCorruptedError(
                forKey: .targetScore,
                in: container,
                debugDescription: "targetScore out of bounds"
            )
        }
        guard SessionGoalReminderBounds.isValidRemindIntervalPercent(interval) else {
            throw DecodingError.dataCorruptedError(
                forKey: .remindIntervalPercent,
                in: container,
                debugDescription: "remindIntervalPercent out of bounds"
            )
        }

        self.init(
            mode: mode,
            targetScore: target,
            remindIntervalPercent: interval,
            showRemainingPoints: showRemaining,
            playChimeOnReach: chime
        )
    }
}

public enum SessionGoalReminderPreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed(String)

    public var userMessage: String {
        switch self {
        case .corruptedData:
            return "Saved session goal reminder settings could not be read."
        case .saveFailed(let detail):
            return "Could not save session goal reminder settings: \(detail)"
        }
    }
}

public protocol SessionGoalReminderPreferencesStore: AnyObject {
    func load() -> Result<SessionGoalReminderPreferencesSnapshot?, SessionGoalReminderPreferencesError>
    func save(_ snapshot: SessionGoalReminderPreferencesSnapshot) -> Result<Void, SessionGoalReminderPreferencesError>
    func clear() -> Result<Void, SessionGoalReminderPreferencesError>
}

public final class InMemorySessionGoalReminderPreferencesStore: SessionGoalReminderPreferencesStore {
    public private(set) var stored: SessionGoalReminderPreferencesSnapshot?
    public private(set) var saveCallCount: Int = 0
    public private(set) var clearCallCount: Int = 0
    public var nextLoadError: SessionGoalReminderPreferencesError?
    public var nextSaveError: SessionGoalReminderPreferencesError?
    public var nextClearError: SessionGoalReminderPreferencesError?

    public init(initial: SessionGoalReminderPreferencesSnapshot? = nil) {
        self.stored = initial
    }

    public func load() -> Result<SessionGoalReminderPreferencesSnapshot?, SessionGoalReminderPreferencesError> {
        if let error = nextLoadError {
            nextLoadError = nil
            return .failure(error)
        }
        return .success(stored?.validated())
    }

    public func save(_ snapshot: SessionGoalReminderPreferencesSnapshot) -> Result<Void, SessionGoalReminderPreferencesError> {
        saveCallCount += 1
        if let error = nextSaveError {
            nextSaveError = nil
            return .failure(error)
        }
        stored = snapshot.validated()
        return .success(())
    }

    public func clear() -> Result<Void, SessionGoalReminderPreferencesError> {
        clearCallCount += 1
        if let error = nextClearError {
            nextClearError = nil
            return .failure(error)
        }
        stored = nil
        return .success(())
    }
}

public final class UserDefaultsSessionGoalReminderPreferencesStore: SessionGoalReminderPreferencesStore {
    public static let defaultStorageKey = "com.puzzlegame.sessionGoalReminderPreferences.v1"

    private let defaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        defaults: UserDefaults = .standard,
        storageKey: String = UserDefaultsSessionGoalReminderPreferencesStore.defaultStorageKey
    ) {
        self.defaults = defaults
        self.storageKey = storageKey
    }

    public func load() -> Result<SessionGoalReminderPreferencesSnapshot?, SessionGoalReminderPreferencesError> {
        guard let data = defaults.data(forKey: storageKey) else {
            return .success(nil)
        }
        do {
            let decoded = try decoder.decode(SessionGoalReminderPreferencesSnapshot.self, from: data)
            return .success(decoded.validated())
        } catch {
            return .failure(.corruptedData)
        }
    }

    public func save(_ snapshot: SessionGoalReminderPreferencesSnapshot) -> Result<Void, SessionGoalReminderPreferencesError> {
        do {
            let data = try encoder.encode(snapshot.validated())
            defaults.set(data, forKey: storageKey)
            return .success(())
        } catch {
            return .failure(.saveFailed(error.localizedDescription))
        }
    }

    public func clear() -> Result<Void, SessionGoalReminderPreferencesError> {
        defaults.removeObject(forKey: storageKey)
        return .success(())
    }
}

@MainActor
public final class SessionGoalReminderPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: SessionGoalReminderPreferencesSnapshot
    @Published public private(set) var error: SessionGoalReminderPreferencesError?

    private let store: SessionGoalReminderPreferencesStore

    public init(store: SessionGoalReminderPreferencesStore = InMemorySessionGoalReminderPreferencesStore()) {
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
    public func setMode(_ mode: SessionGoalReminderMode) -> Bool {
        apply(
            SessionGoalReminderPreferencesSnapshot(
                mode: mode,
                targetScore: snapshot.targetScore,
                remindIntervalPercent: snapshot.remindIntervalPercent,
                showRemainingPoints: snapshot.showRemainingPoints,
                playChimeOnReach: snapshot.playChimeOnReach
            )
        )
    }

    @discardableResult
    public func setTargetScore(_ score: Int) -> Bool {
        apply(
            SessionGoalReminderPreferencesSnapshot(
                mode: snapshot.mode,
                targetScore: score,
                remindIntervalPercent: snapshot.remindIntervalPercent,
                showRemainingPoints: snapshot.showRemainingPoints,
                playChimeOnReach: snapshot.playChimeOnReach
            )
        )
    }

    @discardableResult
    public func setRemindIntervalPercent(_ percent: Int) -> Bool {
        apply(
            SessionGoalReminderPreferencesSnapshot(
                mode: snapshot.mode,
                targetScore: snapshot.targetScore,
                remindIntervalPercent: percent,
                showRemainingPoints: snapshot.showRemainingPoints,
                playChimeOnReach: snapshot.playChimeOnReach
            )
        )
    }

    @discardableResult
    public func setShowRemainingPoints(_ enabled: Bool) -> Bool {
        apply(
            SessionGoalReminderPreferencesSnapshot(
                mode: snapshot.mode,
                targetScore: snapshot.targetScore,
                remindIntervalPercent: snapshot.remindIntervalPercent,
                showRemainingPoints: enabled,
                playChimeOnReach: snapshot.playChimeOnReach
            )
        )
    }

    @discardableResult
    public func setPlayChimeOnReach(_ enabled: Bool) -> Bool {
        apply(
            SessionGoalReminderPreferencesSnapshot(
                mode: snapshot.mode,
                targetScore: snapshot.targetScore,
                remindIntervalPercent: snapshot.remindIntervalPercent,
                showRemainingPoints: snapshot.showRemainingPoints,
                playChimeOnReach: enabled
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

    private func apply(_ candidate: SessionGoalReminderPreferencesSnapshot) -> Bool {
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

public struct SessionGoalReminderPreferencesErrorBannerView: View {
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

public struct SessionGoalReminderPreferencesCardView: View {
    @ObservedObject public var controller: SessionGoalReminderPreferencesController

    public init(controller: SessionGoalReminderPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let error = controller.error {
                SessionGoalReminderPreferencesErrorBannerView(
                    message: error.userMessage,
                    onDismiss: { controller.dismissError() }
                )
            }
            Picker(
                "Goal Reminder Mode",
                selection: Binding(
                    get: { controller.snapshot.mode },
                    set: { _ = controller.setMode($0) }
                )
            ) {
                ForEach(SessionGoalReminderMode.allCases) { option in
                    Text(option.displayName).tag(option)
                }
            }
            Stepper(
                "Target Score: \(controller.snapshot.targetScore)",
                value: Binding(
                    get: { controller.snapshot.targetScore },
                    set: { _ = controller.setTargetScore($0) }
                ),
                in: SessionGoalReminderBounds.minTargetScore...SessionGoalReminderBounds.maxTargetScore,
                step: 500
            )
            .disabled(controller.snapshot.mode == .off)
            Stepper(
                "Reminder Interval: \(controller.snapshot.remindIntervalPercent)%",
                value: Binding(
                    get: { controller.snapshot.remindIntervalPercent },
                    set: { _ = controller.setRemindIntervalPercent($0) }
                ),
                in: SessionGoalReminderBounds.minRemindIntervalPercent...SessionGoalReminderBounds.maxRemindIntervalPercent,
                step: 25
            )
            .disabled(controller.snapshot.mode != .milestoneAlert)
            Toggle(
                "Show Remaining Points",
                isOn: Binding(
                    get: { controller.snapshot.showRemainingPoints },
                    set: { _ = controller.setShowRemainingPoints($0) }
                )
            )
            .disabled(controller.snapshot.mode == .off)
            Toggle(
                "Play Chime on Reach",
                isOn: Binding(
                    get: { controller.snapshot.playChimeOnReach },
                    set: { _ = controller.setPlayChimeOnReach($0) }
                )
            )
            .disabled(controller.snapshot.mode == .off)
        }
    }
}
#endif
