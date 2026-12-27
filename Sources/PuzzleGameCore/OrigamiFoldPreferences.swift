import Foundation

public enum OrigamiFoldBounds {
    public static let minCreaseAngleDegrees: Int = 15
    public static let maxCreaseAngleDegrees: Int = 90
    public static let defaultCreaseAngleDegrees: Int = 45

    public static let minFoldDurationMs: Int = 120
    public static let maxFoldDurationMs: Int = 600
    public static let defaultFoldDurationMs: Int = 260

    public static func isValidCreaseAngleDegrees(_ value: Int) -> Bool {
        value >= minCreaseAngleDegrees && value <= maxCreaseAngleDegrees
    }

    public static func clampCreaseAngleDegrees(_ value: Int) -> Int {
        Swift.min(maxCreaseAngleDegrees, Swift.max(minCreaseAngleDegrees, value))
    }

    public static func isValidFoldDurationMs(_ value: Int) -> Bool {
        value >= minFoldDurationMs && value <= maxFoldDurationMs
    }

    public static func clampFoldDurationMs(_ value: Int) -> Int {
        Swift.min(maxFoldDurationMs, Swift.max(minFoldDurationMs, value))
    }
}

public enum OrigamiFoldMaterial: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case paper
    case linen
    case foil

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .paper:
            return "Matte Paper"
        case .linen:
            return "Textured Linen"
        case .foil:
            return "Metallic Foil"
        }
    }

    public var shadowOpacity: Double {
        switch self {
        case .paper:
            return 0.18
        case .linen:
            return 0.24
        case .foil:
            return 0.32
        }
    }
}

public struct OrigamiFoldPreferencesSnapshot: Codable, Equatable, Sendable {
    public let isEnabled: Bool
    public let material: OrigamiFoldMaterial
    public let creaseAngleDegrees: Int
    public let foldDurationMs: Int
    public let respectReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        material: OrigamiFoldMaterial = .paper,
        creaseAngleDegrees: Int = OrigamiFoldBounds.defaultCreaseAngleDegrees,
        foldDurationMs: Int = OrigamiFoldBounds.defaultFoldDurationMs,
        respectReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.material = material
        self.creaseAngleDegrees = OrigamiFoldBounds.clampCreaseAngleDegrees(creaseAngleDegrees)
        self.foldDurationMs = OrigamiFoldBounds.clampFoldDurationMs(foldDurationMs)
        self.respectReduceMotion = respectReduceMotion
    }

    public static let `default` = OrigamiFoldPreferencesSnapshot()

    public func foldProgress(elapsedMs: Double, reduceMotionEnabled: Bool) -> Double {
        guard isEnabled, !(respectReduceMotion && reduceMotionEnabled) else {
            return 1.0
        }
        guard elapsedMs.isFinite, elapsedMs >= 0 else {
            return 1.0
        }
        let duration = Double(foldDurationMs)
        guard duration.isFinite, duration > 0 else {
            return 1.0
        }
        if elapsedMs >= duration {
            return 1.0
        }
        let ratio = elapsedMs / duration
        guard ratio.isFinite else {
            return 1.0
        }
        return abs(ratio) < 1e-12 ? 0 : Swift.min(1.0, Swift.max(0.0, ratio))
    }

    public func currentCreaseAngle(elapsedMs: Double, reduceMotionEnabled: Bool) -> Double {
        let progress = foldProgress(elapsedMs: elapsedMs, reduceMotionEnabled: reduceMotionEnabled)
        let angle = (1.0 - progress) * Double(creaseAngleDegrees)
        guard angle.isFinite else {
            return 0
        }
        return abs(angle) < 1e-12 ? 0 : angle
    }

    public func validated() -> OrigamiFoldPreferencesSnapshot {
        OrigamiFoldPreferencesSnapshot(
            isEnabled: isEnabled,
            material: material,
            creaseAngleDegrees: creaseAngleDegrees,
            foldDurationMs: foldDurationMs,
            respectReduceMotion: respectReduceMotion
        )
    }

    private enum CodingKeys: String, CodingKey {
        case isEnabled
        case material
        case creaseAngleDegrees
        case foldDurationMs
        case respectReduceMotion
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let isEnabled = try container.decode(Bool.self, forKey: .isEnabled)
        let material = try container.decode(OrigamiFoldMaterial.self, forKey: .material)
        let creaseAngleDegrees = try container.decode(Int.self, forKey: .creaseAngleDegrees)
        let foldDurationMs = try container.decode(Int.self, forKey: .foldDurationMs)
        let respectReduceMotion = try container.decode(Bool.self, forKey: .respectReduceMotion)

        guard OrigamiFoldBounds.isValidCreaseAngleDegrees(creaseAngleDegrees) else {
            throw DecodingError.dataCorruptedError(forKey: .creaseAngleDegrees, in: container, debugDescription: "creaseAngleDegrees out of range")
        }
        guard OrigamiFoldBounds.isValidFoldDurationMs(foldDurationMs) else {
            throw DecodingError.dataCorruptedError(forKey: .foldDurationMs, in: container, debugDescription: "foldDurationMs out of range")
        }

        self.isEnabled = isEnabled
        self.material = material
        self.creaseAngleDegrees = creaseAngleDegrees
        self.foldDurationMs = foldDurationMs
        self.respectReduceMotion = respectReduceMotion
    }
}

