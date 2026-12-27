import Foundation

public enum BoardSwapConfirmBounds {
    public static let minHoldDurationMs: Int = 150
    public static let maxHoldDurationMs: Int = 1200
    public static let defaultHoldDurationMs: Int = 350

    public static let minSwapCostThreshold: Int = 10
    public static let maxSwapCostThreshold: Int = 500
    public static let defaultSwapCostThreshold: Int = 100

    public static func isValidHoldDurationMs(_ value: Int) -> Bool {
        value >= minHoldDurationMs && value <= maxHoldDurationMs
    }

    public static func clampHoldDurationMs(_ value: Int) -> Int {
        Swift.min(maxHoldDurationMs, Swift.max(minHoldDurationMs, value))
    }

    public static func isValidSwapCostThreshold(_ value: Int) -> Bool {
        value >= minSwapCostThreshold && value <= maxSwapCostThreshold
    }

    public static func clampSwapCostThreshold(_ value: Int) -> Int {
        Swift.min(maxSwapCostThreshold, Swift.max(minSwapCostThreshold, value))
    }
}

public enum BoardSwapConfirmStyle: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case prompt
    case holdToConfirm
    case doubleTap

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .prompt:
            return "Prompt Dialog"
        case .holdToConfirm:
            return "Hold to Confirm"
        case .doubleTap:
            return "Double Tap"
        }
    }
}

public struct BoardSwapConfirmPreferencesSnapshot: Codable, Equatable, Sendable {
    public let isEnabled: Bool
    public let style: BoardSwapConfirmStyle
    public let holdDurationMs: Int
    public let swapCostThreshold: Int
    public let playHapticOnConfirm: Bool

    public init(
        isEnabled: Bool = true,
        style: BoardSwapConfirmStyle = .prompt,
        holdDurationMs: Int = BoardSwapConfirmBounds.defaultHoldDurationMs,
        swapCostThreshold: Int = BoardSwapConfirmBounds.defaultSwapCostThreshold,
        playHapticOnConfirm: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.holdDurationMs = BoardSwapConfirmBounds.clampHoldDurationMs(holdDurationMs)
        self.swapCostThreshold = BoardSwapConfirmBounds.clampSwapCostThreshold(swapCostThreshold)
        self.playHapticOnConfirm = playHapticOnConfirm
    }

    public static let `default` = BoardSwapConfirmPreferencesSnapshot()

    public func requiresConfirmation(moveCost: Int) -> Bool {
        guard isEnabled else {
            return false
        }
        return moveCost >= swapCostThreshold
    }

    public func holdProgress(elapsedMs: Double) -> Double {
        guard elapsedMs.isFinite, elapsedMs > 0 else {
            return 0
        }
        let duration = Double(holdDurationMs)
        guard duration.isFinite, duration > 0 else {
            return 1
        }
        return Swift.min(1.0, elapsedMs / duration)
    }

    public func validated() -> BoardSwapConfirmPreferencesSnapshot {
        BoardSwapConfirmPreferencesSnapshot(
            isEnabled: isEnabled,
            style: style,
            holdDurationMs: holdDurationMs,
            swapCostThreshold: swapCostThreshold,
            playHapticOnConfirm: playHapticOnConfirm
        )
    }

    private enum CodingKeys: String, CodingKey {
        case isEnabled
        case style
        case holdDurationMs
        case swapCostThreshold
        case playHapticOnConfirm
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let isEnabled = try container.decode(Bool.self, forKey: .isEnabled)
        let style = try container.decode(BoardSwapConfirmStyle.self, forKey: .style)
        let holdDurationMs = try container.decode(Int.self, forKey: .holdDurationMs)
        let swapCostThreshold = try container.decode(Int.self, forKey: .swapCostThreshold)
        let playHapticOnConfirm = try container.decode(Bool.self, forKey: .playHapticOnConfirm)

        guard BoardSwapConfirmBounds.isValidHoldDurationMs(holdDurationMs) else {
            throw DecodingError.dataCorruptedError(
                forKey: .holdDurationMs,
                in: container,
                debugDescription: "holdDurationMs out of range"
            )
        }
        guard BoardSwapConfirmBounds.isValidSwapCostThreshold(swapCostThreshold) else {
            throw DecodingError.dataCorruptedError(
                forKey: .swapCostThreshold,
                in: container,
                debugDescription: "swapCostThreshold out of range"
            )
        }

