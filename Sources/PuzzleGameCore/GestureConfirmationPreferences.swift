import Foundation

public enum GestureConfirmationBounds {
    public static let minScoreThreshold: Int = 0
    public static let maxScoreThreshold: Int = 100_000
    public static let minHoldSeconds: Double = 0.0
    public static let maxHoldSeconds: Double = 2.0

    public static func isValidScoreThreshold(_ value: Int) -> Bool {
        value >= minScoreThreshold && value <= maxScoreThreshold
    }

    public static func isValidHoldSeconds(_ value: Double) -> Bool {
        value.isFinite && value >= minHoldSeconds && value <= maxHoldSeconds
    }
}

public enum DestructiveGameAction: String, CaseIterable, Codable, Equatable, Sendable {
    case restartGame
    case quitToMenu
    case clearHistory
}

public struct GestureConfirmationPreferencesSnapshot: Codable, Equatable, Sendable {
    public let confirmRestart: Bool
    public let confirmQuitToMenu: Bool
    public let minimumScoreForConfirm: Int
    public let holdToConfirmSeconds: Double
    public let confirmClearHistory: Bool

    public init(
        confirmRestart: Bool = true,
        confirmQuitToMenu: Bool = true,
        minimumScoreForConfirm: Int = 250,
        holdToConfirmSeconds: Double = 0.6,
        confirmClearHistory: Bool = true
    ) {
        self.confirmRestart = confirmRestart
        self.confirmQuitToMenu = confirmQuitToMenu
        self.minimumScoreForConfirm = Swift.min(
            GestureConfirmationBounds.maxScoreThreshold,
            Swift.max(GestureConfirmationBounds.minScoreThreshold, minimumScoreForConfirm)
        )
        if holdToConfirmSeconds.isFinite {
            self.holdToConfirmSeconds = Swift.min(
                GestureConfirmationBounds.maxHoldSeconds,
                Swift.max(GestureConfirmationBounds.minHoldSeconds, holdToConfirmSeconds)
            )
        } else {
            self.holdToConfirmSeconds = 0.6
        }
        self.confirmClearHistory = confirmClearHistory
    }

    private enum CodingKeys: String, CodingKey {
        case confirmRestart
        case confirmQuitToMenu
        case minimumScoreForConfirm
        case holdToConfirmSeconds
        case confirmClearHistory
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let decodedThreshold = try container.decode(Int.self, forKey: .minimumScoreForConfirm)
        guard GestureConfirmationBounds.isValidScoreThreshold(decodedThreshold) else {
            throw DecodingError.dataCorruptedError(
                forKey: .minimumScoreForConfirm,
                in: container,
                debugDescription: "minimumScoreForConfirm must be between 0 and 100000"
            )
        }
        let decodedHold = try container.decode(Double.self, forKey: .holdToConfirmSeconds)
        guard GestureConfirmationBounds.isValidHoldSeconds(decodedHold) else {
            throw DecodingError.dataCorruptedError(
                forKey: .holdToConfirmSeconds,
                in: container,
                debugDescription: "holdToConfirmSeconds must be between 0.0 and 2.0"
            )
        }
        self.confirmRestart = try container.decode(Bool.self, forKey: .confirmRestart)
        self.confirmQuitToMenu = try container.decode(Bool.self, forKey: .confirmQuitToMenu)
        self.minimumScoreForConfirm = decodedThreshold
        self.holdToConfirmSeconds = decodedHold
        self.confirmClearHistory = try container.decode(Bool.self, forKey: .confirmClearHistory)
    }

    public static let `default` = GestureConfirmationPreferencesSnapshot()

    public func requiresConfirmation(for action: DestructiveGameAction, currentScore: Int = 0) -> Bool {
        let safeScore = Swift.max(0, currentScore)
        switch action {
        case .restartGame:
            return confirmRestart && safeScore >= minimumScoreForConfirm
        case .quitToMenu:
            return confirmQuitToMenu && safeScore >= minimumScoreForConfirm
        case .clearHistory:
            return confirmClearHistory
        }
    }

    public func isHoldSatisfied(heldSeconds: Double) -> Bool {
        guard heldSeconds.isFinite, heldSeconds >= 0 else {
            return false
        }
        return heldSeconds >= holdToConfirmSeconds
    }
}

public enum GestureConfirmationPreferencesError: Error, Equatable, Sendable {
    case loadFailed(String)
    case saveFailed(String)
    case corruptedData(String)

