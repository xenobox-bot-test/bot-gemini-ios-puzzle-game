import Foundation

public enum EndgameCountdownBounds {
    public static let minTriggerEmptyCells: Int = 1
    public static let maxTriggerEmptyCells: Int = 4
    public static let defaultTriggerEmptyCells: Int = 2
    public static let minPulseIntervalMs: Int = 300
    public static let maxPulseIntervalMs: Int = 1500
    public static let defaultPulseIntervalMs: Int = 750

    public static func isValidTriggerEmptyCells(_ value: Int) -> Bool {
        value >= minTriggerEmptyCells && value <= maxTriggerEmptyCells
    }

    public static func clampTriggerEmptyCells(_ value: Int) -> Int {
        Swift.min(maxTriggerEmptyCells, Swift.max(minTriggerEmptyCells, value))
    }

    public static func isValidPulseIntervalMs(_ value: Int) -> Bool {
        value >= minPulseIntervalMs && value <= maxPulseIntervalMs
    }

    public static func clampPulseIntervalMs(_ value: Int) -> Int {
        Swift.min(maxPulseIntervalMs, Swift.max(minPulseIntervalMs, value))
    }
}

public enum EndgameCountdownStyle: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case off
    case pulse
    case dramatic

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .off:
            return "Off"
        case .pulse:
            return "Subtle Pulse"
        case .dramatic:
            return "Dramatic"
        }
    }
}

public struct EndgameCountdownPreferencesSnapshot: Codable, Equatable, Sendable {
    public let style: EndgameCountdownStyle
    public let triggerEmptyCells: Int
    public let pulseIntervalMs: Int
    public let dimSurroundingTiles: Bool
    public let playTensionHaptic: Bool

    public init(
        style: EndgameCountdownStyle = .pulse,
        triggerEmptyCells: Int = EndgameCountdownBounds.defaultTriggerEmptyCells,
        pulseIntervalMs: Int = EndgameCountdownBounds.defaultPulseIntervalMs,
        dimSurroundingTiles: Bool = false,
        playTensionHaptic: Bool = true
    ) {
        self.style = style
        self.triggerEmptyCells = EndgameCountdownBounds.clampTriggerEmptyCells(triggerEmptyCells)
        self.pulseIntervalMs = EndgameCountdownBounds.clampPulseIntervalMs(pulseIntervalMs)
        self.dimSurroundingTiles = dimSurroundingTiles
        self.playTensionHaptic = playTensionHaptic
    }

    public static let `default` = EndgameCountdownPreferencesSnapshot()

    public func isActive(emptyCellCount: Int) -> Bool {
        guard style != .off, emptyCellCount >= 0 else {
            return false
        }
        return emptyCellCount <= triggerEmptyCells
    }

    public func validated() -> EndgameCountdownPreferencesSnapshot {
        EndgameCountdownPreferencesSnapshot(
            style: style,
            triggerEmptyCells: triggerEmptyCells,
            pulseIntervalMs: pulseIntervalMs,
            dimSurroundingTiles: dimSurroundingTiles,
            playTensionHaptic: playTensionHaptic
        )
    }

    private enum CodingKeys: String, CodingKey {
        case style
        case triggerEmptyCells
        case pulseIntervalMs
        case dimSurroundingTiles
        case playTensionHaptic
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let style = try container.decodeIfPresent(EndgameCountdownStyle.self, forKey: .style) ?? .pulse
        let emptyCells = try container.decodeIfPresent(Int.self, forKey: .triggerEmptyCells)
            ?? EndgameCountdownBounds.defaultTriggerEmptyCells
        let interval = try container.decodeIfPresent(Int.self, forKey: .pulseIntervalMs)
            ?? EndgameCountdownBounds.defaultPulseIntervalMs
        let dim = try container.decodeIfPresent(Bool.self, forKey: .dimSurroundingTiles) ?? false
        let haptic = try container.decodeIfPresent(Bool.self, forKey: .playTensionHaptic) ?? true

        guard EndgameCountdownBounds.isValidTriggerEmptyCells(emptyCells) else {
            throw DecodingError.dataCorruptedError(
                forKey: .triggerEmptyCells,
                in: container,
                debugDescription: "triggerEmptyCells out of bounds"
            )
        }
        guard EndgameCountdownBounds.isValidPulseIntervalMs(interval) else {
            throw DecodingError.dataCorruptedError(
                forKey: .pulseIntervalMs,
                in: container,
                debugDescription: "pulseIntervalMs out of bounds"
            )
        }

