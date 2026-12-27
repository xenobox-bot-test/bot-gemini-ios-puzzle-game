import Foundation

public enum GamepadButtonLayout: String, Codable, CaseIterable, Equatable, Hashable, Sendable, Identifiable {
    case standard
    case swappedConfirmCancel
    case dpadOnly

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .standard:
            return "Standard (A Confirm / B Undo)"
        case .swappedConfirmCancel:
            return "Swapped (B Confirm / A Undo)"
        case .dpadOnly:
            return "D-Pad Only"
        }
    }
}

public enum GamepadDeadzoneBounds {
    public static let minPercent: Int = 5
    public static let maxPercent: Int = 45
    public static let defaultPercent: Int = 15
    public static let stepPercent: Int = 5

    public static func isValid(_ value: Int) -> Bool {
        value >= minPercent && value <= maxPercent && value % stepPercent == 0
    }
}

public enum GamepadRepeatDelayBounds {
    public static let minMilliseconds: Int = 100
    public static let maxMilliseconds: Int = 600
    public static let defaultMilliseconds: Int = 250
    public static let stepMilliseconds: Int = 50

    public static func isValid(_ value: Int) -> Bool {
        value >= minMilliseconds && value <= maxMilliseconds && value % stepMilliseconds == 0
    }
}

public struct GamepadControllerPreferencesSnapshot: Codable, Equatable, Sendable {
    public let enabled: Bool
    public let buttonLayout: GamepadButtonLayout
    public let analogDeadzonePercent: Int
    public let directionalRepeatDelayMs: Int
    public let rumbleEnabled: Bool

    public init(
        enabled: Bool = true,
        buttonLayout: GamepadButtonLayout = .standard,
        analogDeadzonePercent: Int = GamepadDeadzoneBounds.defaultPercent,
        directionalRepeatDelayMs: Int = GamepadRepeatDelayBounds.defaultMilliseconds,
        rumbleEnabled: Bool = true
    ) {
        self.enabled = enabled
        self.buttonLayout = buttonLayout
        let clampedDeadzone = min(
            GamepadDeadzoneBounds.maxPercent,
            max(GamepadDeadzoneBounds.minPercent, analogDeadzonePercent)
        )
        self.analogDeadzonePercent = (clampedDeadzone / GamepadDeadzoneBounds.stepPercent) * GamepadDeadzoneBounds.stepPercent
        let clampedDelay = min(
            GamepadRepeatDelayBounds.maxMilliseconds,
            max(GamepadRepeatDelayBounds.minMilliseconds, directionalRepeatDelayMs)
        )
        self.directionalRepeatDelayMs = (clampedDelay / GamepadRepeatDelayBounds.stepMilliseconds) * GamepadRepeatDelayBounds.stepMilliseconds
        self.rumbleEnabled = rumbleEnabled
    }

    private enum CodingKeys: String, CodingKey {
        case enabled
        case buttonLayout
        case analogDeadzonePercent
        case directionalRepeatDelayMs
        case rumbleEnabled
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let deadzone = try container.decode(Int.self, forKey: .analogDeadzonePercent)
        guard GamepadDeadzoneBounds.isValid(deadzone) else {
            throw DecodingError.dataCorruptedError(
                forKey: .analogDeadzonePercent,
                in: container,
                debugDescription: "analogDeadzonePercent out of bounds or unaligned"
            )
        }
        let repeatDelay = try container.decode(Int.self, forKey: .directionalRepeatDelayMs)
        guard GamepadRepeatDelayBounds.isValid(repeatDelay) else {
            throw DecodingError.dataCorruptedError(
                forKey: .directionalRepeatDelayMs,
                in: container,
                debugDescription: "directionalRepeatDelayMs out of bounds or unaligned"
            )
        }
        self.enabled = try container.decode(Bool.self, forKey: .enabled)
        self.buttonLayout = try container.decode(GamepadButtonLayout.self, forKey: .buttonLayout)
        self.analogDeadzonePercent = deadzone
        self.directionalRepeatDelayMs = repeatDelay
        self.rumbleEnabled = try container.decode(Bool.self, forKey: .rumbleEnabled)
    }

    public static let `default` = GamepadControllerPreferencesSnapshot()

    public func shouldAcceptStickMagnitude(_ magnitude: Double) -> Bool {
        guard enabled, buttonLayout != .dpadOnly, magnitude.isFinite, magnitude >= 0 else {
            return false
        }
        let threshold = Double(analogDeadzonePercent) / 100.0
        return magnitude >= threshold
    }
}