    public var message: String {
        switch self {
        case .loadFailed(let detail):
            return "Failed to load gesture confirmation preferences: \(detail)"
        case .saveFailed(let detail):
            return "Failed to save gesture confirmation preferences: \(detail)"
        case .corruptedData(let detail):
            return "Gesture confirmation preferences were corrupted: \(detail)"
        }
    }
}

public protocol GestureConfirmationPreferencesStore: AnyObject {
    func load() throws -> GestureConfirmationPreferencesSnapshot?
    func save(_ snapshot: GestureConfirmationPreferencesSnapshot) throws
    func clear() throws
}

public final class InMemoryGestureConfirmationPreferencesStore: GestureConfirmationPreferencesStore {
    public private(set) var storedSnapshot: GestureConfirmationPreferencesSnapshot?
    public private(set) var saveCallCount: Int = 0
    public private(set) var clearCallCount: Int = 0
    public var forcedLoadError: GestureConfirmationPreferencesError?
    public var forcedSaveError: GestureConfirmationPreferencesError?

    public init(initialSnapshot: GestureConfirmationPreferencesSnapshot? = nil) {
        self.storedSnapshot = initialSnapshot
    }

    public func load() throws -> GestureConfirmationPreferencesSnapshot? {
        if let forcedLoadError {
            throw forcedLoadError
        }
        return storedSnapshot
    }

    public func save(_ snapshot: GestureConfirmationPreferencesSnapshot) throws {
        if let forcedSaveError {
            throw forcedSaveError
        }
        saveCallCount += 1
        storedSnapshot = snapshot
    }

    public func clear() throws {
        clearCallCount += 1
        storedSnapshot = nil
    }
}

public final class UserDefaultsGestureConfirmationPreferencesStore: GestureConfirmationPreferencesStore {
    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = "com.puzzlegame.gestureConfirmationPreferences.v1"
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() throws -> GestureConfirmationPreferencesSnapshot? {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return nil
        }
        do {
            return try decoder.decode(GestureConfirmationPreferencesSnapshot.self, from: data)
        } catch {
            throw GestureConfirmationPreferencesError.corruptedData(error.localizedDescription)
        }
    }

    public func save(_ snapshot: GestureConfirmationPreferencesSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: storageKey)
        } catch {
            throw GestureConfirmationPreferencesError.saveFailed(error.localizedDescription)
        }
    }

    public func clear() throws {
        userDefaults.removeObject(forKey: storageKey)
    }
}

@MainActor
public final class GestureConfirmationPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: GestureConfirmationPreferencesSnapshot
    @Published public private(set) var error: GestureConfirmationPreferencesError?

    private let store: GestureConfirmationPreferencesStore

    public init(store: GestureConfirmationPreferencesStore) {
        self.store = store
        do {
            if let loaded = try store.load() {
                self.snapshot = loaded
                self.error = nil
            } else {
                self.snapshot = .default
                self.error = nil
            }
        } catch let prefError as GestureConfirmationPreferencesError {
            self.snapshot = .default
            self.error = prefError
        } catch {
            self.snapshot = .default
            self.error = .loadFailed(error.localizedDescription)
        }
    }

    @discardableResult
    public func setConfirmRestart(_ enabled: Bool) -> Bool {
        apply(
            GestureConfirmationPreferencesSnapshot(
                confirmRestart: enabled,
                confirmQuitToMenu: snapshot.confirmQuitToMenu,
                minimumScoreForConfirm: snapshot.minimumScoreForConfirm,
                holdToConfirmSeconds: snapshot.holdToConfirmSeconds,
                confirmClearHistory: snapshot.confirmClearHistory
            )
        )
    }

    @discardableResult
    public func setConfirmQuitToMenu(_ enabled: Bool) -> Bool {
        apply(
            GestureConfirmationPreferencesSnapshot(
                confirmRestart: snapshot.confirmRestart,
                confirmQuitToMenu: enabled,
                minimumScoreForConfirm: snapshot.minimumScoreForConfirm,
                holdToConfirmSeconds: snapshot.holdToConfirmSeconds,
                confirmClearHistory: snapshot.confirmClearHistory
            )
        )
    }

    @discardableResult
    public func setMinimumScoreForConfirm(_ score: Int) -> Bool {
        apply(
            GestureConfirmationPreferencesSnapshot(
                confirmRestart: snapshot.confirmRestart,
                confirmQuitToMenu: snapshot.confirmQuitToMenu,
                minimumScoreForConfirm: score,
                holdToConfirmSeconds: snapshot.holdToConfirmSeconds,
                confirmClearHistory: snapshot.confirmClearHistory
            )
        )
    }

    @discardableResult
    public func setHoldToConfirmSeconds(_ seconds: Double) -> Bool {
        apply(
            GestureConfirmationPreferencesSnapshot(
                confirmRestart: snapshot.confirmRestart,
                confirmQuitToMenu: snapshot.confirmQuitToMenu,
                minimumScoreForConfirm: snapshot.minimumScoreForConfirm,
                holdToConfirmSeconds: seconds,
                confirmClearHistory: snapshot.confirmClearHistory
            )
        )
    }

    @discardableResult
    public func setConfirmClearHistory(_ enabled: Bool) -> Bool {
        apply(
            GestureConfirmationPreferencesSnapshot(
                confirmRestart: snapshot.confirmRestart,
                confirmQuitToMenu: snapshot.confirmQuitToMenu,
                minimumScoreForConfirm: snapshot.minimumScoreForConfirm,
                holdToConfirmSeconds: snapshot.holdToConfirmSeconds,
                confirmClearHistory: enabled
            )
        )
    }

    @discardableResult
    public func reset() -> Bool {
        do {
            try store.clear()
            snapshot = .default
            error = nil
            return true
        } catch let prefError as GestureConfirmationPreferencesError {
            error = prefError
            return false
        } catch {
            self.error = .saveFailed(error.localizedDescription)
            return false
        }
    }

    public func clearError() {
        error = nil
    }

    private func apply(_ candidate: GestureConfirmationPreferencesSnapshot) -> Bool {
        if candidate == snapshot {
            return true
        }
        do {
            try store.save(candidate)
            snapshot = candidate
            error = nil
            return true
        } catch let prefError as GestureConfirmationPreferencesError {
            error = prefError
            return false
        } catch {
            self.error = .saveFailed(error.localizedDescription)
            return false
        }
    }
}

