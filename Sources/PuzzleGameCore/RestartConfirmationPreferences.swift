import Foundation

public enum RestartConfirmationBounds {
    public static let minMovesThreshold: Int = 5
    public static let maxMovesThreshold: Int = 500
    public static let defaultMovesThreshold: Int = 25
    public static let minTileThreshold: Int = 128
    public static let maxTileThreshold: Int = 4096
    public static let defaultTileThreshold: Int = 512

    public static func isValidMovesThreshold(_ value: Int) -> Bool {
        value >= minMovesThreshold && value <= maxMovesThreshold
    }

    public static func clampMovesThreshold(_ value: Int) -> Int {
        Swift.min(maxMovesThreshold, Swift.max(minMovesThreshold, value))
    }

    public static func isValidTileThreshold(_ value: Int) -> Bool {
        value >= minTileThreshold && value <= maxTileThreshold
    }

    public static func clampTileThreshold(_ value: Int) -> Int {
        Swift.min(maxTileThreshold, Swift.max(minTileThreshold, value))
    }
}

public enum RestartConfirmationMode: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case off
    case afterMoveCount
    case afterHighTile
    case always

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .off:
            return "Off"
        case .afterMoveCount:
            return "After Move Count"
        case .afterHighTile:
            return "After High Tile"
        case .always:
            return "Always Confirm"
        }
    }
}

public struct RestartConfirmationPreferencesSnapshot: Codable, Equatable, Sendable {
    public let mode: RestartConfirmationMode
    public let minMovesThreshold: Int
    public let minTileThreshold: Int
    public let requireHoldToConfirm: Bool
    public let showRunSummary: Bool

    public init(
        mode: RestartConfirmationMode = .afterMoveCount,
        minMovesThreshold: Int = RestartConfirmationBounds.defaultMovesThreshold,
        minTileThreshold: Int = RestartConfirmationBounds.defaultTileThreshold,
        requireHoldToConfirm: Bool = false,
        showRunSummary: Bool = true
    ) {
        self.mode = mode
        self.minMovesThreshold = RestartConfirmationBounds.clampMovesThreshold(minMovesThreshold)
        self.minTileThreshold = RestartConfirmationBounds.clampTileThreshold(minTileThreshold)
        self.requireHoldToConfirm = requireHoldToConfirm
        self.showRunSummary = showRunSummary
    }

    public static let `default` = RestartConfirmationPreferencesSnapshot()

    public func shouldConfirmRestart(moves: Int, highestTile: Int) -> Bool {
        switch mode {
        case .off:
            return false
        case .afterMoveCount:
            return moves >= minMovesThreshold
        case .afterHighTile:
            return highestTile >= minTileThreshold
        case .always:
            return true
        }
    }

    public func validated() -> RestartConfirmationPreferencesSnapshot {
        RestartConfirmationPreferencesSnapshot(
            mode: mode,
            minMovesThreshold: minMovesThreshold,
            minTileThreshold: minTileThreshold,
            requireHoldToConfirm: requireHoldToConfirm,
            showRunSummary: showRunSummary
        )
    }

    private enum CodingKeys: String, CodingKey {
        case mode
        case minMovesThreshold
        case minTileThreshold
        case requireHoldToConfirm
        case showRunSummary
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let mode = try container.decodeIfPresent(RestartConfirmationMode.self, forKey: .mode) ?? .afterMoveCount
        let moves = try container.decodeIfPresent(Int.self, forKey: .minMovesThreshold)
            ?? RestartConfirmationBounds.defaultMovesThreshold
        let tile = try container.decodeIfPresent(Int.self, forKey: .minTileThreshold)
            ?? RestartConfirmationBounds.defaultTileThreshold
        let hold = try container.decodeIfPresent(Bool.self, forKey: .requireHoldToConfirm) ?? false
        let summary = try container.decodeIfPresent(Bool.self, forKey: .showRunSummary) ?? true

        guard RestartConfirmationBounds.isValidMovesThreshold(moves) else {
            throw DecodingError.dataCorruptedError(
                forKey: .minMovesThreshold,
                in: container,
                debugDescription: "minMovesThreshold out of bounds"
            )
        }
        guard RestartConfirmationBounds.isValidTileThreshold(tile) else {
            throw DecodingError.dataCorruptedError(
                forKey: .minTileThreshold,
                in: container,
                debugDescription: "minTileThreshold out of bounds"
            )
        }

