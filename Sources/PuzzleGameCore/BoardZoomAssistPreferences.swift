import Foundation

public enum BoardZoomAssistBounds {
    public static let minZoomPercent: Int = 105
    public static let maxZoomPercent: Int = 160
    public static let defaultZoomPercent: Int = 125

    public static let minAutoResetSeconds: Int = 1
    public static let maxAutoResetSeconds: Int = 10
    public static let defaultAutoResetSeconds: Int = 4

    public static func isValidZoomPercent(_ value: Int) -> Bool {
        value >= minZoomPercent && value <= maxZoomPercent
    }

    public static func clampZoomPercent(_ value: Int) -> Int {
        Swift.min(maxZoomPercent, Swift.max(minZoomPercent, value))
    }

    public static func isValidAutoResetSeconds(_ value: Int) -> Bool {
        value >= minAutoResetSeconds && value <= maxAutoResetSeconds
    }

    public static func clampAutoResetSeconds(_ value: Int) -> Int {
        Swift.min(maxAutoResetSeconds, Swift.max(minAutoResetSeconds, value))
    }
}

public enum BoardZoomAssistTrigger: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case pinch
    case doubleTap
    case autoFocusHighTile

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .pinch:
            return "Pinch Gesture"
        case .doubleTap:
            return "Double Tap"
        case .autoFocusHighTile:
            return "Auto-Focus High Tile"
        }
    }
}

public struct BoardZoomAssistPreferencesSnapshot: Codable, Equatable, Sendable {
    public let isEnabled: Bool
    public let trigger: BoardZoomAssistTrigger
    public let zoomPercent: Int
    public let autoResetSeconds: Int
    public let centerOnActiveTile: Bool

    public init(
        isEnabled: Bool = false,
        trigger: BoardZoomAssistTrigger = .doubleTap,
        zoomPercent: Int = BoardZoomAssistBounds.defaultZoomPercent,
        autoResetSeconds: Int = BoardZoomAssistBounds.defaultAutoResetSeconds,
        centerOnActiveTile: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.trigger = trigger
        self.zoomPercent = BoardZoomAssistBounds.clampZoomPercent(zoomPercent)
        self.autoResetSeconds = BoardZoomAssistBounds.clampAutoResetSeconds(autoResetSeconds)
        self.centerOnActiveTile = centerOnActiveTile
    }

    public static let `default` = BoardZoomAssistPreferencesSnapshot()

    public func maxZoomFactor() -> Double {
        guard isEnabled else {
            return 1.0
        }
        let factor = Double(zoomPercent) / 100.0
        return factor.isFinite ? factor : 1.0
    }

    public func resolvedZoomFactor(requestedScale: Double) -> Double {
        guard isEnabled, requestedScale.isFinite, requestedScale > 1.0 else {
            return 1.0
        }
        let cap = maxZoomFactor()
        return Swift.min(cap, requestedScale)
    }

    public func validated() -> BoardZoomAssistPreferencesSnapshot {
        BoardZoomAssistPreferencesSnapshot(
            isEnabled: isEnabled,
            trigger: trigger,
            zoomPercent: zoomPercent,
            autoResetSeconds: autoResetSeconds,
            centerOnActiveTile: centerOnActiveTile
        )
    }

    private enum CodingKeys: String, CodingKey {
        case isEnabled
        case trigger
        case zoomPercent
        case autoResetSeconds
        case centerOnActiveTile
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let isEnabled = try container.decode(Bool.self, forKey: .isEnabled)
        let trigger = try container.decode(BoardZoomAssistTrigger.self, forKey: .trigger)
        let zoomPercent = try container.decode(Int.self, forKey: .zoomPercent)
        let autoResetSeconds = try container.decode(Int.self, forKey: .autoResetSeconds)
        let centerOnActiveTile = try container.decode(Bool.self, forKey: .centerOnActiveTile)

