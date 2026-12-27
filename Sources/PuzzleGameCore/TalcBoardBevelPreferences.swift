import Foundation

public enum TalcBevelEdge: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case flat
    case mitered
    case pillowed

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .flat:
            return "Flat"
        case .mitered:
            return "Mitered"
        case .pillowed:
            return "Pillowed"
        }
    }

    public var depthFactor: Double {
        switch self {
        case .flat:
            return 0.0
        case .mitered:
            return 0.65
        case .pillowed:
            return 1.0
        }
    }
}

public enum TalcBoardBevelBounds {
    public static let minBevelDepthPoints: Double = 0.0
    public static let maxBevelDepthPoints: Double = 10.0
    public static let defaultBevelDepthPoints: Double = 3.0

    public static let minHighlightOpacity: Double = 0.0
    public static let maxHighlightOpacity: Double = 1.0
    public static let defaultHighlightOpacity: Double = 0.45

    public static let defaultBevelEdge: TalcBevelEdge = .mitered
    public static let defaultSyncWithLightingEnabled: Bool = true

    public static let minLightIntensity: Double = 0.0
    public static let maxLightIntensity: Double = 2.0

    public static func isValidBevelDepthPoints(_ value: Double) -> Bool {
        value.isFinite && value >= minBevelDepthPoints && value <= maxBevelDepthPoints
    }

    public static func clampBevelDepthPoints(_ value: Double) -> Double {
        guard value.isFinite else { return defaultBevelDepthPoints }
        let clamped = min(max(value, minBevelDepthPoints), maxBevelDepthPoints)
        return clamped == 0.0 ? 0.0 : clamped
    }

    public static func isValidHighlightOpacity(_ value: Double) -> Bool {
        value.isFinite && value >= minHighlightOpacity && value <= maxHighlightOpacity
    }

    public static func clampHighlightOpacity(_ value: Double) -> Double {
        guard value.isFinite else { return defaultHighlightOpacity }
        let clamped = min(max(value, minHighlightOpacity), maxHighlightOpacity)
        return clamped == 0.0 ? 0.0 : clamped
    }
}

public struct TalcBoardBevelPreferencesSnapshot: Codable, Equatable, Sendable {
    public var bevelEdge: TalcBevelEdge
    public var bevelDepthPoints: Double
    public var highlightOpacity: Double
    public var syncWithLightingEnabled: Bool

    public static let `default` = TalcBoardBevelPreferencesSnapshot(
        bevelEdge: TalcBoardBevelBounds.defaultBevelEdge,
        bevelDepthPoints: TalcBoardBevelBounds.defaultBevelDepthPoints,
        highlightOpacity: TalcBoardBevelBounds.defaultHighlightOpacity,
        syncWithLightingEnabled: TalcBoardBevelBounds.defaultSyncWithLightingEnabled
    )

    public init(
        bevelEdge: TalcBevelEdge = TalcBoardBevelBounds.defaultBevelEdge,
        bevelDepthPoints: Double = TalcBoardBevelBounds.defaultBevelDepthPoints,
        highlightOpacity: Double = TalcBoardBevelBounds.defaultHighlightOpacity,
        syncWithLightingEnabled: Bool = TalcBoardBevelBounds.defaultSyncWithLightingEnabled
    ) {
        self.bevelEdge = bevelEdge
        self.bevelDepthPoints = TalcBoardBevelBounds.clampBevelDepthPoints(bevelDepthPoints)
        self.highlightOpacity = TalcBoardBevelBounds.clampHighlightOpacity(highlightOpacity)
        self.syncWithLightingEnabled = syncWithLightingEnabled
    }

    private enum CodingKeys: String, CodingKey {
        case bevelEdge
        case bevelDepthPoints
        case highlightOpacity
        case syncWithLightingEnabled
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let decodedEdge = try container.decode(TalcBevelEdge.self, forKey: .bevelEdge)
        let decodedDepth = try container.decode(Double.self, forKey: .bevelDepthPoints)
        let decodedOpacity = try container.decode(Double.self, forKey: .highlightOpacity)
        let decodedSync = try container.decode(Bool.self, forKey: .syncWithLightingEnabled)

        guard TalcBoardBevelBounds.isValidBevelDepthPoints(decodedDepth) else {
            throw DecodingError.dataCorruptedError(
                forKey: .bevelDepthPoints,
                in: container,
                debugDescription: "bevelDepthPoints must be finite and within [0.0, 10.0]."
            )
        }
        guard TalcBoardBevelBounds.isValidHighlightOpacity(decodedOpacity) else {
            throw DecodingError.dataCorruptedError(
                forKey: .highlightOpacity,
                in: container,
                debugDescription: "highlightOpacity must be finite and within [0.0, 1.0]."
            )
        }

