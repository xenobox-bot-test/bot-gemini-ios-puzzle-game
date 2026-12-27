import Foundation

public enum EndgameWarningBounds {
    public static let minEmptyCellsThreshold: Int = 1
    public static let maxEmptyCellsThreshold: Int = 4
    public static let defaultEmptyCellsThreshold: Int = 2

    public static func isValidEmptyCellsThreshold(_ value: Int) -> Bool {
        value >= minEmptyCellsThreshold && value <= maxEmptyCellsThreshold
    }

    public static func clampEmptyCellsThreshold(_ value: Int) -> Int {
        Swift.min(maxEmptyCellsThreshold, Swift.max(minEmptyCellsThreshold, value))
    }
}

public enum EndgameAlertStyle: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case subtleBorder
    case pulsingGlow
    case bannerAndPulse

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .subtleBorder:
            return "Subtle Border"
        case .pulsingGlow:
            return "Pulsing Glow"
        case .bannerAndPulse:
            return "Banner and Pulse"
        }
    }
}

public enum EndgameWarningLevel: String, CaseIterable, Codable, Equatable, Sendable {
    case none
    case caution
    case critical
}

public struct EndgameWarningPreferencesSnapshot: Codable, Equatable, Sendable {
    public let isEnabled: Bool
    public let emptyCellsThreshold: Int
    public let alertStyle: EndgameAlertStyle
    public let hapticWarningEnabled: Bool
    public let soundWarningEnabled: Bool

    public init(
        isEnabled: Bool = true,
        emptyCellsThreshold: Int = EndgameWarningBounds.defaultEmptyCellsThreshold,
        alertStyle: EndgameAlertStyle = .pulsingGlow,
        hapticWarningEnabled: Bool = true,
        soundWarningEnabled: Bool = false
    ) {
        self.isEnabled = isEnabled
        self.emptyCellsThreshold = EndgameWarningBounds.clampEmptyCellsThreshold(emptyCellsThreshold)
        self.alertStyle = alertStyle
        self.hapticWarningEnabled = hapticWarningEnabled
        self.soundWarningEnabled = soundWarningEnabled
    }

    private enum CodingKeys: String, CodingKey {
        case isEnabled
        case emptyCellsThreshold
        case alertStyle
        case hapticWarningEnabled
        case soundWarningEnabled
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let decodedThreshold = try container.decode(Int.self, forKey: .emptyCellsThreshold)
        guard EndgameWarningBounds.isValidEmptyCellsThreshold(decodedThreshold) else {
            throw DecodingError.dataCorruptedError(
                forKey: .emptyCellsThreshold,
                in: container,
                debugDescription: "emptyCellsThreshold must be between 1 and 4"
            )
        }
        self.isEnabled = try container.decode(Bool.self, forKey: .isEnabled)
        self.emptyCellsThreshold = decodedThreshold
        self.alertStyle = try container.decode(EndgameAlertStyle.self, forKey: .alertStyle)
        self.hapticWarningEnabled = try container.decode(Bool.self, forKey: .hapticWarningEnabled)
        self.soundWarningEnabled = try container.decode(Bool.self, forKey: .soundWarningEnabled)
    }

    public static let `default` = EndgameWarningPreferencesSnapshot()

    public func warningLevel(emptyCells: Int, hasValidMerge: Bool) -> EndgameWarningLevel {
        guard isEnabled, emptyCells >= 0 else {
            return .none
        }
        if emptyCells == 0 && !hasValidMerge {
            return .critical
        }
        if emptyCells == 0 {
            return .critical
        }
        if emptyCells <= emptyCellsThreshold {
            return .caution
        }
        return .none
    }

    public func shouldTriggerHaptic(emptyCells: Int, hasValidMerge: Bool) -> Bool {
        hapticWarningEnabled && warningLevel(emptyCells: emptyCells, hasValidMerge: hasValidMerge) != .none
    }

