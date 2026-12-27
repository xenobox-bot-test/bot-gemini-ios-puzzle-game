import Foundation

public enum KintsugiRepairBounds {
    public static let minSeamWidthPoints: Int = 1
    public static let maxSeamWidthPoints: Int = 6
    public static let defaultSeamWidthPoints: Int = 2

    public static let minFadeDurationMs: Int = 300
    public static let maxFadeDurationMs: Int = 2400
    public static let defaultFadeDurationMs: Int = 900

    public static func isValidSeamWidthPoints(_ value: Int) -> Bool {
        value >= minSeamWidthPoints && value <= maxSeamWidthPoints
    }

    public static func clampSeamWidthPoints(_ value: Int) -> Int {
        Swift.min(maxSeamWidthPoints, Swift.max(minSeamWidthPoints, value))
    }

    public static func isValidFadeDurationMs(_ value: Int) -> Bool {
        value >= minFadeDurationMs && value <= maxFadeDurationMs
    }

    public static func clampFadeDurationMs(_ value: Int) -> Int {
        Swift.min(maxFadeDurationMs, Swift.max(minFadeDurationMs, value))
    }
}

public enum KintsugiSeamMetal: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case gold
    case silver
    case platinum

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .gold:
            return "Gold Lacquer"
        case .silver:
            return "Silver Lacquer"
        case .platinum:
            return "Platinum Lacquer"
        }
    }

    public var baseSheen: Double {
        switch self {
        case .gold:
            return 0.90
        case .silver:
            return 0.80
        case .platinum:
            return 0.95
        }
    }
}

public struct KintsugiRepairPreferencesSnapshot: Codable, Equatable, Sendable {
    public let isEnabled: Bool
    public let metal: KintsugiSeamMetal
    public let seamWidthPoints: Int
    public let fadeDurationMs: Int
    public let persistUntilNextMerge: Bool

    public init(
        isEnabled: Bool = true,
        metal: KintsugiSeamMetal = .gold,
        seamWidthPoints: Int = KintsugiRepairBounds.defaultSeamWidthPoints,
        fadeDurationMs: Int = KintsugiRepairBounds.defaultFadeDurationMs,
        persistUntilNextMerge: Bool = false
    ) {
        self.isEnabled = isEnabled
        self.metal = metal
        self.seamWidthPoints = KintsugiRepairBounds.clampSeamWidthPoints(seamWidthPoints)
        self.fadeDurationMs = KintsugiRepairBounds.clampFadeDurationMs(fadeDurationMs)
        self.persistUntilNextMerge = persistUntilNextMerge
    }

    public static let `default` = KintsugiRepairPreferencesSnapshot()

    public func seamOpacity(elapsedMs: Double, hasMergedSinceUndo: Bool) -> Double {
        guard isEnabled else {
            return 0
        }
        if persistUntilNextMerge {
            return hasMergedSinceUndo ? 0 : metal.baseSheen
        }
        guard elapsedMs.isFinite, elapsedMs >= 0 else {
            return 0
        }
        let duration = Double(fadeDurationMs)
        guard duration.isFinite, duration > 0, elapsedMs <= duration else {
            return 0
        }
        let remaining = 1.0 - (elapsedMs / duration)
        let opacity = remaining * metal.baseSheen
        guard opacity.isFinite else {
            return 0
        }
        return abs(opacity) < 1e-12 ? 0 : Swift.min(metal.baseSheen, Swift.max(0, opacity))
    }

    public func validated() -> KintsugiRepairPreferencesSnapshot {
        KintsugiRepairPreferencesSnapshot(
            isEnabled: isEnabled,
            metal: metal,
            seamWidthPoints: seamWidthPoints,
            fadeDurationMs: fadeDurationMs,
            persistUntilNextMerge: persistUntilNextMerge
        )
    }

    private enum CodingKeys: String, CodingKey {
        case isEnabled
        case metal
        case seamWidthPoints
        case fadeDurationMs
        case persistUntilNextMerge
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let isEnabled = try container.decode(Bool.self, forKey: .isEnabled)
        let metal = try container.decode(KintsugiSeamMetal.self, forKey: .metal)
        let seamWidthPoints = try container.decode(Int.self, forKey: .seamWidthPoints)
        let fadeDurationMs = try container.decode(Int.self, forKey: .fadeDurationMs)
        let persistUntilNextMerge = try container.decode(Bool.self, forKey: .persistUntilNextMerge)

