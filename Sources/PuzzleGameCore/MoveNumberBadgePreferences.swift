import Foundation

public enum MoveNumberBadgeBounds {
    public static let minWarnThresholdMoves: Int = 50
    public static let maxWarnThresholdMoves: Int = 1000
    public static let defaultWarnThresholdMoves: Int = 250
    public static let minMilestoneInterval: Int = 10
    public static let maxMilestoneInterval: Int = 200
    public static let defaultMilestoneInterval: Int = 50

    public static func isValidWarnThresholdMoves(_ value: Int) -> Bool {
        value >= minWarnThresholdMoves && value <= maxWarnThresholdMoves
    }

    public static func clampWarnThresholdMoves(_ value: Int) -> Int {
        Swift.min(maxWarnThresholdMoves, Swift.max(minWarnThresholdMoves, value))
    }

    public static func isValidMilestoneInterval(_ value: Int) -> Bool {
        value >= minMilestoneInterval && value <= maxMilestoneInterval
    }

    public static func clampMilestoneInterval(_ value: Int) -> Int {
        Swift.min(maxMilestoneInterval, Swift.max(minMilestoneInterval, value))
    }
}

public enum MoveNumberBadgeStyle: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case hidden
    case compact
    case full

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .hidden:
            return "Hidden"
        case .compact:
            return "Compact"
        case .full:
            return "Full"
        }
    }
}

public struct MoveNumberBadgePreferencesSnapshot: Codable, Equatable, Sendable {
    public let style: MoveNumberBadgeStyle
    public let warnThresholdMoves: Int
    public let milestoneInterval: Int
    public let showPacePerMinute: Bool
    public let pulseOnMilestone: Bool

    public init(
        style: MoveNumberBadgeStyle = .compact,
        warnThresholdMoves: Int = MoveNumberBadgeBounds.defaultWarnThresholdMoves,
        milestoneInterval: Int = MoveNumberBadgeBounds.defaultMilestoneInterval,
        showPacePerMinute: Bool = false,
        pulseOnMilestone: Bool = true
    ) {
        self.style = style
        self.warnThresholdMoves = MoveNumberBadgeBounds.clampWarnThresholdMoves(warnThresholdMoves)
        self.milestoneInterval = MoveNumberBadgeBounds.clampMilestoneInterval(milestoneInterval)
        self.showPacePerMinute = showPacePerMinute
        self.pulseOnMilestone = pulseOnMilestone
    }

    public static let `default` = MoveNumberBadgePreferencesSnapshot()

    public func shouldPulse(atMoveCount moves: Int) -> Bool {
        guard style != .hidden, pulseOnMilestone, moves > 0 else {
            return false
        }
        return moves % milestoneInterval == 0
    }

    public func isHighMoveCount(_ moves: Int) -> Bool {
        guard style != .hidden else {
            return false
        }
        return moves >= warnThresholdMoves
    }

    public func validated() -> MoveNumberBadgePreferencesSnapshot {
        MoveNumberBadgePreferencesSnapshot(
            style: style,
            warnThresholdMoves: warnThresholdMoves,
            milestoneInterval: milestoneInterval,
            showPacePerMinute: showPacePerMinute,
            pulseOnMilestone: pulseOnMilestone
        )
    }

    private enum CodingKeys: String, CodingKey {
        case style
        case warnThresholdMoves
        case milestoneInterval
        case showPacePerMinute
        case pulseOnMilestone
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let style = try container.decodeIfPresent(MoveNumberBadgeStyle.self, forKey: .style) ?? .compact
        let warn = try container.decodeIfPresent(Int.self, forKey: .warnThresholdMoves)
            ?? MoveNumberBadgeBounds.defaultWarnThresholdMoves
        let interval = try container.decodeIfPresent(Int.self, forKey: .milestoneInterval)
            ?? MoveNumberBadgeBounds.defaultMilestoneInterval
        let showPace = try container.decodeIfPresent(Bool.self, forKey: .showPacePerMinute) ?? false
        let pulse = try container.decodeIfPresent(Bool.self, forKey: .pulseOnMilestone) ?? true

        guard MoveNumberBadgeBounds.isValidWarnThresholdMoves(warn) else {
            throw DecodingError.dataCorruptedError(
                forKey: .warnThresholdMoves,
                in: container,
                debugDescription: "warnThresholdMoves out of bounds"
            )
        }
        guard MoveNumberBadgeBounds.isValidMilestoneInterval(interval) else {
            throw DecodingError.dataCorruptedError(
                forKey: .milestoneInterval,
                in: container,
                debugDescription: "milestoneInterval out of bounds"
            )
        }

