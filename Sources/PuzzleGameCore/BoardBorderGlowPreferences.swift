import Foundation

public enum BoardBorderGlowBounds {
    public static let minIntensityPercent: Int = 10
    public static let maxIntensityPercent: Int = 100
    public static let defaultIntensityPercent: Int = 55

    public static let minComboThreshold: Int = 2
    public static let maxComboThreshold: Int = 12
    public static let defaultComboThreshold: Int = 3

    public static func isValidIntensityPercent(_ value: Int) -> Bool {
        value >= minIntensityPercent && value <= maxIntensityPercent
    }

    public static func clampIntensityPercent(_ value: Int) -> Int {
        Swift.min(maxIntensityPercent, Swift.max(minIntensityPercent, value))
    }

    public static func isValidComboThreshold(_ value: Int) -> Bool {
        value >= minComboThreshold && value <= maxComboThreshold
    }

    public static func clampComboThreshold(_ value: Int) -> Int {
        Swift.min(maxComboThreshold, Swift.max(minComboThreshold, value))
    }
}

public enum BoardBorderGlowStyle: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case ambient
    case reactive
    case breathing

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .ambient:
            return "Ambient"
        case .reactive:
            return "Combo Reactive"
        case .breathing:
            return "Breathing"
        }
    }
}

public struct BoardBorderGlowPreferencesSnapshot: Codable, Equatable, Sendable {
    public let isEnabled: Bool
    public let style: BoardBorderGlowStyle
    public let intensityPercent: Int
    public let comboThreshold: Int
    public let disableInLowPowerMode: Bool

    public init(
        isEnabled: Bool = true,
        style: BoardBorderGlowStyle = .reactive,
        intensityPercent: Int = BoardBorderGlowBounds.defaultIntensityPercent,
        comboThreshold: Int = BoardBorderGlowBounds.defaultComboThreshold,
        disableInLowPowerMode: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.intensityPercent = BoardBorderGlowBounds.clampIntensityPercent(intensityPercent)
        self.comboThreshold = BoardBorderGlowBounds.clampComboThreshold(comboThreshold)
        self.disableInLowPowerMode = disableInLowPowerMode
    }

    public static let `default` = BoardBorderGlowPreferencesSnapshot()

    public func isActive(comboCount: Int, isLowPowerMode: Bool) -> Bool {
        guard isEnabled else {
            return false
        }
        if disableInLowPowerMode && isLowPowerMode {
            return false
        }
        if style == .reactive {
            return comboCount >= comboThreshold
        }
        return true
    }

    public func resolvedOpacity(comboCount: Double, isLowPowerMode: Bool) -> Double {
        guard isEnabled, comboCount.isFinite, comboCount >= 0 else {
            return 0
        }
        if disableInLowPowerMode && isLowPowerMode {
            return 0
        }
        let base = Double(intensityPercent) / 100.0
        guard base.isFinite else {
            return 0
        }
        switch style {
        case .ambient, .breathing:
            return Swift.min(1.0, Swift.max(0.0, base))
        case .reactive:
            let threshold = Double(comboThreshold)
            guard threshold.isFinite, threshold > 0, comboCount >= threshold else {
                return 0
            }
            let boost = (comboCount - threshold) * 0.1
            guard boost.isFinite else {
                return Swift.min(1.0, base)
            }
            return Swift.min(1.0, Swift.max(0.0, base + boost))
        }
    }

    public func validated() -> BoardBorderGlowPreferencesSnapshot {
        BoardBorderGlowPreferencesSnapshot(
            isEnabled: isEnabled,
            style: style,
            intensityPercent: intensityPercent,
            comboThreshold: comboThreshold,
            disableInLowPowerMode: disableInLowPowerMode
        )
    }

    private enum CodingKeys: String, CodingKey {
        case isEnabled
        case style
        case intensityPercent
        case comboThreshold
        case disableInLowPowerMode
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let isEnabled = try container.decode(Bool.self, forKey: .isEnabled)
        let style = try container.decode(BoardBorderGlowStyle.self, forKey: .style)
        let intensityPercent = try container.decode(Int.self, forKey: .intensityPercent)
        let comboThreshold = try container.decode(Int.self, forKey: .comboThreshold)
        let disableInLowPowerMode = try container.decode(Bool.self, forKey: .disableInLowPowerMode)