        self.bevelEdge = decodedEdge
        self.bevelDepthPoints = decodedDepth == 0.0 ? 0.0 : decodedDepth
        self.highlightOpacity = decodedOpacity == 0.0 ? 0.0 : decodedOpacity
        self.syncWithLightingEnabled = decodedSync
    }

    public func validated() -> TalcBoardBevelPreferencesSnapshot {
        TalcBoardBevelPreferencesSnapshot(
            bevelEdge: bevelEdge,
            bevelDepthPoints: bevelDepthPoints,
            highlightOpacity: highlightOpacity,
            syncWithLightingEnabled: syncWithLightingEnabled
        )
    }

    public func effectiveDepthPoints() -> Double {
        guard bevelDepthPoints.isFinite, bevelDepthPoints > 0.0 else { return 0.0 }
        let raw = bevelDepthPoints * bevelEdge.depthFactor
        guard raw.isFinite, raw > 0.0 else { return 0.0 }
        return raw == 0.0 ? 0.0 : raw
    }

    public func effectiveHighlightOpacity(lightIntensity: Double) -> Double {
        guard highlightOpacity.isFinite, highlightOpacity > 0.0 else { return 0.0 }
        guard syncWithLightingEnabled else {
            return TalcBoardBevelBounds.clampHighlightOpacity(highlightOpacity)
        }
        let safeIntensity: Double
        if lightIntensity == .infinity {
            safeIntensity = TalcBoardBevelBounds.maxLightIntensity
        } else if lightIntensity == -.infinity {
            safeIntensity = TalcBoardBevelBounds.minLightIntensity
        } else if lightIntensity.isFinite {
            safeIntensity = min(max(lightIntensity, TalcBoardBevelBounds.minLightIntensity), TalcBoardBevelBounds.maxLightIntensity)
        } else {
            safeIntensity = 1.0
        }
        let raw = highlightOpacity * safeIntensity
        guard raw.isFinite else { return 0.0 }
        let clamped = min(max(raw, 0.0), 1.0)
        return clamped == 0.0 ? 0.0 : clamped
    }
}

public enum TalcBoardBevelPreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed(String)
}

public protocol TalcBoardBevelPreferencesStore: Sendable {
    func load() -> Result<TalcBoardBevelPreferencesSnapshot, TalcBoardBevelPreferencesError>
    func save(_ snapshot: TalcBoardBevelPreferencesSnapshot) -> Result<Void, TalcBoardBevelPreferencesError>
    func clear() -> Result<Void, TalcBoardBevelPreferencesError>
}

public final class InMemoryTalcBoardBevelPreferencesStore: TalcBoardBevelPreferencesStore, @unchecked Sendable {
    private let lock = NSLock()
    private var stored: TalcBoardBevelPreferencesSnapshot
    private var forcedSaveError: TalcBoardBevelPreferencesError?
    private var forcedLoadError: TalcBoardBevelPreferencesError?

    public init(initial: TalcBoardBevelPreferencesSnapshot = .default) {
        self.stored = initial.validated()
    }

    public func setForcedSaveError(_ error: TalcBoardBevelPreferencesError?) {
        lock.lock()
        defer { lock.unlock() }
        forcedSaveError = error
    }

    public func setForcedLoadError(_ error: TalcBoardBevelPreferencesError?) {
        lock.lock()
        defer { lock.unlock() }
        forcedLoadError = error
    }

    public func load() -> Result<TalcBoardBevelPreferencesSnapshot, TalcBoardBevelPreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        if let forcedLoadError {
            return .failure(forcedLoadError)
        }
        return .success(stored)
    }

    public func save(_ snapshot: TalcBoardBevelPreferencesSnapshot) -> Result<Void, TalcBoardBevelPreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        if let forcedSaveError {
            return .failure(forcedSaveError)
        }
        stored = snapshot.validated()
        return .success(())
    }

    public func clear() -> Result<Void, TalcBoardBevelPreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        stored = .default
        return .success(())
    }
}

public final class UserDefaultsTalcBoardBevelPreferencesStore: TalcBoardBevelPreferencesStore, @unchecked Sendable {
    public static let defaultStorageKey = "com.puzzlegame.talcBoardBevelPreferences.v1"

    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = UserDefaultsTalcBoardBevelPreferencesStore.defaultStorageKey
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() -> Result<TalcBoardBevelPreferencesSnapshot, TalcBoardBevelPreferencesError> {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return .success(.default)
        }
        do {
            let decoded = try decoder.decode(TalcBoardBevelPreferencesSnapshot.self, from: data)
            return .success(decoded.validated())
        } catch {
            return .failure(.corruptedData)
        }
    }

    public func save(_ snapshot: TalcBoardBevelPreferencesSnapshot) -> Result<Void, TalcBoardBevelPreferencesError> {
        do {
            let data = try encoder.encode(snapshot.validated())
            userDefaults.set(data, forKey: storageKey)
            return .success(())
        } catch {
            return .failure(.saveFailed(error.localizedDescription))
        }
    }

    public func clear() -> Result<Void, TalcBoardBevelPreferencesError> {
        userDefaults.removeObject(forKey: storageKey)
        return .success(())
    }
}