#if canImport(SwiftUI)
import SwiftUI

public struct GestureConfirmationPreferencesErrorBannerView: View {
    public let error: GestureConfirmationPreferencesError
    public let onReset: () -> Void

    public init(error: GestureConfirmationPreferencesError, onReset: @escaping () -> Void) {
        self.error = error
        self.onReset = onReset
    }

    public var body: some View {
        HStack(alignment: .center, spacing: 12) {
            Text(error.message)
                .font(.footnote)
                .foregroundColor(.red)
            Spacer()
            Button("Reset", action: onReset)
                .font(.footnote.weight(.semibold))
        }
        .padding(10)
        .background(Color.red.opacity(0.08))
        .cornerRadius(8)
    }
}

public struct GestureConfirmationPreferencesCardView: View {
    @ObservedObject private var controller: GestureConfirmationPreferencesController

    public init(controller: GestureConfirmationPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let error = controller.error {
                GestureConfirmationPreferencesErrorBannerView(error: error) {
                    _ = controller.reset()
                }
            }
            Toggle(
                "Confirm Game Restart",
                isOn: Binding(
                    get: { controller.snapshot.confirmRestart },
                    set: { _ = controller.setConfirmRestart($0) }
                )
            )
            Toggle(
                "Confirm Quit to Menu",
                isOn: Binding(
                    get: { controller.snapshot.confirmQuitToMenu },
                    set: { _ = controller.setConfirmQuitToMenu($0) }
                )
            )
            Stepper(
                "Min Score to Confirm: \(controller.snapshot.minimumScoreForConfirm)",
                value: Binding(
                    get: { controller.snapshot.minimumScoreForConfirm },
                    set: { _ = controller.setMinimumScoreForConfirm($0) }
                ),
                in: GestureConfirmationBounds.minScoreThreshold...GestureConfirmationBounds.maxScoreThreshold,
                step: 50
            )
            .disabled(!controller.snapshot.confirmRestart && !controller.snapshot.confirmQuitToMenu)
            Stepper(
                "Hold to Confirm: \(String(format: "%.1f", controller.snapshot.holdToConfirmSeconds))s",
                value: Binding(
                    get: { controller.snapshot.holdToConfirmSeconds },
                    set: { _ = controller.setHoldToConfirmSeconds($0) }
                ),
                in: GestureConfirmationBounds.minHoldSeconds...GestureConfirmationBounds.maxHoldSeconds,
                step: 0.2
            )
            Toggle(
                "Confirm Clear History",
                isOn: Binding(
                    get: { controller.snapshot.confirmClearHistory },
                    set: { _ = controller.setConfirmClearHistory($0) }
                )
            )
        }
    }
}
#endif
