import Foundation

public enum ChertFlipAxis: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case horizontal
    case vertical
    case diagonal

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .horizontal:
            return "Horizontal"
        case .vertical:
            return "Vertical"
        case .diagonal:
            return "Diagonal"
        }
    }

    public var durationMultiplier: Double {
        switch self {
        case .horizontal:
            return 1.0
        case .vertical:
            return 0.9
        case .diagonal:
            return 1.15
        }
    }
}

public enum ChertTileFlipBounds {
    public static let minDurationSeconds: Double = 0.1
    public static let maxDurationSeconds: Double = 0.8
    public static let defaultDurationSeconds: Double = 0.28
    public static let maxEffectiveDurationSeconds: Double = 1.0

    public static let minPerspectiveDepth: Double = 0.1
    public static let maxPerspectiveDepth: Double = 1.0
    public static let defaultPerspectiveDepth: Double = 0.5

    public static let minBoardScale: Double = 0.5
    public static let maxBoardScale: Double = 2.0

    public static let defaultFlipAxis: ChertFlipAxis = .horizontal
    public static let defaultRespectReduceMotionEnabled: Bool = true

    public static func isValidDurationSeconds(_ value: Double) -> Bool {
        value.isFinite && value >= minDurationSeconds && value <= maxDurationSeconds
    }

    public static func clampDurationSeconds(_ value: Double) -> Double {
        guard value.isFinite else { return defaultDurationSeconds }
        let clamped = min(max(value, minDurationSeconds), maxDurationSeconds)
        return clamped == 0.0 ? 0.0 : clamped
    }

    public static func isValidPerspectiveDepth(_ value: Double) -> Bool {
        value.isFinite && value >= minPerspectiveDepth && value <= maxPerspectiveDepth
    }

    public static func clampPerspectiveDepth(_ value: Double) -> Double {
        guard value.isFinite else { return defaultPerspectiveDepth }
        let clamped = min(max(value, minPerspectiveDepth), maxPerspectiveDepth)
        return clamped == 0.0 ? 0.0 : clamped
    }
}

public struct ChertTileFlipPreferencesSnapshot: Codable, Equatable, Sendable {
    public var flipAxis: ChertFlipAxis
    public var durationSeconds: Double
    public var perspectiveDepth: Double
    public var respectReduceMotionEnabled: Bool

    public static let `default` = ChertTileFlipPreferencesSnapshot(
        flipAxis: ChertTileFlipBounds.defaultFlipAxis,
        durationSeconds: ChertTileFlipBounds.defaultDurationSeconds,
        perspectiveDepth: ChertTileFlipBounds.defaultPerspectiveDepth,
        respectReduceMotionEnabled: ChertTileFlipBounds.defaultRespectReduceMotionEnabled
    )

    public init(
        flipAxis: ChertFlipAxis = ChertTileFlipBounds.defaultFlipAxis,
        durationSeconds: Double = ChertTileFlipBounds.defaultDurationSeconds,
        perspectiveDepth: Double = ChertTileFlipBounds.defaultPerspectiveDepth,
        respectReduceMotionEnabled: Bool = ChertTileFlipBounds.defaultRespectReduceMotionEnabled
    ) {
        self.flipAxis = flipAxis
        self.durationSeconds = ChertTileFlipBounds.clampDurationSeconds(durationSeconds)
        self.perspectiveDepth = ChertTileFlipBounds.clampPerspectiveDepth(perspectiveDepth)
        self.respectReduceMotionEnabled = respectReduceMotionEnabled
    }

    private enum CodingKeys: String, CodingKey {
        case flipAxis
        case durationSeconds
        case perspectiveDepth
        case respectReduceMotionEnabled
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let decodedAxis = try container.decode(ChertFlipAxis.self, forKey: .flipAxis)
        let decodedDuration = try container.decode(Double.self, forKey: .durationSeconds)
        let decodedDepth = try container.decode(Double.self, forKey: .perspectiveDepth)
        let decodedReduceMotion = try container.decode(Bool.self, forKey: .respectReduceMotionEnabled)

        guard ChertTileFlipBounds.isValidDurationSeconds(decodedDuration) else {
            throw DecodingError.dataCorruptedError(
                forKey: .durationSeconds,
                in: container,
                debugDescription: "durationSeconds must be finite and within [0.1, 0.8]."
            )
        }
        guard ChertTileFlipBounds.isValidPerspectiveDepth(decodedDepth) else {
            throw DecodingError.dataCorruptedError(
                forKey: .perspectiveDepth,
                in: container,
                debugDescription: "perspectiveDepth must be finite and within [0.1, 1.0]."
            )
        }