        guard KintsugiRepairBounds.isValidSeamWidthPoints(seamWidthPoints) else {
            throw DecodingError.dataCorruptedError(forKey: .seamWidthPoints, in: container, debugDescription: "seamWidthPoints out of range")
        }
        guard KintsugiRepairBounds.isValidFadeDurationMs(fadeDurationMs) else {
            throw DecodingError.dataCorruptedError(forKey: .fadeDurationMs, in: container, debugDescription: "fadeDurationMs out of range")
        }

        self.isEnabled = isEnabled
        self.metal = metal
        self.seamWidthPoints = seamWidthPoints
        self.fadeDurationMs = fadeDurationMs
        self.persistUntilNextMerge = persistUntilNextMerge
    }
}

public enum KintsugiRepairPreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed(String)

    public var displayMessage: String {
        switch self {
        case .corruptedData:
            return "Saved kintsugi repair preferences are corrupted. Defaults were restored."
        case .saveFailed(let reason):
            return "Could not save kintsugi repair preferences: \(reason)"
        }
    }
}

public protocol KintsugiRepairPreferencesStore: AnyObject {
    func load() -> Result<KintsugiRepairPreferencesSnapshot?, KintsugiRepairPreferencesError>
    func save(_ snapshot: KintsugiRepairPreferencesSnapshot) -> Result<Void, KintsugiRepairPreferencesError>
    func clear() -> Result<Void, KintsugiRepairPreferencesError>
}

public final class InMemoryKintsugiRepairPreferencesStore: KintsugiRepairPreferencesStore {
    private var stored: KintsugiRepairPreferencesSnapshot?
    public var nextLoadError: KintsugiRepairPreferencesError?
    public var nextSaveError: KintsugiRepairPreferencesError?
    public var nextClearError: KintsugiRepairPreferencesError?
    public private(set) var saveCount: Int = 0
    public private(set) var clearCount: Int = 0

    public init(initial: KintsugiRepairPreferencesSnapshot? = nil) {
        self.stored = initial
    }

    public func load() -> Result<KintsugiRepairPreferencesSnapshot?, KintsugiRepairPreferencesError> {
        if let error = nextLoadError {
            nextLoadError = nil
            return .failure(error)
        }
        return .success(stored)
    }

    public func save(_ snapshot: KintsugiRepairPreferencesSnapshot) -> Result<Void, KintsugiRepairPreferencesError> {
        if let error = nextSaveError {
            nextSaveError = nil
            return .failure(error)
        }
        stored = snapshot.validated()
        saveCount += 1
        return .success(())
    }

    public func clear() -> Result<Void, KintsugiRepairPreferencesError> {
        if let error = nextClearError {
            nextClearError = nil
            return .failure(error)
        }
        stored = nil
        clearCount += 1
        return .success(())
    }
}

public final class UserDefaultsKintsugiRepairPreferencesStore: KintsugiRepairPreferencesStore {
    public static let defaultStorageKey = "com.puzzlegame.kintsugiRepairPreferences.v1"

    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = UserDefaultsKintsugiRepairPreferencesStore.defaultStorageKey
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() -> Result<KintsugiRepairPreferencesSnapshot?, KintsugiRepairPreferencesError> {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return .success(nil)
        }
        do {
            let decoded = try decoder.decode(KintsugiRepairPreferencesSnapshot.self, from: data)
            return .success(decoded)
        } catch {
            return .failure(.corruptedData)
        }
    }

    public func save(_ snapshot: KintsugiRepairPreferencesSnapshot) -> Result<Void, KintsugiRepairPreferencesError> {
        do {
            let data = try encoder.encode(snapshot.validated())
            userDefaults.set(data, forKey: storageKey)
            return .success(())
        } catch {
            return .failure(.saveFailed(error.localizedDescription))
        }
    }

    public func clear() -> Result<Void, KintsugiRepairPreferencesError> {
        userDefaults.removeObject(forKey: storageKey)
        return .success(())
    }
}