        guard BoardBorderGlowBounds.isValidIntensityPercent(intensityPercent) else {
            throw DecodingError.dataCorruptedError(
                forKey: .intensityPercent,
                in: container,
                debugDescription: "intensityPercent out of range"
            )
        }
        guard BoardBorderGlowBounds.isValidComboThreshold(comboThreshold) else {
            throw DecodingError.dataCorruptedError(
                forKey: .comboThreshold,
                in: container,
                debugDescription: "comboThreshold out of range"
            )
        }

        self.isEnabled = isEnabled
        self.style = style
        self.intensityPercent = intensityPercent
        self.comboThreshold = comboThreshold
        self.disableInLowPowerMode = disableInLowPowerMode
    }
}

public enum BoardBorderGlowPreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed(String)

    public var displayMessage: String {
        switch self {
        case .corruptedData:
            return "Saved board border glow preferences are corrupted. Defaults were restored."
        case .saveFailed(let reason):
            return "Could not save board border glow preferences: \(reason)"
        }
    }
}

public protocol BoardBorderGlowPreferencesStore: AnyObject {
    func load() -> Result<BoardBorderGlowPreferencesSnapshot?, BoardBorderGlowPreferencesError>
    func save(_ snapshot: BoardBorderGlowPreferencesSnapshot) -> Result<Void, BoardBorderGlowPreferencesError>
    func clear() -> Result<Void, BoardBorderGlowPreferencesError>
}

public final class InMemoryBoardBorderGlowPreferencesStore: BoardBorderGlowPreferencesStore {
    private var stored: BoardBorderGlowPreferencesSnapshot?
    public var nextLoadError: BoardBorderGlowPreferencesError?
    public var nextSaveError: BoardBorderGlowPreferencesError?
    public var nextClearError: BoardBorderGlowPreferencesError?
    public private(set) var saveCount: Int = 0
    public private(set) var clearCount: Int = 0

    public init(initial: BoardBorderGlowPreferencesSnapshot? = nil) {
        self.stored = initial
    }

    public func load() -> Result<BoardBorderGlowPreferencesSnapshot?, BoardBorderGlowPreferencesError> {
        if let error = nextLoadError {
            nextLoadError = nil
            return .failure(error)
        }
        return .success(stored)
    }

    public func save(_ snapshot: BoardBorderGlowPreferencesSnapshot) -> Result<Void, BoardBorderGlowPreferencesError> {
        if let error = nextSaveError {
            nextSaveError = nil
            return .failure(error)
        }
        stored = snapshot.validated()
        saveCount += 1
        return .success(())
    }

    public func clear() -> Result<Void, BoardBorderGlowPreferencesError> {
        if let error = nextClearError {
            nextClearError = nil
            return .failure(error)
        }
        stored = nil
        clearCount += 1
        return .success(())
    }
}

public final class UserDefaultsBoardBorderGlowPreferencesStore: BoardBorderGlowPreferencesStore {
    public static let defaultStorageKey = "com.puzzlegame.boardBorderGlowPreferences.v1"

    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = UserDefaultsBoardBorderGlowPreferencesStore.defaultStorageKey
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() -> Result<BoardBorderGlowPreferencesSnapshot?, BoardBorderGlowPreferencesError> {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return .success(nil)
        }
        do {
            let decoded = try decoder.decode(BoardBorderGlowPreferencesSnapshot.self, from: data)
            return .success(decoded)
        } catch {
            return .failure(.corruptedData)
        }
    }

    public func save(_ snapshot: BoardBorderGlowPreferencesSnapshot) -> Result<Void, BoardBorderGlowPreferencesError> {
        do {
            let data = try encoder.encode(snapshot.validated())
            userDefaults.set(data, forKey: storageKey)
            return .success(())
        } catch {
            return .failure(.saveFailed(error.localizedDescription))
        }
    }

    public func clear() -> Result<Void, BoardBorderGlowPreferencesError> {
        userDefaults.removeObject(forKey: storageKey)
        return .success(())
    }
}

