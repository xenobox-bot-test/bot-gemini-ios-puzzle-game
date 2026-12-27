import Foundation

public enum HintArrowStyleBounds {
    public static let minStrokePoints: Int = 2
    public static let maxStrokePoints: Int = 10
    public static let defaultStrokePoints: Int = 4

    public static let minBounceCycleMs: Int = 400
    public static let maxBounceCycleMs: Int = 2000
    public static let defaultBounceCycleMs: Int = 900

    public static func isValidStrokePoints(_ value: Int) -> Bool {
        value >= minStrokePoints && value <= maxStrokePoints
    }

    public static func clampStrokePoints(_ value: Int) -> Int {
        Swift.min(maxStrokePoints, Swift.max(minStrokePoints, value))
    }

    public static func isValidBounceCycleMs(_ value: Int) -> Bool {
        value >= minBounceCycleMs && value <= maxBounceCycleMs
    }

    public static func clampBounceCycleMs(_ value: Int) -> Int {
        Swift.min(maxBounceCycleMs, Swift.max(minBounceCycleMs, value))
    }
}

public enum HintArrowShape: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case chevron
    case solid
    case dashed

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .chevron:
            return "Chevron"
        case .solid:
            return "Solid Arrow"
        case .dashed:
            return "Dashed Path"
        }
    }
}

public struct HintArrowStylePreferencesSnapshot: Codable, Equatable, Sendable {
    public let isEnabled: Bool
    public let shape: HintArrowShape
    public let strokePoints: Int
    public let bounceCycleMs: Int
    public let autoHideAfterMove: Bool

    public init(
        isEnabled: Bool = true,
        shape: HintArrowShape = .chevron,
        strokePoints: Int = HintArrowStyleBounds.defaultStrokePoints,
        bounceCycleMs: Int = HintArrowStyleBounds.defaultBounceCycleMs,
        autoHideAfterMove: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.shape = shape
        self.strokePoints = HintArrowStyleBounds.clampStrokePoints(strokePoints)
        self.bounceCycleMs = HintArrowStyleBounds.clampBounceCycleMs(bounceCycleMs)
        self.autoHideAfterMove = autoHideAfterMove
    }

    public static let `default` = HintArrowStylePreferencesSnapshot()

    public func effectiveAmplitudePoints() -> Double {
        guard isEnabled else {
            return 0
        }
        return Double(Swift.min(6, Swift.max(3, strokePoints)))
    }

    public func pulseOffset(elapsedMs: Double) -> Double {
        guard isEnabled, elapsedMs.isFinite, elapsedMs >= 0 else {
            return 0
        }
        let cycle = Double(bounceCycleMs)
        guard cycle.isFinite, cycle > 0 else {
            return 0
        }
        let phase = (elapsedMs.truncatingRemainder(dividingBy: cycle)) / cycle
        guard phase.isFinite else {
            return 0
        }
        let value = sin(phase * 2.0 * .pi) * effectiveAmplitudePoints()
        guard value.isFinite else {
            return 0
        }
        return abs(value) < 1e-12 ? 0 : value
    }

    public func validated() -> HintArrowStylePreferencesSnapshot {
        HintArrowStylePreferencesSnapshot(
            isEnabled: isEnabled,
            shape: shape,
            strokePoints: strokePoints,
            bounceCycleMs: bounceCycleMs,
            autoHideAfterMove: autoHideAfterMove
        )
    }

    private enum CodingKeys: String, CodingKey {
        case isEnabled
        case shape
        case strokePoints
        case bounceCycleMs
        case autoHideAfterMove
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let isEnabled = try container.decode(Bool.self, forKey: .isEnabled)
        let shape = try container.decode(HintArrowShape.self, forKey: .shape)
        let strokePoints = try container.decode(Int.self, forKey: .strokePoints)
        let bounceCycleMs = try container.decode(Int.self, forKey: .bounceCycleMs)
        let autoHideAfterMove = try container.decode(Bool.self, forKey: .autoHideAfterMove)