        self.init(
            style: style,
            triggerEmptyCells: emptyCells,
            pulseIntervalMs: interval,
            dimSurroundingTiles: dim,
            playTensionHaptic: haptic
        )
    }
}

public enum EndgameCountdownPreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed(String)

    public var userMessage: String {
        switch self {
        case .corruptedData:
            return "Saved endgame countdown settings could not be read."
        case .saveFailed(let detail):
            return "Could not save endgame countdown settings: \(detail)"
        }
    }
}

public protocol EndgameCountdownPreferencesStore: AnyObject {
    func load() -> Result<EndgameCountdownPreferencesSnapshot?, EndgameCountdownPreferencesError>
    func save(_ snapshot: EndgameCountdownPreferencesSnapshot) -> Result<Void, EndgameCountdownPreferencesError>
    func clear() -> Result<Void, EndgameCountdownPreferencesError>
}

public final class InMemoryEndgameCountdownPreferencesStore: EndgameCountdownPreferencesStore {
    public private(set) var stored: EndgameCountdownPreferencesSnapshot?
    public private(set) var saveCallCount: Int = 0
    public private(set) var clearCallCount: Int = 0
    public var nextLoadError: EndgameCountdownPreferencesError?
    public var nextSaveError: EndgameCountdownPreferencesError?
    public var nextClearError: EndgameCountdownPreferencesError?

    public init(initial: EndgameCountdownPreferencesSnapshot? = nil) {
        self.stored = initial
    }

    public func load() -> Result<EndgameCountdownPreferencesSnapshot?, EndgameCountdownPreferencesError> {
        if let error = nextLoadError {
            nextLoadError = nil
            return .failure(error)
        }
        return .success(stored?.validated())
    }

    public func save(_ snapshot: EndgameCountdownPreferencesSnapshot) -> Result<Void, EndgameCountdownPreferencesError> {
        saveCallCount += 1
        if let error = nextSaveError {
            nextSaveError = nil
            return .failure(error)
        }
        stored = snapshot.validated()
        return .success(())
    }

    public func clear() -> Result<Void, EndgameCountdownPreferencesError> {
        clearCallCount += 1
        if let error = nextClearError {
            nextClearError = nil
            return .failure(error)
        }
        stored = nil
        return .success(())
    }
}

public final class UserDefaultsEndgameCountdownPreferencesStore: EndgameCountdownPreferencesStore {
    public static let defaultStorageKey = "com.puzzlegame.endgameCountdownPreferences.v1"

    private let defaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        defaults: UserDefaults = .standard,
        storageKey: String = UserDefaultsEndgameCountdownPreferencesStore.defaultStorageKey
    ) {
        self.defaults = defaults
        self.storageKey = storageKey
    }

    public func load() -> Result<EndgameCountdownPreferencesSnapshot?, EndgameCountdownPreferencesError> {
        guard let data = defaults.data(forKey: storageKey) else {
            return .success(nil)
        }
        do {
            let decoded = try decoder.decode(EndgameCountdownPreferencesSnapshot.self, from: data)
            return .success(decoded.validated())
        } catch {
            return .failure(.corruptedData)
        }
    }

    public func save(_ snapshot: EndgameCountdownPreferencesSnapshot) -> Result<Void, EndgameCountdownPreferencesError> {
        do {
            let data = try encoder.encode(snapshot.validated())
            defaults.set(data, forKey: storageKey)
            return .success(())
        } catch {
            return .failure(.saveFailed(error.localizedDescription))
        }
    }

    public func clear() -> Result<Void, EndgameCountdownPreferencesError> {
        defaults.removeObject(forKey: storageKey)
        return .success(())
    }
}