@MainActor
public final class BoardBorderGlowPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: BoardBorderGlowPreferencesSnapshot
    @Published public private(set) var error: BoardBorderGlowPreferencesError?

    private let store: BoardBorderGlowPreferencesStore

    public init(store: BoardBorderGlowPreferencesStore = UserDefaultsBoardBorderGlowPreferencesStore()) {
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
        apply(BoardBorderGlowPreferencesSnapshot(
            isEnabled: value,
            style: snapshot.style,
            intensityPercent: snapshot.intensityPercent,
            comboThreshold: snapshot.comboThreshold,
            disableInLowPowerMode: snapshot.disableInLowPowerMode
        ))
    }

    @discardableResult
    public func setStyle(_ value: BoardBorderGlowStyle) -> Bool {
        apply(BoardBorderGlowPreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            style: value,
            intensityPercent: snapshot.intensityPercent,
            comboThreshold: snapshot.comboThreshold,
            disableInLowPowerMode: snapshot.disableInLowPowerMode
        ))
    }

    @discardableResult
    public func setIntensityPercent(_ value: Int) -> Bool {
        apply(BoardBorderGlowPreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            style: snapshot.style,
            intensityPercent: value,
            comboThreshold: snapshot.comboThreshold,
            disableInLowPowerMode: snapshot.disableInLowPowerMode
        ))
    }

    @discardableResult
    public func setComboThreshold(_ value: Int) -> Bool {
        apply(BoardBorderGlowPreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            style: snapshot.style,
            intensityPercent: snapshot.intensityPercent,
            comboThreshold: value,
            disableInLowPowerMode: snapshot.disableInLowPowerMode
        ))
    }

    @discardableResult
    public func setDisableInLowPowerMode(_ value: Bool) -> Bool {
        apply(BoardBorderGlowPreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            style: snapshot.style,
            intensityPercent: snapshot.intensityPercent,
            comboThreshold: snapshot.comboThreshold,
            disableInLowPowerMode: value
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

    private func apply(_ candidate: BoardBorderGlowPreferencesSnapshot) -> Bool {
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

public struct BoardBorderGlowPreferencesErrorBannerView: View {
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

public struct BoardBorderGlowPreferencesCardView: View {
    @ObservedObject private var controller: BoardBorderGlowPreferencesController

    public init(controller: BoardBorderGlowPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Board Border Glow")
                .font(.headline)

            if let error = controller.error {
                BoardBorderGlowPreferencesErrorBannerView(
                    message: error.displayMessage,
                    onDismiss: { controller.dismissError() }
                )
            }

            Toggle(
                "Enable Border Glow",
                isOn: Binding(
                    get: { controller.snapshot.isEnabled },
                    set: { controller.setEnabled($0) }
                )
            )

            Picker(
                "Glow Style",
                selection: Binding(
                    get: { controller.snapshot.style },
                    set: { controller.setStyle($0) }
                )
            ) {
                ForEach(BoardBorderGlowStyle.allCases) { style in
                    Text(style.displayName).tag(style)
                }
            }
            .disabled(!controller.snapshot.isEnabled)

            Stepper(
                value: Binding(
                    get: { controller.snapshot.intensityPercent },
                    set: { controller.setIntensityPercent($0) }
                ),
                in: BoardBorderGlowBounds.minIntensityPercent...BoardBorderGlowBounds.maxIntensityPercent,
                step: 5
            ) {
                Text("Intensity: \(controller.snapshot.intensityPercent)%")
            }
            .disabled(!controller.snapshot.isEnabled)

            Stepper(
                value: Binding(
                    get: { controller.snapshot.comboThreshold },
                    set: { controller.setComboThreshold($0) }
                ),
                in: BoardBorderGlowBounds.minComboThreshold...BoardBorderGlowBounds.maxComboThreshold
            ) {
                Text("Combo Threshold: \(controller.snapshot.comboThreshold)")
            }
            .disabled(!controller.snapshot.isEnabled || controller.snapshot.style != .reactive)

            Toggle(
                "Disable in Low Power Mode",
                isOn: Binding(
                    get: { controller.snapshot.disableInLowPowerMode },
                    set: { controller.setDisableInLowPowerMode($0) }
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