        self.flipAxis = decodedAxis
        self.durationSeconds = decodedDuration == 0.0 ? 0.0 : decodedDuration
        self.perspectiveDepth = decodedDepth == 0.0 ? 0.0 : decodedDepth
        self.respectReduceMotionEnabled = decodedReduceMotion
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(flipAxis, forKey: .flipAxis)
        try container.encode(durationSeconds == 0.0 ? 0.0 : durationSeconds, forKey: .durationSeconds)
        try container.encode(perspectiveDepth == 0.0 ? 0.0 : perspectiveDepth, forKey: .perspectiveDepth)
        try container.encode(respectReduceMotionEnabled, forKey: .respectReduceMotionEnabled)
    }

    public func effectiveDurationSeconds(isReduceMotionActive: Bool) -> Double {
        if respectReduceMotionEnabled && isReduceMotionActive {
            return 0.0
        }
        let safeDuration = ChertTileFlipBounds.clampDurationSeconds(durationSeconds)
        let raw = safeDuration * flipAxis.durationMultiplier
        guard raw.isFinite, raw > 0.0 else { return 0.0 }
        let clamped = min(raw, ChertTileFlipBounds.maxEffectiveDurationSeconds)
        return clamped == 0.0 ? 0.0 : clamped
    }

    public func effectivePerspectiveDepth(boardScale: Double) -> Double {
        let baseDepth = ChertTileFlipBounds.clampPerspectiveDepth(perspectiveDepth)
        let safeScale: Double
        if boardScale == .infinity {
            safeScale = ChertTileFlipBounds.maxBoardScale
        } else if boardScale == -.infinity {
            safeScale = ChertTileFlipBounds.minBoardScale
        } else if boardScale.isFinite {
            safeScale = min(max(boardScale, ChertTileFlipBounds.minBoardScale), ChertTileFlipBounds.maxBoardScale)
        } else {
            safeScale = 1.0
        }
        let raw = baseDepth * (0.6 + safeScale * 0.4)
        guard raw.isFinite, raw > 0.0 else { return 0.0 }
        let clamped = min(max(raw, ChertTileFlipBounds.minPerspectiveDepth), ChertTileFlipBounds.maxPerspectiveDepth)
        return clamped == 0.0 ? 0.0 : clamped
    }
}

public enum ChertTileFlipPreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed(String)

    public var message: String {
        switch self {
        case .corruptedData:
            return "Saved tile flip preferences are corrupted."
        case .saveFailed(let reason):
            return "Failed to save tile flip preferences: \(reason)"
        }
    }
}

public protocol ChertTileFlipPreferencesStore: Sendable {
    func load() -> Result<ChertTileFlipPreferencesSnapshot, ChertTileFlipPreferencesError>
    func save(_ snapshot: ChertTileFlipPreferencesSnapshot) -> Result<Void, ChertTileFlipPreferencesError>
    func clear() -> Result<Void, ChertTileFlipPreferencesError>
}

public final class UserDefaultsChertTileFlipPreferencesStore: ChertTileFlipPreferencesStore, @unchecked Sendable {
    public static let defaultStorageKey = "com.puzzlegame.chertTileFlipPreferences.v1"

    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = UserDefaultsChertTileFlipPreferencesStore.defaultStorageKey
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() -> Result<ChertTileFlipPreferencesSnapshot, ChertTileFlipPreferencesError> {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return .success(.default)
        }
        do {
            let decoded = try decoder.decode(ChertTileFlipPreferencesSnapshot.self, from: data)
            return .success(decoded)
        } catch {
            return .failure(.corruptedData)
        }
    }

    public func save(_ snapshot: ChertTileFlipPreferencesSnapshot) -> Result<Void, ChertTileFlipPreferencesError> {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: storageKey)
            return .success(())
        } catch {
            return .failure(.saveFailed(error.localizedDescription))
        }
    }

    public func clear() -> Result<Void, ChertTileFlipPreferencesError> {
        userDefaults.removeObject(forKey: storageKey)
        return .success(())
    }
}

public final class InMemoryChertTileFlipPreferencesStore: ChertTileFlipPreferencesStore, @unchecked Sendable {
    private let lock = NSLock()
    private var snapshot: ChertTileFlipPreferencesSnapshot?
    private var forcedLoadError: ChertTileFlipPreferencesError?
    private var forcedSaveError: ChertTileFlipPreferencesError?

    public init(initialSnapshot: ChertTileFlipPreferencesSnapshot? = nil) {
        self.snapshot = initialSnapshot
    }

    public func setForcedLoadError(_ error: ChertTileFlipPreferencesError?) {
        lock.lock()
        defer { lock.unlock() }
        forcedLoadError = error
    }

    public func setForcedSaveError(_ error: ChertTileFlipPreferencesError?) {
        lock.lock()
        defer { lock.unlock() }
        forcedSaveError = error
    }