        self.isEnabled = isEnabled
        self.style = style
        self.holdDurationMs = holdDurationMs
        self.swapCostThreshold = swapCostThreshold
        self.playHapticOnConfirm = playHapticOnConfirm
    }
}

public enum BoardSwapConfirmPreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed(String)

    public var displayMessage: String {
        switch self {
        case .corruptedData:
            return "Saved swap confirmation preferences are corrupted. Defaults were restored."
        case .saveFailed(let reason):
            return "Could not save swap confirmation preferences: \(reason)"
        }
    }
}

public protocol BoardSwapConfirmPreferencesStore: AnyObject {
    func load() -> Result<BoardSwapConfirmPreferencesSnapshot?, BoardSwapConfirmPreferencesError>
    func save(_ snapshot: BoardSwapConfirmPreferencesSnapshot) -> Result<Void, BoardSwapConfirmPreferencesError>
    func clear() -> Result<Void, BoardSwapConfirmPreferencesError>
}

public final class InMemoryBoardSwapConfirmPreferencesStore: BoardSwapConfirmPreferencesStore {
    private var stored: BoardSwapConfirmPreferencesSnapshot?
    public var nextLoadError: BoardSwapConfirmPreferencesError?
    public var nextSaveError: BoardSwapConfirmPreferencesError?
    public var nextClearError: BoardSwapConfirmPreferencesError?
    public private(set) var saveCount: Int = 0
    public private(set) var clearCount: Int = 0

    public init(initial: BoardSwapConfirmPreferencesSnapshot? = nil) {
        self.stored = initial
    }

    public func load() -> Result<BoardSwapConfirmPreferencesSnapshot?, BoardSwapConfirmPreferencesError> {
        if let error = nextLoadError {
            nextLoadError = nil
            return .failure(error)
        }
        return .success(stored)
    }

    public func save(_ snapshot: BoardSwapConfirmPreferencesSnapshot) -> Result<Void, BoardSwapConfirmPreferencesError> {
        if let error = nextSaveError {
            nextSaveError = nil
            return .failure(error)
        }
        stored = snapshot.validated()
        saveCount += 1
        return .success(())
    }

    public func clear() -> Result<Void, BoardSwapConfirmPreferencesError> {
        if let error = nextClearError {
            nextClearError = nil
            return .failure(error)
        }
        stored = nil
        clearCount += 1
        return .success(())
    }
}

public final class UserDefaultsBoardSwapConfirmPreferencesStore: BoardSwapConfirmPreferencesStore {
    public static let defaultStorageKey = "com.puzzlegame.boardSwapConfirmPreferences.v1"

    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = UserDefaultsBoardSwapConfirmPreferencesStore.defaultStorageKey
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() -> Result<BoardSwapConfirmPreferencesSnapshot?, BoardSwapConfirmPreferencesError> {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return .success(nil)
        }
        do {
            let decoded = try decoder.decode(BoardSwapConfirmPreferencesSnapshot.self, from: data)
            return .success(decoded)
        } catch {
            return .failure(.corruptedData)
        }
    }

    public func save(_ snapshot: BoardSwapConfirmPreferencesSnapshot) -> Result<Void, BoardSwapConfirmPreferencesError> {
        do {
            let data = try encoder.encode(snapshot.validated())
            userDefaults.set(data, forKey: storageKey)
            return .success(())
        } catch {
            return .failure(.saveFailed(error.localizedDescription))
        }
    }

    public func clear() -> Result<Void, BoardSwapConfirmPreferencesError> {
        userDefaults.removeObject(forKey: storageKey)
        return .success(())
    }
}