@MainActor
public final class TalcBoardBevelPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: TalcBoardBevelPreferencesSnapshot
    @Published public private(set) var error: TalcBoardBevelPreferencesError?

    private let store: any TalcBoardBevelPreferencesStore

    public init(store: any TalcBoardBevelPreferencesStore = UserDefaultsTalcBoardBevelPreferencesStore()) {
        self.store = store
        switch store.load() {
        case .success(let loaded):
            self.snapshot = loaded.validated()
            self.error = nil
        case .failure(let loadError):
            self.snapshot = .default
            self.error = loadError
        }
    }

    public func setBevelEdge(_ edge: TalcBevelEdge) {
        var next = snapshot
        next.bevelEdge = edge
        apply(next)
    }

    public func setBevelDepthPoints(_ depth: Double) {
        var next = snapshot
        next.bevelDepthPoints = TalcBoardBevelBounds.clampBevelDepthPoints(depth)
        apply(next)
    }

    public func setHighlightOpacity(_ opacity: Double) {
        var next = snapshot
        next.highlightOpacity = TalcBoardBevelBounds.clampHighlightOpacity(opacity)
        apply(next)
    }

    public func setSyncWithLightingEnabled(_ enabled: Bool) {
        var next = snapshot
        next.syncWithLightingEnabled = enabled
        apply(next)
    }

    public func reset() {
        switch store.clear() {
        case .success:
            snapshot = .default
            error = nil
        case .failure(let clearError):
            error = clearError
        }
    }

    public func dismissError() {
        error = nil
    }

    private func apply(_ candidate: TalcBoardBevelPreferencesSnapshot) {
        let validated = candidate.validated()
        guard validated != snapshot else {
            return
        }
        switch store.save(validated) {
        case .success:
            snapshot = validated
            error = nil
        case .failure(let saveError):
            error = saveError
        }
    }
}

#if canImport(SwiftUI)
import SwiftUI

public struct TalcBoardBevelErrorBannerView: View {
    public let error: TalcBoardBevelPreferencesError
    public let onDismiss: () -> Void

    public init(error: TalcBoardBevelPreferencesError, onDismiss: @escaping () -> Void) {
        self.error = error
        self.onDismiss = onDismiss
    }

    public var body: some View {
        HStack {
            Text(message)
                .font(.footnote)
                .foregroundStyle(.red)
            Spacer()
            Button("Dismiss", action: onDismiss)
                .font(.footnote.weight(.semibold))
        }
        .padding(10)
        .background(Color.red.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }

    private var message: String {
        switch error {
        case .corruptedData:
            return "Saved talc board bevel settings were corrupted and reset to defaults."
        case .saveFailed(let reason):
            return "Could not save talc board bevel settings: \(reason)"
        }
    }
}

public struct TalcBoardBevelCardView: View {
    @ObservedObject public var controller: TalcBoardBevelPreferencesController

    public init(controller: TalcBoardBevelPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Talc Board Bevel")
                .font(.headline)

            if let error = controller.error {
                TalcBoardBevelErrorBannerView(error: error) {
                    controller.dismissError()
                }
            }

            Picker(
                "Bevel Edge",
                selection: Binding(
                    get: { controller.snapshot.bevelEdge },
                    set: { controller.setBevelEdge($0) }
                )
            ) {
                ForEach(TalcBevelEdge.allCases) { edge in
                    Text(edge.displayName).tag(edge)
                }
            }
            .pickerStyle(.segmented)

            VStack(alignment: .leading, spacing: 4) {
                Text("Bevel Depth: \(String(format: "%.1fpt", controller.snapshot.bevelDepthPoints))")
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.bevelDepthPoints },
                        set: { controller.setBevelDepthPoints($0) }
                    ),
                    in: TalcBoardBevelBounds.minBevelDepthPoints...TalcBoardBevelBounds.maxBevelDepthPoints
                )
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("Highlight Opacity: \(Int((controller.snapshot.highlightOpacity * 100).rounded()))%")
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.highlightOpacity },
                        set: { controller.setHighlightOpacity($0) }
                    ),
                    in: TalcBoardBevelBounds.minHighlightOpacity...TalcBoardBevelBounds.maxHighlightOpacity
                )
            }

            Toggle(
                "Sync With Board Lighting",
                isOn: Binding(
                    get: { controller.snapshot.syncWithLightingEnabled },
                    set: { controller.setSyncWithLightingEnabled($0) }
                )
            )

            Button("Reset Bevel Defaults") {
                controller.reset()
            }
            .buttonStyle(.borderless)
        }
        .padding()
        .background(Color.secondary.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}
#endif