public enum GamepadControllerPreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case invalidDeadzonePercent(Int)
    case invalidRepeatDelayMs(Int)
    case persistenceFailure(String)

    public var userMessage: String {
        switch self {
        case .corruptedData:
            return "Saved gamepad preferences could not be read. Reset to defaults to continue."
        case .invalidDeadzonePercent(let value):
            return "Deadzone \(value)% must be between \(GamepadDeadzoneBounds.minPercent)% and \(GamepadDeadzoneBounds.maxPercent)% in \(GamepadDeadzoneBounds.stepPercent)% steps."
        case .invalidRepeatDelayMs(let value):
            return "Repeat delay \(value)ms must be between \(GamepadRepeatDelayBounds.minMilliseconds)ms and \(GamepadRepeatDelayBounds.maxMilliseconds)ms in \(GamepadRepeatDelayBounds.stepMilliseconds)ms steps."
        case .persistenceFailure(let detail):
            return "Could not save gamepad preferences: \(detail)"
        }
    }
}

public protocol GamepadControllerPreferencesStore: AnyObject {
    func load() throws -> GamepadControllerPreferencesSnapshot?
    func save(_ snapshot: GamepadControllerPreferencesSnapshot) throws
    func clear() throws
}

public final class InMemoryGamepadControllerPreferencesStore: GamepadControllerPreferencesStore {
    public var storedSnapshot: GamepadControllerPreferencesSnapshot?
    public var loadError: GamepadControllerPreferencesError?
    public var saveError: GamepadControllerPreferencesError?
    public var clearError: GamepadControllerPreferencesError?
    public private(set) var saveCallCount: Int = 0

    public init(initial: GamepadControllerPreferencesSnapshot? = nil) {
        self.storedSnapshot = initial
    }

    public func load() throws -> GamepadControllerPreferencesSnapshot? {
        if let loadError {
            throw loadError
        }
        return storedSnapshot
    }

    public func save(_ snapshot: GamepadControllerPreferencesSnapshot) throws {
        if let saveError {
            throw saveError
        }
        saveCallCount += 1
        storedSnapshot = snapshot
    }

    public func clear() throws {
        if let clearError {
            throw clearError
        }
        storedSnapshot = nil
    }
}

public final class UserDefaultsGamepadControllerPreferencesStore: GamepadControllerPreferencesStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.gamepad_controller_preferences.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> GamepadControllerPreferencesSnapshot? {
        guard let data = userDefaults.data(forKey: key) else {
            return nil
        }
        do {
            return try decoder.decode(GamepadControllerPreferencesSnapshot.self, from: data)
        } catch {
            throw GamepadControllerPreferencesError.corruptedData
        }
    }

    public func save(_ snapshot: GamepadControllerPreferencesSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw GamepadControllerPreferencesError.persistenceFailure(error.localizedDescription)
        }
    }

    public func clear() throws {
        userDefaults.removeObject(forKey: key)
    }
}

@MainActor
public final class GamepadControllerPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: GamepadControllerPreferencesSnapshot
    @Published public private(set) var error: GamepadControllerPreferencesError?
    @Published public private(set) var isCorrupted: Bool = false

    private let store: GamepadControllerPreferencesStore

    public init(store: GamepadControllerPreferencesStore) {
        self.store = store
        do {
            self.snapshot = try store.load() ?? .default
        } catch let prefError as GamepadControllerPreferencesError {
            self.snapshot = .default
            self.error = prefError
            if prefError == .corruptedData {
                self.isCorrupted = true
            }
        } catch {
            self.snapshot = .default
            self.error = .persistenceFailure(error.localizedDescription)
        }
    }

    @discardableResult
    public func setEnabled(_ enabled: Bool) -> Bool {
        update(
            GamepadControllerPreferencesSnapshot(
                enabled: enabled,
                buttonLayout: snapshot.buttonLayout,
                analogDeadzonePercent: snapshot.analogDeadzonePercent,
                directionalRepeatDelayMs: snapshot.directionalRepeatDelayMs,
                rumbleEnabled: snapshot.rumbleEnabled
            )
        )
    }

    @discardableResult
    public func setButtonLayout(_ layout: GamepadButtonLayout) -> Bool {
        update(
            GamepadControllerPreferencesSnapshot(
                enabled: snapshot.enabled,
                buttonLayout: layout,
                analogDeadzonePercent: snapshot.analogDeadzonePercent,
                directionalRepeatDelayMs: snapshot.directionalRepeatDelayMs,
                rumbleEnabled: snapshot.rumbleEnabled
            )
        )
    }

    @discardableResult
    public func setAnalogDeadzonePercent(_ percent: Int) -> Bool {
        if isCorrupted {
            error = .corruptedData
            return false
        }
        guard GamepadDeadzoneBounds.isValid(percent) else {
            error = .invalidDeadzonePercent(percent)
            return false
        }
        return update(
            GamepadControllerPreferencesSnapshot(
                enabled: snapshot.enabled,
                buttonLayout: snapshot.buttonLayout,
                analogDeadzonePercent: percent,
                directionalRepeatDelayMs: snapshot.directionalRepeatDelayMs,
                rumbleEnabled: snapshot.rumbleEnabled
            )
        )
    }

    @discardableResult
    public func setDirectionalRepeatDelayMs(_ milliseconds: Int) -> Bool {
        if isCorrupted {
            error = .corruptedData
            return false
        }
        guard GamepadRepeatDelayBounds.isValid(milliseconds) else {
            error = .invalidRepeatDelayMs(milliseconds)
            return false
        }
        return update(
            GamepadControllerPreferencesSnapshot(
                enabled: snapshot.enabled,
                buttonLayout: snapshot.buttonLayout,
                analogDeadzonePercent: snapshot.analogDeadzonePercent,
                directionalRepeatDelayMs: milliseconds,
                rumbleEnabled: snapshot.rumbleEnabled
            )
        )
    }

    @discardableResult
    public func setRumbleEnabled(_ enabled: Bool) -> Bool {
        update(
            GamepadControllerPreferencesSnapshot(
                enabled: snapshot.enabled,
                buttonLayout: snapshot.buttonLayout,
                analogDeadzonePercent: snapshot.analogDeadzonePercent,
                directionalRepeatDelayMs: snapshot.directionalRepeatDelayMs,
                rumbleEnabled: enabled
            )
        )
    }

    @discardableResult
    public func reset() -> Bool {
        do {
            try store.clear()
            snapshot = .default
            error = nil
            isCorrupted = false
            return true
        } catch let prefError as GamepadControllerPreferencesError {
            error = prefError
            return false
        } catch {
            self.error = .persistenceFailure(error.localizedDescription)
            return false
        }
    }

    private func update(_ next: GamepadControllerPreferencesSnapshot) -> Bool {
        if isCorrupted {
            error = .corruptedData
            return false
        }
        guard next != snapshot else {
            return true
        }
        do {
            try store.save(next)
            snapshot = next
            error = nil
            return true
        } catch let prefError as GamepadControllerPreferencesError {
            error = prefError
            return false
        } catch {
            self.error = .persistenceFailure(error.localizedDescription)
            return false
        }
    }
}