        self.init(
            style: style,
            warnThresholdMoves: warn,
            milestoneInterval: interval,
            showPacePerMinute: showPace,
            pulseOnMilestone: pulse
        )
    }
}

public enum MoveNumberBadgePreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed(String)

    public var userMessage: String {
        switch self {
        case .corruptedData:
            return "Saved move badge settings could not be read."
        case .saveFailed(let detail):
            return "Could not save move badge settings: \(detail)"
        }
    }
}

public protocol MoveNumberBadgePreferencesStore: AnyObject {
    func load() -> Result<MoveNumberBadgePreferencesSnapshot?, MoveNumberBadgePreferencesError>
    func save(_ snapshot: MoveNumberBadgePreferencesSnapshot) -> Result<Void, MoveNumberBadgePreferencesError>
    func clear() -> Result<Void, MoveNumberBadgePreferencesError>
}

public final class InMemoryMoveNumberBadgePreferencesStore: MoveNumberBadgePreferencesStore {
    public private(set) var stored: MoveNumberBadgePreferencesSnapshot?
    public private(set) var saveCallCount: Int = 0
    public private(set) var clearCallCount: Int = 0
    public var nextLoadError: MoveNumberBadgePreferencesError?
    public var nextSaveError: MoveNumberBadgePreferencesError?
    public var nextClearError: MoveNumberBadgePreferencesError?

    public init(initial: MoveNumberBadgePreferencesSnapshot? = nil) {
        self.stored = initial
    }

    public func load() -> Result<MoveNumberBadgePreferencesSnapshot?, MoveNumberBadgePreferencesError> {
        if let error = nextLoadError {
            nextLoadError = nil
            return .failure(error)
        }
        return .success(stored?.validated())
    }

    public func save(_ snapshot: MoveNumberBadgePreferencesSnapshot) -> Result<Void, MoveNumberBadgePreferencesError> {
        saveCallCount += 1
        if let error = nextSaveError {
            nextSaveError = nil
            return .failure(error)
        }
        stored = snapshot.validated()
        return .success(())
    }

    public func clear() -> Result<Void, MoveNumberBadgePreferencesError> {
        clearCallCount += 1
        if let error = nextClearError {
            nextClearError = nil
            return .failure(error)
        }
        stored = nil
        return .success(())
    }
}

public final class UserDefaultsMoveNumberBadgePreferencesStore: MoveNumberBadgePreferencesStore {
    public static let defaultStorageKey = "com.puzzlegame.moveNumberBadgePreferences.v1"

    private let defaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        defaults: UserDefaults = .standard,
        storageKey: String = UserDefaultsMoveNumberBadgePreferencesStore.defaultStorageKey
    ) {
        self.defaults = defaults
        self.storageKey = storageKey
    }

    public func load() -> Result<MoveNumberBadgePreferencesSnapshot?, MoveNumberBadgePreferencesError> {
        guard let data = defaults.data(forKey: storageKey) else {
            return .success(nil)
        }
        do {
            let decoded = try decoder.decode(MoveNumberBadgePreferencesSnapshot.self, from: data)
            return .success(decoded.validated())
        } catch {
            return .failure(.corruptedData)
        }
    }

    public func save(_ snapshot: MoveNumberBadgePreferencesSnapshot) -> Result<Void, MoveNumberBadgePreferencesError> {
        do {
            let data = try encoder.encode(snapshot.validated())
            defaults.set(data, forKey: storageKey)
            return .success(())
        } catch {
            return .failure(.saveFailed(error.localizedDescription))
        }
    }

    public func clear() -> Result<Void, MoveNumberBadgePreferencesError> {
        defaults.removeObject(forKey: storageKey)
        return .success(())
    }
}

@MainActor
public final class MoveNumberBadgePreferencesController: ObservableObject {
    @Published public private(set) var snapshot: MoveNumberBadgePreferencesSnapshot
    @Published public private(set) var error: MoveNumberBadgePreferencesError?

    private let store: MoveNumberBadgePreferencesStore