        guard BoardZoomAssistBounds.isValidZoomPercent(zoomPercent) else {
            throw DecodingError.dataCorruptedError(
                forKey: .zoomPercent,
                in: container,
                debugDescription: "zoomPercent out of range"
            )
        }
        guard BoardZoomAssistBounds.isValidAutoResetSeconds(autoResetSeconds) else {
            throw DecodingError.dataCorruptedError(
                forKey: .autoResetSeconds,
                in: container,
                debugDescription: "autoResetSeconds out of range"
            )
        }

        self.isEnabled = isEnabled
        self.trigger = trigger
        self.zoomPercent = zoomPercent
        self.autoResetSeconds = autoResetSeconds
        self.centerOnActiveTile = centerOnActiveTile
    }
}

public enum BoardZoomAssistPreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed(String)

    public var displayMessage: String {
        switch self {
        case .corruptedData:
            return "Saved board zoom assist preferences are corrupted. Defaults were restored."
        case .saveFailed(let reason):
            return "Could not save board zoom assist preferences: \(reason)"
        }
    }
}

public protocol BoardZoomAssistPreferencesStore: AnyObject {
    func load() -> Result<BoardZoomAssistPreferencesSnapshot?, BoardZoomAssistPreferencesError>
    func save(_ snapshot: BoardZoomAssistPreferencesSnapshot) -> Result<Void, BoardZoomAssistPreferencesError>
    func clear() -> Result<Void, BoardZoomAssistPreferencesError>
}

public final class InMemoryBoardZoomAssistPreferencesStore: BoardZoomAssistPreferencesStore {
    private var stored: BoardZoomAssistPreferencesSnapshot?
    public var nextLoadError: BoardZoomAssistPreferencesError?
    public var nextSaveError: BoardZoomAssistPreferencesError?
    public var nextClearError: BoardZoomAssistPreferencesError?
    public private(set) var saveCount: Int = 0
    public private(set) var clearCount: Int = 0

    public init(initial: BoardZoomAssistPreferencesSnapshot? = nil) {
        self.stored = initial
    }

    public func load() -> Result<BoardZoomAssistPreferencesSnapshot?, BoardZoomAssistPreferencesError> {
        if let error = nextLoadError {
            nextLoadError = nil
            return .failure(error)
        }
        return .success(stored)
    }

    public func save(_ snapshot: BoardZoomAssistPreferencesSnapshot) -> Result<Void, BoardZoomAssistPreferencesError> {
        if let error = nextSaveError {
            nextSaveError = nil
            return .failure(error)
        }
        stored = snapshot.validated()
        saveCount += 1
        return .success(())
    }

    public func clear() -> Result<Void, BoardZoomAssistPreferencesError> {
        if let error = nextClearError {
            nextClearError = nil
            return .failure(error)
        }
        stored = nil
        clearCount += 1
        return .success(())
    }
}

public final class UserDefaultsBoardZoomAssistPreferencesStore: BoardZoomAssistPreferencesStore {
    public static let defaultStorageKey = "com.puzzlegame.boardZoomAssistPreferences.v1"

    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = UserDefaultsBoardZoomAssistPreferencesStore.defaultStorageKey
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() -> Result<BoardZoomAssistPreferencesSnapshot?, BoardZoomAssistPreferencesError> {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return .success(nil)
        }
        do {
            let decoded = try decoder.decode(BoardZoomAssistPreferencesSnapshot.self, from: data)
            return .success(decoded)
        } catch {
            return .failure(.corruptedData)
        }
    }

    public func save(_ snapshot: BoardZoomAssistPreferencesSnapshot) -> Result<Void, BoardZoomAssistPreferencesError> {
        do {
            let data = try encoder.encode(snapshot.validated())
            userDefaults.set(data, forKey: storageKey)
            return .success(())
        } catch {
            return .failure(.saveFailed(error.localizedDescription))
        }
    }

    public func clear() -> Result<Void, BoardZoomAssistPreferencesError> {
        userDefaults.removeObject(forKey: storageKey)
        return .success(())
    }
}