        self.init(
            mode: mode,
            minMovesThreshold: moves,
            minTileThreshold: tile,
            requireHoldToConfirm: hold,
            showRunSummary: summary
        )
    }
}

public enum RestartConfirmationPreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed(String)

    public var userMessage: String {
        switch self {
        case .corruptedData:
            return "Saved restart confirmation settings could not be read."
        case .saveFailed(let detail):
            return "Could not save restart confirmation settings: \(detail)"
        }
    }
}

public protocol RestartConfirmationPreferencesStore: AnyObject {
    func load() -> Result<RestartConfirmationPreferencesSnapshot?, RestartConfirmationPreferencesError>
    func save(_ snapshot: RestartConfirmationPreferencesSnapshot) -> Result<Void, RestartConfirmationPreferencesError>
    func clear() -> Result<Void, RestartConfirmationPreferencesError>
}

public final class InMemoryRestartConfirmationPreferencesStore: RestartConfirmationPreferencesStore {
    public private(set) var stored: RestartConfirmationPreferencesSnapshot?
    public private(set) var saveCallCount: Int = 0
    public private(set) var clearCallCount: Int = 0
    public var nextLoadError: RestartConfirmationPreferencesError?
    public var nextSaveError: RestartConfirmationPreferencesError?
    public var nextClearError: RestartConfirmationPreferencesError?

    public init(initial: RestartConfirmationPreferencesSnapshot? = nil) {
        self.stored = initial
    }

    public func load() -> Result<RestartConfirmationPreferencesSnapshot?, RestartConfirmationPreferencesError> {
        if let error = nextLoadError {
            nextLoadError = nil
            return .failure(error)
        }
        return .success(stored?.validated())
    }

    public func save(_ snapshot: RestartConfirmationPreferencesSnapshot) -> Result<Void, RestartConfirmationPreferencesError> {
        saveCallCount += 1
        if let error = nextSaveError {
            nextSaveError = nil
            return .failure(error)
        }
        stored = snapshot.validated()
        return .success(())
    }

    public func clear() -> Result<Void, RestartConfirmationPreferencesError> {
        clearCallCount += 1
        if let error = nextClearError {
            nextClearError = nil
            return .failure(error)
        }
        stored = nil
        return .success(())
    }
}

public final class UserDefaultsRestartConfirmationPreferencesStore: RestartConfirmationPreferencesStore {
    public static let defaultStorageKey = "com.puzzlegame.restartConfirmationPreferences.v1"

    private let defaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        defaults: UserDefaults = .standard,
        storageKey: String = UserDefaultsRestartConfirmationPreferencesStore.defaultStorageKey
    ) {
        self.defaults = defaults
        self.storageKey = storageKey
    }

    public func load() -> Result<RestartConfirmationPreferencesSnapshot?, RestartConfirmationPreferencesError> {
        guard let data = defaults.data(forKey: storageKey) else {
            return .success(nil)
        }
        do {
            let decoded = try decoder.decode(RestartConfirmationPreferencesSnapshot.self, from: data)
            return .success(decoded.validated())
        } catch {
            return .failure(.corruptedData)
        }
    }

    public func save(_ snapshot: RestartConfirmationPreferencesSnapshot) -> Result<Void, RestartConfirmationPreferencesError> {
        do {
            let data = try encoder.encode(snapshot.validated())
            defaults.set(data, forKey: storageKey)
            return .success(())
        } catch {
            return .failure(.saveFailed(error.localizedDescription))
        }
    }

    public func clear() -> Result<Void, RestartConfirmationPreferencesError> {
        defaults.removeObject(forKey: storageKey)
        return .success(())
    }
}