    public init(store: MoveNumberBadgePreferencesStore = InMemoryMoveNumberBadgePreferencesStore()) {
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
    public func setStyle(_ style: MoveNumberBadgeStyle) -> Bool {
        apply(
            MoveNumberBadgePreferencesSnapshot(
                style: style,
                warnThresholdMoves: snapshot.warnThresholdMoves,
                milestoneInterval: snapshot.milestoneInterval,
                showPacePerMinute: snapshot.showPacePerMinute,
                pulseOnMilestone: snapshot.pulseOnMilestone
            )
        )
    }

    @discardableResult
    public func setWarnThresholdMoves(_ moves: Int) -> Bool {
        apply(
            MoveNumberBadgePreferencesSnapshot(
                style: snapshot.style,
                warnThresholdMoves: moves,
                milestoneInterval: snapshot.milestoneInterval,
                showPacePerMinute: snapshot.showPacePerMinute,
                pulseOnMilestone: snapshot.pulseOnMilestone
            )
        )
    }

    @discardableResult
    public func setMilestoneInterval(_ interval: Int) -> Bool {
        apply(
            MoveNumberBadgePreferencesSnapshot(
                style: snapshot.style,
                warnThresholdMoves: snapshot.warnThresholdMoves,
                milestoneInterval: interval,
                showPacePerMinute: snapshot.showPacePerMinute,
                pulseOnMilestone: snapshot.pulseOnMilestone
            )
        )
    }

    @discardableResult
    public func setShowPacePerMinute(_ enabled: Bool) -> Bool {
        apply(
            MoveNumberBadgePreferencesSnapshot(
                style: snapshot.style,
                warnThresholdMoves: snapshot.warnThresholdMoves,
                milestoneInterval: snapshot.milestoneInterval,
                showPacePerMinute: enabled,
                pulseOnMilestone: snapshot.pulseOnMilestone
            )
        )
    }

    @discardableResult
    public func setPulseOnMilestone(_ enabled: Bool) -> Bool {
        apply(
            MoveNumberBadgePreferencesSnapshot(
                style: snapshot.style,
                warnThresholdMoves: snapshot.warnThresholdMoves,
                milestoneInterval: snapshot.milestoneInterval,
                showPacePerMinute: snapshot.showPacePerMinute,
                pulseOnMilestone: enabled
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

    private func apply(_ candidate: MoveNumberBadgePreferencesSnapshot) -> Bool {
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

public struct MoveNumberBadgePreferencesErrorBannerView: View {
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

public struct MoveNumberBadgePreferencesCardView: View {
    @ObservedObject public var controller: MoveNumberBadgePreferencesController

    public init(controller: MoveNumberBadgePreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let error = controller.error {
                MoveNumberBadgePreferencesErrorBannerView(
                    message: error.userMessage,
                    onDismiss: { controller.dismissError() }
                )
            }
            Picker(
                "Move Badge Style",
                selection: Binding(
                    get: { controller.snapshot.style },
                    set: { _ = controller.setStyle($0) }
                )
            ) {
                ForEach(MoveNumberBadgeStyle.allCases) { option in
                    Text(option.displayName).tag(option)
                }
            }
            Stepper(
                "High Move Warning: \(controller.snapshot.warnThresholdMoves)",
                value: Binding(
                    get: { controller.snapshot.warnThresholdMoves },
                    set: { _ = controller.setWarnThresholdMoves($0) }
                ),
                in: MoveNumberBadgeBounds.minWarnThresholdMoves...MoveNumberBadgeBounds.maxWarnThresholdMoves,
                step: 25
            )
            .disabled(controller.snapshot.style == .hidden)
            Stepper(
                "Milestone Interval: \(controller.snapshot.milestoneInterval)",
                value: Binding(
                    get: { controller.snapshot.milestoneInterval },
                    set: { _ = controller.setMilestoneInterval($0) }
                ),
                in: MoveNumberBadgeBounds.minMilestoneInterval...MoveNumberBadgeBounds.maxMilestoneInterval,
                step: 10
            )
            .disabled(controller.snapshot.style == .hidden || !controller.snapshot.pulseOnMilestone)
            Toggle(
                "Show Pace Per Minute",
                isOn: Binding(
                    get: { controller.snapshot.showPacePerMinute },
                    set: { _ = controller.setShowPacePerMinute($0) }
                )
            )
            .disabled(controller.snapshot.style == .hidden)
            Toggle(
                "Pulse on Milestone",
                isOn: Binding(
                    get: { controller.snapshot.pulseOnMilestone },
                    set: { _ = controller.setPulseOnMilestone($0) }
                )
            )
            .disabled(controller.snapshot.style == .hidden)
        }
    }
}
#endif