public enum OrigamiFoldPreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed(String)

    public var displayMessage: String {
        switch self {
        case .corruptedData:
            return "Saved origami fold preferences are corrupted. Defaults were restored."
        case .saveFailed(let reason):
            return "Could not save origami fold preferences: \(reason)"
        }
    }
}

public protocol OrigamiFoldPreferencesStore: AnyObject {
    func load() -> Result<OrigamiFoldPreferencesSnapshot?, OrigamiFoldPreferencesError>
    func save(_ snapshot: OrigamiFoldPreferencesSnapshot) -> Result<Void, OrigamiFoldPreferencesError>
    func clear() -> Result<Void, OrigamiFoldPreferencesError>
}

public final class InMemoryOrigamiFoldPreferencesStore: OrigamiFoldPreferencesStore {
    private var stored: OrigamiFoldPreferencesSnapshot?
    public var nextLoadError: OrigamiFoldPreferencesError?
    public var nextSaveError: OrigamiFoldPreferencesError?
    public var nextClearError: OrigamiFoldPreferencesError?
    public private(set) var saveCount: Int = 0
    public private(set) var clearCount: Int = 0

    public init(initial: OrigamiFoldPreferencesSnapshot? = nil) {
        self.stored = initial
    }

    public func load() -> Result<OrigamiFoldPreferencesSnapshot?, OrigamiFoldPreferencesError> {
        if let error = nextLoadError {
            nextLoadError = nil
            return .failure(error)
        }
        return .success(stored)
    }

    public func save(_ snapshot: OrigamiFoldPreferencesSnapshot) -> Result<Void, OrigamiFoldPreferencesError> {
        if let error = nextSaveError {
            nextSaveError = nil
            return .failure(error)
        }
        stored = snapshot.validated()
        saveCount += 1
        return .success(())
    }

    public func clear() -> Result<Void, OrigamiFoldPreferencesError> {
        if let error = nextClearError {
            nextClearError = nil
            return .failure(error)
        }
        stored = nil
        clearCount += 1
        return .success(())
    }
}

public final class UserDefaultsOrigamiFoldPreferencesStore: OrigamiFoldPreferencesStore {
    public static let defaultStorageKey = "com.puzzlegame.origamiFoldPreferences.v1"

    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = UserDefaultsOrigamiFoldPreferencesStore.defaultStorageKey
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() -> Result<OrigamiFoldPreferencesSnapshot?, OrigamiFoldPreferencesError> {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return .success(nil)
        }
        do {
            let decoded = try decoder.decode(OrigamiFoldPreferencesSnapshot.self, from: data)
            return .success(decoded)
        } catch {
            return .failure(.corruptedData)
        }
    }

    public func save(_ snapshot: OrigamiFoldPreferencesSnapshot) -> Result<Void, OrigamiFoldPreferencesError> {
        do {
            let data = try encoder.encode(snapshot.validated())
            userDefaults.set(data, forKey: storageKey)
            return .success(())
        } catch {
            return .failure(.saveFailed(error.localizedDescription))
        }
    }

    public func clear() -> Result<Void, OrigamiFoldPreferencesError> {
        userDefaults.removeObject(forKey: storageKey)
        return .success(())
    }
}