        guard HintArrowStyleBounds.isValidStrokePoints(strokePoints) else {
            throw DecodingError.dataCorruptedError(
                forKey: .strokePoints,
                in: container,
                debugDescription: "strokePoints out of range"
            )
        }
        guard HintArrowStyleBounds.isValidBounceCycleMs(bounceCycleMs) else {
            throw DecodingError.dataCorruptedError(
                forKey: .bounceCycleMs,
                in: container,
                debugDescription: "bounceCycleMs out of range"
            )
        }

        self.isEnabled = isEnabled
        self.shape = shape
        self.strokePoints = strokePoints
        self.bounceCycleMs = bounceCycleMs
        self.autoHideAfterMove = autoHideAfterMove
    }
}

public enum HintArrowStylePreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed(String)

    public var displayMessage: String {
        switch self {
        case .corruptedData:
            return "Saved hint arrow style preferences are corrupted. Defaults were restored."
        case .saveFailed(let reason):
            return "Could not save hint arrow style preferences: \(reason)"
        }
    }
}

public protocol HintArrowStylePreferencesStore: AnyObject {
    func load() -> Result<HintArrowStylePreferencesSnapshot?, HintArrowStylePreferencesError>
    func save(_ snapshot: HintArrowStylePreferencesSnapshot) -> Result<Void, HintArrowStylePreferencesError>
    func clear() -> Result<Void, HintArrowStylePreferencesError>
}

public final class InMemoryHintArrowStylePreferencesStore: HintArrowStylePreferencesStore {
    private var stored: HintArrowStylePreferencesSnapshot?
    public var nextLoadError: HintArrowStylePreferencesError?
    public var nextSaveError: HintArrowStylePreferencesError?
    public var nextClearError: HintArrowStylePreferencesError?
    public private(set) var saveCount: Int = 0
    public private(set) var clearCount: Int = 0

    public init(initial: HintArrowStylePreferencesSnapshot? = nil) {
        self.stored = initial
    }

    public func load() -> Result<HintArrowStylePreferencesSnapshot?, HintArrowStylePreferencesError> {
        if let error = nextLoadError {
            nextLoadError = nil
            return .failure(error)
        }
        return .success(stored)
    }

    public func save(_ snapshot: HintArrowStylePreferencesSnapshot) -> Result<Void, HintArrowStylePreferencesError> {
        if let error = nextSaveError {
            nextSaveError = nil
            return .failure(error)
        }
        stored = snapshot.validated()
        saveCount += 1
        return .success(())
    }

    public func clear() -> Result<Void, HintArrowStylePreferencesError> {
        if let error = nextClearError {
            nextClearError = nil
            return .failure(error)
        }
        stored = nil
        clearCount += 1
        return .success(())
    }
}

public final class UserDefaultsHintArrowStylePreferencesStore: HintArrowStylePreferencesStore {
    public static let defaultStorageKey = "com.puzzlegame.hintArrowStylePreferences.v1"

    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = UserDefaultsHintArrowStylePreferencesStore.defaultStorageKey
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() -> Result<HintArrowStylePreferencesSnapshot?, HintArrowStylePreferencesError> {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return .success(nil)
        }
        do {
            let decoded = try decoder.decode(HintArrowStylePreferencesSnapshot.self, from: data)
            return .success(decoded)
        } catch {
            return .failure(.corruptedData)
        }
    }

    public func save(_ snapshot: HintArrowStylePreferencesSnapshot) -> Result<Void, HintArrowStylePreferencesError> {
        do {
            let data = try encoder.encode(snapshot.validated())
            userDefaults.set(data, forKey: storageKey)
            return .success(())
        } catch {
            return .failure(.saveFailed(error.localizedDescription))
        }
    }

    public func clear() -> Result<Void, HintArrowStylePreferencesError> {
        userDefaults.removeObject(forKey: storageKey)
        return .success(())
    }
}

@MainActor
public final class HintArrowStylePreferencesController: ObservableObject {
    @Published public private(set) var snapshot: HintArrowStylePreferencesSnapshot
    @Published public private(set) var error: HintArrowStylePreferencesError?