@MainActor
public final class BoardSwapConfirmPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: BoardSwapConfirmPreferencesSnapshot
    @Published public private(set) var error: BoardSwapConfirmPreferencesError?

    private let store: BoardSwapConfirmPreferencesStore

    public init(store: BoardSwapConfirmPreferencesStore = UserDefaultsBoardSwapConfirmPreferencesStore()) {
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
        apply(BoardSwapConfirmPreferencesSnapshot(
            isEnabled: value,
            style: snapshot.style,
            holdDurationMs: snapshot.holdDurationMs,
            swapCostThreshold: snapshot.swapCostThreshold,
            playHapticOnConfirm: snapshot.playHapticOnConfirm
        ))
    }

    @discardableResult
    public func setStyle(_ value: BoardSwapConfirmStyle) -> Bool {
        apply(BoardSwapConfirmPreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            style: value,
            holdDurationMs: snapshot.holdDurationMs,
            swapCostThreshold: snapshot.swapCostThreshold,
            playHapticOnConfirm: snapshot.playHapticOnConfirm
        ))
    }

    @discardableResult
    public func setHoldDurationMs(_ value: Int) -> Bool {
        apply(BoardSwapConfirmPreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            style: snapshot.style,
            holdDurationMs: value,
            swapCostThreshold: snapshot.swapCostThreshold,
            playHapticOnConfirm: snapshot.playHapticOnConfirm
        ))
    }

    @discardableResult
    public func setSwapCostThreshold(_ value: Int) -> Bool {
        apply(BoardSwapConfirmPreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            style: snapshot.style,
            holdDurationMs: snapshot.holdDurationMs,
            swapCostThreshold: value,
            playHapticOnConfirm: snapshot.playHapticOnConfirm
        ))
    }

    @discardableResult
    public func setPlayHapticOnConfirm(_ value: Bool) -> Bool {
        apply(BoardSwapConfirmPreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            style: snapshot.style,
            holdDurationMs: snapshot.holdDurationMs,
            swapCostThreshold: snapshot.swapCostThreshold,
            playHapticOnConfirm: value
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

    private func apply(_ candidate: BoardSwapConfirmPreferencesSnapshot) -> Bool {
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

public struct BoardSwapConfirmPreferencesErrorBannerView: View {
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

public struct BoardSwapConfirmPreferencesCardView: View {
    @ObservedObject private var controller: BoardSwapConfirmPreferencesController

    public init(controller: BoardSwapConfirmPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Board Swap Confirmation")
                .font(.headline)

            if let error = controller.error {
                BoardSwapConfirmPreferencesErrorBannerView(
                    message: error.displayMessage,
                    onDismiss: { controller.dismissError() }
                )
            }

            Toggle(
                "Confirm Board Swaps",
                isOn: Binding(
                    get: { controller.snapshot.isEnabled },
                    set: { controller.setEnabled($0) }
                )
            )

            Picker(
                "Confirmation Style",
                selection: Binding(
                    get: { controller.snapshot.style },
                    set: { controller.setStyle($0) }
                )
            ) {
                ForEach(BoardSwapConfirmStyle.allCases) { style in
                    Text(style.displayName).tag(style)
                }
            }
            .disabled(!controller.snapshot.isEnabled)

            Stepper(
                value: Binding(
                    get: { controller.snapshot.holdDurationMs },
                    set: { controller.setHoldDurationMs($0) }
                ),
                in: BoardSwapConfirmBounds.minHoldDurationMs...BoardSwapConfirmBounds.maxHoldDurationMs,
                step: 50
            ) {
                Text("Hold Duration: \(controller.snapshot.holdDurationMs) ms")
            }
            .disabled(!controller.snapshot.isEnabled || controller.snapshot.style != .holdToConfirm)

            Stepper(
                value: Binding(
                    get: { controller.snapshot.swapCostThreshold },
                    set: { controller.setSwapCostThreshold($0) }
                ),
                in: BoardSwapConfirmBounds.minSwapCostThreshold...BoardSwapConfirmBounds.maxSwapCostThreshold,
                step: 10
            ) {
                Text("Cost Threshold: \(controller.snapshot.swapCostThreshold)")
            }
            .disabled(!controller.snapshot.isEnabled)

            Toggle(
                "Play Haptic on Confirm",
                isOn: Binding(
                    get: { controller.snapshot.playHapticOnConfirm },
                    set: { controller.setPlayHapticOnConfirm($0) }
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