    public func shouldTriggerSound(emptyCells: Int, hasValidMerge: Bool) -> Bool {
        soundWarningEnabled && warningLevel(emptyCells: emptyCells, hasValidMerge: hasValidMerge) == .critical
    }
}

public enum EndgameWarningPreferencesError: Error, Equatable, Sendable {
    case loadFailed(String)
    case saveFailed(String)
    case corruptedData(String)

    public var message: String {
        switch self {
        case .loadFailed(let detail):
            return "Failed to load endgame warning preferences: \(detail)"
        case .saveFailed(let detail):
            return "Failed to save endgame warning preferences: \(detail)"
        case .corruptedData(let detail):
            return "Endgame warning preferences were corrupted: \(detail)"
        }
    }
}

public protocol EndgameWarningPreferencesStore: AnyObject {
    func load() throws -> EndgameWarningPreferencesSnapshot?
    func save(_ snapshot: EndgameWarningPreferencesSnapshot) throws
    func clear() throws
}

public final class InMemoryEndgameWarningPreferencesStore: EndgameWarningPreferencesStore {
    public private(set) var storedSnapshot: EndgameWarningPreferencesSnapshot?
    public private(set) var saveCallCount: Int = 0
    public private(set) var clearCallCount: Int = 0
    public var forcedLoadError: EndgameWarningPreferencesError?
    public var forcedSaveError: EndgameWarningPreferencesError?

    public init(initialSnapshot: EndgameWarningPreferencesSnapshot? = nil) {
        self.storedSnapshot = initialSnapshot
    }

    public func load() throws -> EndgameWarningPreferencesSnapshot? {
        if let forcedLoadError {
            throw forcedLoadError
        }
        return storedSnapshot
    }

    public func save(_ snapshot: EndgameWarningPreferencesSnapshot) throws {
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

public final class UserDefaultsEndgameWarningPreferencesStore: EndgameWarningPreferencesStore {
    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = "com.puzzlegame.endgameWarningPreferences.v1"
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() throws -> EndgameWarningPreferencesSnapshot? {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return nil
        }
        do {
            return try decoder.decode(EndgameWarningPreferencesSnapshot.self, from: data)
        } catch {
            throw EndgameWarningPreferencesError.corruptedData(error.localizedDescription)
        }
    }

    public func save(_ snapshot: EndgameWarningPreferencesSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: storageKey)
        } catch {
            throw EndgameWarningPreferencesError.saveFailed(error.localizedDescription)
        }
    }

    public func clear() throws {
        userDefaults.removeObject(forKey: storageKey)
    }
}