#if canImport(SwiftUI)
import SwiftUI

public struct GamepadControllerPreferencesErrorBannerView: View {
    public let error: GamepadControllerPreferencesError
    public let onReset: () -> Void

    public init(error: GamepadControllerPreferencesError, onReset: @escaping () -> Void) {
        self.error = error
        self.onReset = onReset
    }

    public var body: some View {
        HStack(spacing: 12) {
            Text(error.userMessage)
                .font(.footnote)
            Spacer()
            Button("Reset", action: onReset)
                .font(.footnote.weight(.semibold))
        }
        .padding(10)
    }
}

public struct GamepadControllerPreferencesCardView: View {
    @ObservedObject private var controller: GamepadControllerPreferencesController

    public init(controller: GamepadControllerPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let error = controller.error {
                GamepadControllerPreferencesErrorBannerView(error: error) {
                    _ = controller.reset()
                }
            }
            Toggle(
                "Enable Game Controller",
                isOn: Binding(
                    get: { controller.snapshot.enabled },
                    set: { _ = controller.setEnabled($0) }
                )
            )
            Picker(
                "Button Layout",
                selection: Binding(
                    get: { controller.snapshot.buttonLayout },
                    set: { _ = controller.setButtonLayout($0) }
                )
            ) {
                ForEach(GamepadButtonLayout.allCases) { layout in
                    Text(layout.displayName).tag(layout)
                }
            }
            .disabled(!controller.snapshot.enabled)
            Stepper(
                "Analog Deadzone: \(controller.snapshot.analogDeadzonePercent)%",
                value: Binding(
                    get: { controller.snapshot.analogDeadzonePercent },
                    set: { _ = controller.setAnalogDeadzonePercent($0) }
                ),
                in: GamepadDeadzoneBounds.minPercent...GamepadDeadzoneBounds.maxPercent,
                step: GamepadDeadzoneBounds.stepPercent
            )
            .disabled(!controller.snapshot.enabled || controller.snapshot.buttonLayout == .dpadOnly)
            Stepper(
                "Repeat Delay: \(controller.snapshot.directionalRepeatDelayMs)ms",
                value: Binding(
                    get: { controller.snapshot.directionalRepeatDelayMs },
                    set: { _ = controller.setDirectionalRepeatDelayMs($0) }
                ),
                in: GamepadRepeatDelayBounds.minMilliseconds...GamepadRepeatDelayBounds.maxMilliseconds,
                step: GamepadRepeatDelayBounds.stepMilliseconds
            )
            .disabled(!controller.snapshot.enabled)
            Toggle(
                "Controller Vibration",
                isOn: Binding(
                    get: { controller.snapshot.rumbleEnabled },
                    set: { _ = controller.setRumbleEnabled($0) }
                )
            )
            .disabled(!controller.snapshot.enabled)
        }
    }
}
#endif