@MainActor
public final class RestartConfirmationPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: RestartConfirmationPreferencesSnapshot
    @Published public private(set) var error: RestartConfirmationPreferencesError?

    private let store: RestartConfirmationPreferencesStore

    public init(store: RestartConfirmationPreferencesStore = InMemoryRestartConfirmationPreferencesStore()) {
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
    public func setMode(_ mode: RestartConfirmationMode) -> Bool {
        apply(
            RestartConfirmationPreferencesSnapshot(
                mode: mode,
                minMovesThreshold: snapshot.minMovesThreshold,
                minTileThreshold: snapshot.minTileThreshold,
                requireHoldToConfirm: snapshot.requireHoldToConfirm,
                showRunSummary: snapshot.showRunSummary
            )
        )
    }

    @discardableResult
    public func setMinMovesThreshold(_ moves: Int) -> Bool {
        apply(
            RestartConfirmationPreferencesSnapshot(
                mode: snapshot.mode,
                minMovesThreshold: moves,
                minTileThreshold: snapshot.minTileThreshold,
                requireHoldToConfirm: snapshot.requireHoldToConfirm,
                showRunSummary: snapshot.showRunSummary
            )
        )
    }

    @discardableResult
    public func setMinTileThreshold(_ tile: Int) -> Bool {
        apply(
            RestartConfirmationPreferencesSnapshot(
                mode: snapshot.mode,
                minMovesThreshold: snapshot.minMovesThreshold,
                minTileThreshold: tile,
                requireHoldToConfirm: snapshot.requireHoldToConfirm,
                showRunSummary: snapshot.showRunSummary
            )
        )
    }

    @discardableResult
    public func setRequireHoldToConfirm(_ enabled: Bool) -> Bool {
        apply(
            RestartConfirmationPreferencesSnapshot(
                mode: snapshot.mode,
                minMovesThreshold: snapshot.minMovesThreshold,
                minTileThreshold: snapshot.minTileThreshold,
                requireHoldToConfirm: enabled,
                showRunSummary: snapshot.showRunSummary
            )
        )
    }

    @discardableResult
    public func setShowRunSummary(_ enabled: Bool) -> Bool {
        apply(
            RestartConfirmationPreferencesSnapshot(
                mode: snapshot.mode,
                minMovesThreshold: snapshot.minMovesThreshold,
                minTileThreshold: snapshot.minTileThreshold,
                requireHoldToConfirm: snapshot.requireHoldToConfirm,
                showRunSummary: enabled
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

    private func apply(_ candidate: RestartConfirmationPreferencesSnapshot) -> Bool {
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

public struct RestartConfirmationPreferencesErrorBannerView: View {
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

public struct RestartConfirmationPreferencesCardView: View {
    @ObservedObject public var controller: RestartConfirmationPreferencesController

    public init(controller: RestartConfirmationPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let error = controller.error {
                RestartConfirmationPreferencesErrorBannerView(
                    message: error.userMessage,
                    onDismiss: { controller.dismissError() }
                )
            }
            Picker(
                "Restart Confirmation",
                selection: Binding(
                    get: { controller.snapshot.mode },
                    set: { _ = controller.setMode($0) }
                )
            ) {
                ForEach(RestartConfirmationMode.allCases) { option in
                    Text(option.displayName).tag(option)
                }
            }
            Stepper(
                "Min Moves: \(controller.snapshot.minMovesThreshold)",
                value: Binding(
                    get: { controller.snapshot.minMovesThreshold },
                    set: { _ = controller.setMinMovesThreshold($0) }
                ),
                in: RestartConfirmationBounds.minMovesThreshold...RestartConfirmationBounds.maxMovesThreshold,
                step: 5
            )
            .disabled(controller.snapshot.mode != .afterMoveCount)
            Stepper(
                "Min Tile: \(controller.snapshot.minTileThreshold)",
                value: Binding(
                    get: { controller.snapshot.minTileThreshold },
                    set: { _ = controller.setMinTileThreshold($0) }
                ),
                in: RestartConfirmationBounds.minTileThreshold...RestartConfirmationBounds.maxTileThreshold,
                step: 128
            )
            .disabled(controller.snapshot.mode != .afterHighTile)
            Toggle(
                "Require Hold to Confirm",
                isOn: Binding(
                    get: { controller.snapshot.requireHoldToConfirm },
                    set: { _ = controller.setRequireHoldToConfirm($0) }
                )
            )
            .disabled(controller.snapshot.mode == .off)
            Toggle(
                "Show Run Summary",
                isOn: Binding(
                    get: { controller.snapshot.showRunSummary },
                    set: { _ = controller.setShowRunSummary($0) }
                )
            )
            .disabled(controller.snapshot.mode == .off)
        }
    }
}
#endif