@MainActor
public final class EndgameWarningPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: EndgameWarningPreferencesSnapshot
    @Published public private(set) var error: EndgameWarningPreferencesError?

    private let store: EndgameWarningPreferencesStore

    public init(store: EndgameWarningPreferencesStore) {
        self.store = store
        do {
            if let loaded = try store.load() {
                self.snapshot = loaded
                self.error = nil
            } else {
                self.snapshot = .default
                self.error = nil
            }
        } catch let prefError as EndgameWarningPreferencesError {
            self.snapshot = .default
            self.error = prefError
        } catch {
            self.snapshot = .default
            self.error = .loadFailed(error.localizedDescription)
        }
    }

    @discardableResult
    public func setEnabled(_ isEnabled: Bool) -> Bool {
        apply(
            EndgameWarningPreferencesSnapshot(
                isEnabled: isEnabled,
                emptyCellsThreshold: snapshot.emptyCellsThreshold,
                alertStyle: snapshot.alertStyle,
                hapticWarningEnabled: snapshot.hapticWarningEnabled,
                soundWarningEnabled: snapshot.soundWarningEnabled
            )
        )
    }

    @discardableResult
    public func setEmptyCellsThreshold(_ threshold: Int) -> Bool {
        apply(
            EndgameWarningPreferencesSnapshot(
                isEnabled: snapshot.isEnabled,
                emptyCellsThreshold: threshold,
                alertStyle: snapshot.alertStyle,
                hapticWarningEnabled: snapshot.hapticWarningEnabled,
                soundWarningEnabled: snapshot.soundWarningEnabled
            )
        )
    }

    @discardableResult
    public func setAlertStyle(_ style: EndgameAlertStyle) -> Bool {
        apply(
            EndgameWarningPreferencesSnapshot(
                isEnabled: snapshot.isEnabled,
                emptyCellsThreshold: snapshot.emptyCellsThreshold,
                alertStyle: style,
                hapticWarningEnabled: snapshot.hapticWarningEnabled,
                soundWarningEnabled: snapshot.soundWarningEnabled
            )
        )
    }

    @discardableResult
    public func setHapticWarningEnabled(_ enabled: Bool) -> Bool {
        apply(
            EndgameWarningPreferencesSnapshot(
                isEnabled: snapshot.isEnabled,
                emptyCellsThreshold: snapshot.emptyCellsThreshold,
                alertStyle: snapshot.alertStyle,
                hapticWarningEnabled: enabled,
                soundWarningEnabled: snapshot.soundWarningEnabled
            )
        )
    }

    @discardableResult
    public func setSoundWarningEnabled(_ enabled: Bool) -> Bool {
        apply(
            EndgameWarningPreferencesSnapshot(
                isEnabled: snapshot.isEnabled,
                emptyCellsThreshold: snapshot.emptyCellsThreshold,
                alertStyle: snapshot.alertStyle,
                hapticWarningEnabled: snapshot.hapticWarningEnabled,
                soundWarningEnabled: enabled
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
        } catch let prefError as EndgameWarningPreferencesError {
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

    private func apply(_ candidate: EndgameWarningPreferencesSnapshot) -> Bool {
        if candidate == snapshot {
            return true
        }
        do {
            try store.save(candidate)
            snapshot = candidate
            error = nil
            return true
        } catch let prefError as EndgameWarningPreferencesError {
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

public struct EndgameWarningPreferencesErrorBannerView: View {
    public let error: EndgameWarningPreferencesError
    public let onReset: () -> Void

    public init(error: EndgameWarningPreferencesError, onReset: @escaping () -> Void) {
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

public struct EndgameWarningPreferencesCardView: View {
    @ObservedObject private var controller: EndgameWarningPreferencesController

    public init(controller: EndgameWarningPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let error = controller.error {
                EndgameWarningPreferencesErrorBannerView(error: error) {
                    _ = controller.reset()
                }
            }
            Toggle(
                "Low-Space Endgame Warnings",
                isOn: Binding(
                    get: { controller.snapshot.isEnabled },
                    set: { _ = controller.setEnabled($0) }
                )
            )
            Stepper(
                "Warn at \(controller.snapshot.emptyCellsThreshold) Empty Cells",
                value: Binding(
                    get: { controller.snapshot.emptyCellsThreshold },
                    set: { _ = controller.setEmptyCellsThreshold($0) }
                ),
                in: EndgameWarningBounds.minEmptyCellsThreshold...EndgameWarningBounds.maxEmptyCellsThreshold
            )
            .disabled(!controller.snapshot.isEnabled)
            Picker(
                "Alert Style",
                selection: Binding(
                    get: { controller.snapshot.alertStyle },
                    set: { _ = controller.setAlertStyle($0) }
                )
            ) {
                ForEach(EndgameAlertStyle.allCases) { style in
                    Text(style.displayName).tag(style)
                }
            }
            .disabled(!controller.snapshot.isEnabled)
            Toggle(
                "Haptic Warning",
                isOn: Binding(
                    get: { controller.snapshot.hapticWarningEnabled },
                    set: { _ = controller.setHapticWarningEnabled($0) }
                )
            )
            .disabled(!controller.snapshot.isEnabled)
            Toggle(
                "Sound Warning on Full Board",
                isOn: Binding(
                    get: { controller.snapshot.soundWarningEnabled },
                    set: { _ = controller.setSoundWarningEnabled($0) }
                )
            )
            .disabled(!controller.snapshot.isEnabled)
        }
    }
}
#endif