    private let store: HintArrowStylePreferencesStore

    public init(store: HintArrowStylePreferencesStore = UserDefaultsHintArrowStylePreferencesStore()) {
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
        apply(HintArrowStylePreferencesSnapshot(
            isEnabled: value,
            shape: snapshot.shape,
            strokePoints: snapshot.strokePoints,
            bounceCycleMs: snapshot.bounceCycleMs,
            autoHideAfterMove: snapshot.autoHideAfterMove
        ))
    }

    @discardableResult
    public func setShape(_ value: HintArrowShape) -> Bool {
        apply(HintArrowStylePreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            shape: value,
            strokePoints: snapshot.strokePoints,
            bounceCycleMs: snapshot.bounceCycleMs,
            autoHideAfterMove: snapshot.autoHideAfterMove
        ))
    }

    @discardableResult
    public func setStrokePoints(_ value: Int) -> Bool {
        apply(HintArrowStylePreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            shape: snapshot.shape,
            strokePoints: value,
            bounceCycleMs: snapshot.bounceCycleMs,
            autoHideAfterMove: snapshot.autoHideAfterMove
        ))
    }

    @discardableResult
    public func setBounceCycleMs(_ value: Int) -> Bool {
        apply(HintArrowStylePreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            shape: snapshot.shape,
            strokePoints: snapshot.strokePoints,
            bounceCycleMs: value,
            autoHideAfterMove: snapshot.autoHideAfterMove
        ))
    }

    @discardableResult
    public func setAutoHideAfterMove(_ value: Bool) -> Bool {
        apply(HintArrowStylePreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            shape: snapshot.shape,
            strokePoints: snapshot.strokePoints,
            bounceCycleMs: snapshot.bounceCycleMs,
            autoHideAfterMove: value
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

    private func apply(_ candidate: HintArrowStylePreferencesSnapshot) -> Bool {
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

public struct HintArrowStylePreferencesErrorBannerView: View {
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

public struct HintArrowStylePreferencesCardView: View {
    @ObservedObject private var controller: HintArrowStylePreferencesController

    public init(controller: HintArrowStylePreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Hint Arrow Style")
                .font(.headline)

            if let error = controller.error {
                HintArrowStylePreferencesErrorBannerView(
                    message: error.displayMessage,
                    onDismiss: { controller.dismissError() }
                )
            }

            Toggle(
                "Show Hint Arrow",
                isOn: Binding(
                    get: { controller.snapshot.isEnabled },
                    set: { controller.setEnabled($0) }
                )
            )

            Picker(
                "Arrow Shape",
                selection: Binding(
                    get: { controller.snapshot.shape },
                    set: { controller.setShape($0) }
                )
            ) {
                ForEach(HintArrowShape.allCases) { shape in
                    Text(shape.displayName).tag(shape)
                }
            }
            .disabled(!controller.snapshot.isEnabled)

            Stepper(
                value: Binding(
                    get: { controller.snapshot.strokePoints },
                    set: { controller.setStrokePoints($0) }
                ),
                in: HintArrowStyleBounds.minStrokePoints...HintArrowStyleBounds.maxStrokePoints
            ) {
                Text("Stroke Width: \(controller.snapshot.strokePoints) pt")
            }
            .disabled(!controller.snapshot.isEnabled)

            Stepper(
                value: Binding(
                    get: { controller.snapshot.bounceCycleMs },
                    set: { controller.setBounceCycleMs($0) }
                ),
                in: HintArrowStyleBounds.minBounceCycleMs...HintArrowStyleBounds.maxBounceCycleMs,
                step: 100
            ) {
                Text("Bounce Cycle: \(controller.snapshot.bounceCycleMs) ms")
            }
            .disabled(!controller.snapshot.isEnabled)

            Toggle(
                "Auto-Hide After Move",
                isOn: Binding(
                    get: { controller.snapshot.autoHideAfterMove },
                    set: { controller.setAutoHideAfterMove($0) }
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