@MainActor
public final class OrigamiFoldPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: OrigamiFoldPreferencesSnapshot
    @Published public private(set) var error: OrigamiFoldPreferencesError?

    private let store: OrigamiFoldPreferencesStore

    public init(store: OrigamiFoldPreferencesStore = UserDefaultsOrigamiFoldPreferencesStore()) {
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
        apply(OrigamiFoldPreferencesSnapshot(
            isEnabled: value,
            material: snapshot.material,
            creaseAngleDegrees: snapshot.creaseAngleDegrees,
            foldDurationMs: snapshot.foldDurationMs,
            respectReduceMotion: snapshot.respectReduceMotion
        ))
    }

    @discardableResult
    public func setMaterial(_ value: OrigamiFoldMaterial) -> Bool {
        apply(OrigamiFoldPreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            material: value,
            creaseAngleDegrees: snapshot.creaseAngleDegrees,
            foldDurationMs: snapshot.foldDurationMs,
            respectReduceMotion: snapshot.respectReduceMotion
        ))
    }

    @discardableResult
    public func setCreaseAngleDegrees(_ value: Int) -> Bool {
        apply(OrigamiFoldPreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            material: snapshot.material,
            creaseAngleDegrees: value,
            foldDurationMs: snapshot.foldDurationMs,
            respectReduceMotion: snapshot.respectReduceMotion
        ))
    }

    @discardableResult
    public func setFoldDurationMs(_ value: Int) -> Bool {
        apply(OrigamiFoldPreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            material: snapshot.material,
            creaseAngleDegrees: snapshot.creaseAngleDegrees,
            foldDurationMs: value,
            respectReduceMotion: snapshot.respectReduceMotion
        ))
    }

    @discardableResult
    public func setRespectReduceMotion(_ value: Bool) -> Bool {
        apply(OrigamiFoldPreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            material: snapshot.material,
            creaseAngleDegrees: snapshot.creaseAngleDegrees,
            foldDurationMs: snapshot.foldDurationMs,
            respectReduceMotion: value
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

    private func apply(_ candidate: OrigamiFoldPreferencesSnapshot) -> Bool {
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

public struct OrigamiFoldPreferencesErrorBannerView: View {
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

public struct OrigamiFoldPreferencesCardView: View {
    @ObservedObject private var controller: OrigamiFoldPreferencesController

    public init(controller: OrigamiFoldPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Origami Fold")
                .font(.headline)

            if let error = controller.error {
                OrigamiFoldPreferencesErrorBannerView(
                    message: error.displayMessage,
                    onDismiss: { controller.dismissError() }
                )
            }

            Toggle(
                "Enable Fold Animation",
                isOn: Binding(
                    get: { controller.snapshot.isEnabled },
                    set: { controller.setEnabled($0) }
                )
            )

            Picker(
                "Material Finish",
                selection: Binding(
                    get: { controller.snapshot.material },
                    set: { controller.setMaterial($0) }
                )
            ) {
                ForEach(OrigamiFoldMaterial.allCases) { material in
                    Text(material.displayName).tag(material)
                }
            }
            .disabled(!controller.snapshot.isEnabled)

            Stepper(
                value: Binding(
                    get: { controller.snapshot.creaseAngleDegrees },
                    set: { controller.setCreaseAngleDegrees($0) }
                ),
                in: OrigamiFoldBounds.minCreaseAngleDegrees...OrigamiFoldBounds.maxCreaseAngleDegrees,
                step: 5
            ) {
                Text("Crease Angle: \(controller.snapshot.creaseAngleDegrees)°")
            }
            .disabled(!controller.snapshot.isEnabled)

            Stepper(
                value: Binding(
                    get: { controller.snapshot.foldDurationMs },
                    set: { controller.setFoldDurationMs($0) }
                ),
                in: OrigamiFoldBounds.minFoldDurationMs...OrigamiFoldBounds.maxFoldDurationMs,
                step: 20
            ) {
                Text("Fold Duration: \(controller.snapshot.foldDurationMs) ms")
            }
            .disabled(!controller.snapshot.isEnabled)

            Toggle(
                "Respect Reduce Motion",
                isOn: Binding(
                    get: { controller.snapshot.respectReduceMotion },
                    set: { controller.setRespectReduceMotion($0) }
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