    public func load() -> Result<ChertTileFlipPreferencesSnapshot, ChertTileFlipPreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        if let error = forcedLoadError {
            return .failure(error)
        }
        return .success(snapshot ?? .default)
    }

    public func save(_ snapshot: ChertTileFlipPreferencesSnapshot) -> Result<Void, ChertTileFlipPreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        if let error = forcedSaveError {
            return .failure(error)
        }
        self.snapshot = snapshot
        return .success(())
    }

    public func clear() -> Result<Void, ChertTileFlipPreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        if let error = forcedSaveError {
            return .failure(error)
        }
        snapshot = nil
        return .success(())
    }
}

#if canImport(Combine) && canImport(SwiftUI)
import Combine
import SwiftUI

@MainActor
public final class ChertTileFlipPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: ChertTileFlipPreferencesSnapshot
    @Published public private(set) var error: ChertTileFlipPreferencesError?

    private let store: ChertTileFlipPreferencesStore

    public init(store: ChertTileFlipPreferencesStore = UserDefaultsChertTileFlipPreferencesStore()) {
        self.store = store
        switch store.load() {
        case .success(let loaded):
            self.snapshot = loaded
            self.error = nil
        case .failure(let loadError):
            self.snapshot = .default
            self.error = loadError
        }
    }

    public func setFlipAxis(_ axis: ChertFlipAxis) {
        var next = snapshot
        next.flipAxis = axis
        persist(next)
    }

    public func setDurationSeconds(_ seconds: Double) {
        var next = snapshot
        next.durationSeconds = ChertTileFlipBounds.clampDurationSeconds(seconds)
        persist(next)
    }

    public func setPerspectiveDepth(_ depth: Double) {
        var next = snapshot
        next.perspectiveDepth = ChertTileFlipBounds.clampPerspectiveDepth(depth)
        persist(next)
    }

    public func setRespectReduceMotionEnabled(_ enabled: Bool) {
        var next = snapshot
        next.respectReduceMotionEnabled = enabled
        persist(next)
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

    private func persist(_ next: ChertTileFlipPreferencesSnapshot) {
        switch store.save(next) {
        case .success:
            snapshot = next
            error = nil
        case .failure(let saveError):
            error = saveError
        }
    }
}

public struct ChertTileFlipErrorBannerView: View {
    public let error: ChertTileFlipPreferencesError
    public let onDismiss: () -> Void

    public init(error: ChertTileFlipPreferencesError, onDismiss: @escaping () -> Void) {
        self.error = error
        self.onDismiss = onDismiss
    }

    public var body: some View {
        HStack {
            Text(error.message)
                .font(.footnote)
                .foregroundColor(.red)
            Spacer()
            Button("Dismiss", action: onDismiss)
                .font(.footnote)
        }
        .padding(8)
        .background(Color.red.opacity(0.1))
        .cornerRadius(8)
    }
}

public struct ChertTileFlipPreferencesCardView: View {
    @ObservedObject public var controller: ChertTileFlipPreferencesController

    public init(controller: ChertTileFlipPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Tile Flip")
                .font(.headline)

            if let error = controller.error {
                ChertTileFlipErrorBannerView(error: error) {
                    controller.dismissError()
                }
            }

            Picker(
                "Axis",
                selection: Binding(
                    get: { controller.snapshot.flipAxis },
                    set: { controller.setFlipAxis($0) }
                )
            ) {
                ForEach(ChertFlipAxis.allCases) { axis in
                    Text(axis.displayName).tag(axis)
                }
            }
            .pickerStyle(.segmented)

            VStack(alignment: .leading, spacing: 4) {
                Text(String(format: "Duration: %.2fs", controller.snapshot.durationSeconds))
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.durationSeconds },
                        set: { controller.setDurationSeconds($0) }
                    ),
                    in: ChertTileFlipBounds.minDurationSeconds...ChertTileFlipBounds.maxDurationSeconds
                )
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("Perspective: \(Int((controller.snapshot.perspectiveDepth * 100.0).rounded()))%")
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.perspectiveDepth },
                        set: { controller.setPerspectiveDepth($0) }
                    ),
                    in: ChertTileFlipBounds.minPerspectiveDepth...ChertTileFlipBounds.maxPerspectiveDepth
                )
            }

            Toggle(
                "Respect Reduce Motion",
                isOn: Binding(
                    get: { controller.snapshot.respectReduceMotionEnabled },
                    set: { controller.setRespectReduceMotionEnabled($0) }
                )
            )

            Button("Reset to Default") {
                controller.reset()
            }
            .font(.subheadline)
        }
        .padding()
        .background(Color.secondary.opacity(0.08))
        .cornerRadius(12)
    }
}
#endif