@MainActor
public final class KintsugiRepairPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: KintsugiRepairPreferencesSnapshot
    @Published public private(set) var error: KintsugiRepairPreferencesError?

    private let store: KintsugiRepairPreferencesStore

    public init(store: KintsugiRepairPreferencesStore = UserDefaultsKintsugiRepairPreferencesStore()) {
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
        apply(KintsugiRepairPreferencesSnapshot(
            isEnabled: value,
            metal: snapshot.metal,
            seamWidthPoints: snapshot.seamWidthPoints,
            fadeDurationMs: snapshot.fadeDurationMs,
            persistUntilNextMerge: snapshot.persistUntilNextMerge
        ))
    }

    @discardableResult
    public func setMetal(_ value: KintsugiSeamMetal) -> Bool {
        apply(KintsugiRepairPreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            metal: value,
            seamWidthPoints: snapshot.seamWidthPoints,
            fadeDurationMs: snapshot.fadeDurationMs,
            persistUntilNextMerge: snapshot.persistUntilNextMerge
        ))
    }

    @discardableResult
    public func setSeamWidthPoints(_ value: Int) -> Bool {
        apply(KintsugiRepairPreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            metal: snapshot.metal,
            seamWidthPoints: value,
            fadeDurationMs: snapshot.fadeDurationMs,
            persistUntilNextMerge: snapshot.persistUntilNextMerge
        ))
    }

    @discardableResult
    public func setFadeDurationMs(_ value: Int) -> Bool {
        apply(KintsugiRepairPreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            metal: snapshot.metal,
            seamWidthPoints: snapshot.seamWidthPoints,
            fadeDurationMs: value,
            persistUntilNextMerge: snapshot.persistUntilNextMerge
        ))
    }

    @discardableResult
    public func setPersistUntilNextMerge(_ value: Bool) -> Bool {
        apply(KintsugiRepairPreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            metal: snapshot.metal,
            seamWidthPoints: snapshot.seamWidthPoints,
            fadeDurationMs: snapshot.fadeDurationMs,
            persistUntilNextMerge: value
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

    private func apply(_ candidate: KintsugiRepairPreferencesSnapshot) -> Bool {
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

public struct KintsugiRepairPreferencesErrorBannerView: View {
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

public struct KintsugiRepairPreferencesCardView: View {
    @ObservedObject private var controller: KintsugiRepairPreferencesController

    public init(controller: KintsugiRepairPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Kintsugi Undo Repair")
                .font(.headline)

            if let error = controller.error {
                KintsugiRepairPreferencesErrorBannerView(
                    message: error.displayMessage,
                    onDismiss: { controller.dismissError() }
                )
            }

            Toggle(
                "Show Repair Seams",
                isOn: Binding(
                    get: { controller.snapshot.isEnabled },
                    set: { controller.setEnabled($0) }
                )
            )

            Picker(
                "Seam Metal",
                selection: Binding(
                    get: { controller.snapshot.metal },
                    set: { controller.setMetal($0) }
                )
            ) {
                ForEach(KintsugiSeamMetal.allCases) { metal in
                    Text(metal.displayName).tag(metal)
                }
            }
            .disabled(!controller.snapshot.isEnabled)

            Stepper(
                value: Binding(
                    get: { controller.snapshot.seamWidthPoints },
                    set: { controller.setSeamWidthPoints($0) }
                ),
                in: KintsugiRepairBounds.minSeamWidthPoints...KintsugiRepairBounds.maxSeamWidthPoints
            ) {
                Text("Seam Width: \(controller.snapshot.seamWidthPoints) pt")
            }
            .disabled(!controller.snapshot.isEnabled)

            Stepper(
                value: Binding(
                    get: { controller.snapshot.fadeDurationMs },
                    set: { controller.setFadeDurationMs($0) }
                ),
                in: KintsugiRepairBounds.minFadeDurationMs...KintsugiRepairBounds.maxFadeDurationMs,
                step: 100
            ) {
                Text("Fade Duration: \(controller.snapshot.fadeDurationMs) ms")
            }
            .disabled(!controller.snapshot.isEnabled || controller.snapshot.persistUntilNextMerge)

            Toggle(
                "Persist Until Next Merge",
                isOn: Binding(
                    get: { controller.snapshot.persistUntilNextMerge },
                    set: { controller.setPersistUntilNextMerge($0) }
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