@MainActor
public final class BoardZoomAssistPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: BoardZoomAssistPreferencesSnapshot
    @Published public private(set) var error: BoardZoomAssistPreferencesError?

    private let store: BoardZoomAssistPreferencesStore

    public init(store: BoardZoomAssistPreferencesStore = UserDefaultsBoardZoomAssistPreferencesStore()) {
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
        apply(BoardZoomAssistPreferencesSnapshot(
            isEnabled: value,
            trigger: snapshot.trigger,
            zoomPercent: snapshot.zoomPercent,
            autoResetSeconds: snapshot.autoResetSeconds,
            centerOnActiveTile: snapshot.centerOnActiveTile
        ))
    }

    @discardableResult
    public func setTrigger(_ value: BoardZoomAssistTrigger) -> Bool {
        apply(BoardZoomAssistPreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            trigger: value,
            zoomPercent: snapshot.zoomPercent,
            autoResetSeconds: snapshot.autoResetSeconds,
            centerOnActiveTile: snapshot.centerOnActiveTile
        ))
    }

    @discardableResult
    public func setZoomPercent(_ value: Int) -> Bool {
        apply(BoardZoomAssistPreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            trigger: snapshot.trigger,
            zoomPercent: value,
            autoResetSeconds: snapshot.autoResetSeconds,
            centerOnActiveTile: snapshot.centerOnActiveTile
        ))
    }

    @discardableResult
    public func setAutoResetSeconds(_ value: Int) -> Bool {
        apply(BoardZoomAssistPreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            trigger: snapshot.trigger,
            zoomPercent: snapshot.zoomPercent,
            autoResetSeconds: value,
            centerOnActiveTile: snapshot.centerOnActiveTile
        ))
    }

    @discardableResult
    public func setCenterOnActiveTile(_ value: Bool) -> Bool {
        apply(BoardZoomAssistPreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            trigger: snapshot.trigger,
            zoomPercent: snapshot.zoomPercent,
            autoResetSeconds: snapshot.autoResetSeconds,
            centerOnActiveTile: value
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

    private func apply(_ candidate: BoardZoomAssistPreferencesSnapshot) -> Bool {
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

public struct BoardZoomAssistPreferencesErrorBannerView: View {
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

public struct BoardZoomAssistPreferencesCardView: View {
    @ObservedObject private var controller: BoardZoomAssistPreferencesController

    public init(controller: BoardZoomAssistPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Board Zoom Assist")
                .font(.headline)

            if let error = controller.error {
                BoardZoomAssistPreferencesErrorBannerView(
                    message: error.displayMessage,
                    onDismiss: { controller.dismissError() }
                )
            }

            Toggle(
                "Enable Zoom Assist",
                isOn: Binding(
                    get: { controller.snapshot.isEnabled },
                    set: { controller.setEnabled($0) }
                )
            )

            Picker(
                "Activation Trigger",
                selection: Binding(
                    get: { controller.snapshot.trigger },
                    set: { controller.setTrigger($0) }
                )
            ) {
                ForEach(BoardZoomAssistTrigger.allCases) { trigger in
                    Text(trigger.displayName).tag(trigger)
                }
            }
            .disabled(!controller.snapshot.isEnabled)

            Stepper(
                value: Binding(
                    get: { controller.snapshot.zoomPercent },
                    set: { controller.setZoomPercent($0) }
                ),
                in: BoardZoomAssistBounds.minZoomPercent...BoardZoomAssistBounds.maxZoomPercent,
                step: 5
            ) {
                Text("Max Zoom: \(controller.snapshot.zoomPercent)%")
            }
            .disabled(!controller.snapshot.isEnabled)

            Stepper(
                value: Binding(
                    get: { controller.snapshot.autoResetSeconds },
                    set: { controller.setAutoResetSeconds($0) }
                ),
                in: BoardZoomAssistBounds.minAutoResetSeconds...BoardZoomAssistBounds.maxAutoResetSeconds
            ) {
                Text("Auto-Reset Delay: \(controller.snapshot.autoResetSeconds) s")
            }
            .disabled(!controller.snapshot.isEnabled)

            Toggle(
                "Center on Active Tile",
                isOn: Binding(
                    get: { controller.snapshot.centerOnActiveTile },
                    set: { controller.setCenterOnActiveTile($0) }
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