@MainActor
public final class EndgameCountdownPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: EndgameCountdownPreferencesSnapshot
    @Published public private(set) var error: EndgameCountdownPreferencesError?

    private let store: EndgameCountdownPreferencesStore

    public init(store: EndgameCountdownPreferencesStore = InMemoryEndgameCountdownPreferencesStore()) {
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
    public func setStyle(_ style: EndgameCountdownStyle) -> Bool {
        apply(
            EndgameCountdownPreferencesSnapshot(
                style: style,
                triggerEmptyCells: snapshot.triggerEmptyCells,
                pulseIntervalMs: snapshot.pulseIntervalMs,
                dimSurroundingTiles: snapshot.dimSurroundingTiles,
                playTensionHaptic: snapshot.playTensionHaptic
            )
        )
    }

    @discardableResult
    public func setTriggerEmptyCells(_ count: Int) -> Bool {
        apply(
            EndgameCountdownPreferencesSnapshot(
                style: snapshot.style,
                triggerEmptyCells: count,
                pulseIntervalMs: snapshot.pulseIntervalMs,
                dimSurroundingTiles: snapshot.dimSurroundingTiles,
                playTensionHaptic: snapshot.playTensionHaptic
            )
        )
    }

    @discardableResult
    public func setPulseIntervalMs(_ ms: Int) -> Bool {
        apply(
            EndgameCountdownPreferencesSnapshot(
                style: snapshot.style,
                triggerEmptyCells: snapshot.triggerEmptyCells,
                pulseIntervalMs: ms,
                dimSurroundingTiles: snapshot.dimSurroundingTiles,
                playTensionHaptic: snapshot.playTensionHaptic
            )
        )
    }

    @discardableResult
    public func setDimSurroundingTiles(_ enabled: Bool) -> Bool {
        apply(
            EndgameCountdownPreferencesSnapshot(
                style: snapshot.style,
                triggerEmptyCells: snapshot.triggerEmptyCells,
                pulseIntervalMs: snapshot.pulseIntervalMs,
                dimSurroundingTiles: enabled,
                playTensionHaptic: snapshot.playTensionHaptic
            )
        )
    }

    @discardableResult
    public func setPlayTensionHaptic(_ enabled: Bool) -> Bool {
        apply(
            EndgameCountdownPreferencesSnapshot(
                style: snapshot.style,
                triggerEmptyCells: snapshot.triggerEmptyCells,
                pulseIntervalMs: snapshot.pulseIntervalMs,
                dimSurroundingTiles: snapshot.dimSurroundingTiles,
                playTensionHaptic: enabled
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

    private func apply(_ candidate: EndgameCountdownPreferencesSnapshot) -> Bool {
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

public struct EndgameCountdownPreferencesErrorBannerView: View {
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

public struct EndgameCountdownPreferencesCardView: View {
    @ObservedObject public var controller: EndgameCountdownPreferencesController

    public init(controller: EndgameCountdownPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let error = controller.error {
                EndgameCountdownPreferencesErrorBannerView(
                    message: error.userMessage,
                    onDismiss: { controller.dismissError() }
                )
            }
            Picker(
                "Countdown Style",
                selection: Binding(
                    get: { controller.snapshot.style },
                    set: { _ = controller.setStyle($0) }
                )
            ) {
                ForEach(EndgameCountdownStyle.allCases) { option in
                    Text(option.displayName).tag(option)
                }
            }
            Stepper(
                "Trigger Empty Cells: \(controller.snapshot.triggerEmptyCells)",
                value: Binding(
                    get: { controller.snapshot.triggerEmptyCells },
                    set: { _ = controller.setTriggerEmptyCells($0) }
                ),
                in: EndgameCountdownBounds.minTriggerEmptyCells...EndgameCountdownBounds.maxTriggerEmptyCells
            )
            .disabled(controller.snapshot.style == .off)
            Stepper(
                "Pulse Interval: \(controller.snapshot.pulseIntervalMs)ms",
                value: Binding(
                    get: { controller.snapshot.pulseIntervalMs },
                    set: { _ = controller.setPulseIntervalMs($0) }
                ),
                in: EndgameCountdownBounds.minPulseIntervalMs...EndgameCountdownBounds.maxPulseIntervalMs,
                step: 50
            )
            .disabled(controller.snapshot.style == .off)
            Toggle(
                "Dim Surrounding Tiles",
                isOn: Binding(
                    get: { controller.snapshot.dimSurroundingTiles },
                    set: { _ = controller.setDimSurroundingTiles($0) }
                )
            )
            .disabled(controller.snapshot.style == .off)
            Toggle(
                "Play Tension Haptic",
                isOn: Binding(
                    get: { controller.snapshot.playTensionHaptic },
                    set: { _ = controller.setPlayTensionHaptic($0) }
                )
            )
            .disabled(controller.snapshot.style == .off)
        }
    }
}
#endif
