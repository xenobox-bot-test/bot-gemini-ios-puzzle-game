import Foundation

public enum BasaltStoneGrain: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case fine
    case columnar
    case pitted

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .fine:
            return "Fine"
        case .columnar:
            return "Columnar"
        case .pitted:
            return "Pitted"
        }
    }

    public var shadowBias: Double {
        switch self {
        case .fine:
            return 0.45
        case .columnar:
            return 0.72
        case .pitted:
            return 0.60
        }
    }
}

public enum BasaltBoardTextureBounds {
    public static let minReliefDepth: Double = 0.0
    public static let maxReliefDepth: Double = 1.0
    public static let defaultReliefDepth: Double = 0.38

    public static let minMossEdgeAmount: Double = 0.0
    public static let maxMossEdgeAmount: Double = 1.0
    public static let defaultMossEdgeAmount: Double = 0.22

    public static let defaultStoneGrain: BasaltStoneGrain = .fine
    public static let defaultDampSheenEnabled: Bool = false

    public static let minBevelAngleDegrees: Double = 0.0
    public static let maxBevelAngleDegrees: Double = 90.0

    public static func isValidReliefDepth(_ value: Double) -> Bool {
        value.isFinite && value >= minReliefDepth && value <= maxReliefDepth
    }

    public static func clampReliefDepth(_ value: Double) -> Double {
        guard value.isFinite else { return defaultReliefDepth }
        let clamped = min(max(value, minReliefDepth), maxReliefDepth)
        return clamped == 0.0 ? 0.0 : clamped
    }

    public static func isValidMossEdgeAmount(_ value: Double) -> Bool {
        value.isFinite && value >= minMossEdgeAmount && value <= maxMossEdgeAmount
    }

    public static func clampMossEdgeAmount(_ value: Double) -> Double {
        guard value.isFinite else { return defaultMossEdgeAmount }
        let clamped = min(max(value, minMossEdgeAmount), maxMossEdgeAmount)
        return clamped == 0.0 ? 0.0 : clamped
    }
}

public struct BasaltBoardTexturePreferencesSnapshot: Codable, Equatable, Sendable {
    public var stoneGrain: BasaltStoneGrain
    public var reliefDepth: Double
    public var mossEdgeAmount: Double
    public var dampSheenEnabled: Bool

    public static let `default` = BasaltBoardTexturePreferencesSnapshot(
        stoneGrain: BasaltBoardTextureBounds.defaultStoneGrain,
        reliefDepth: BasaltBoardTextureBounds.defaultReliefDepth,
        mossEdgeAmount: BasaltBoardTextureBounds.defaultMossEdgeAmount,
        dampSheenEnabled: BasaltBoardTextureBounds.defaultDampSheenEnabled
    )

    public init(
        stoneGrain: BasaltStoneGrain = BasaltBoardTextureBounds.defaultStoneGrain,
        reliefDepth: Double = BasaltBoardTextureBounds.defaultReliefDepth,
        mossEdgeAmount: Double = BasaltBoardTextureBounds.defaultMossEdgeAmount,
        dampSheenEnabled: Bool = BasaltBoardTextureBounds.defaultDampSheenEnabled
    ) {
        self.stoneGrain = stoneGrain
        self.reliefDepth = BasaltBoardTextureBounds.clampReliefDepth(reliefDepth)
        self.mossEdgeAmount = BasaltBoardTextureBounds.clampMossEdgeAmount(mossEdgeAmount)
        self.dampSheenEnabled = dampSheenEnabled
    }

    private enum CodingKeys: String, CodingKey {
        case stoneGrain
        case reliefDepth
        case mossEdgeAmount
        case dampSheenEnabled
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let decodedGrain = try container.decode(BasaltStoneGrain.self, forKey: .stoneGrain)
        let decodedRelief = try container.decode(Double.self, forKey: .reliefDepth)
        let decodedMoss = try container.decode(Double.self, forKey: .mossEdgeAmount)
        let decodedDamp = try container.decode(Bool.self, forKey: .dampSheenEnabled)

        guard BasaltBoardTextureBounds.isValidReliefDepth(decodedRelief) else {
            throw DecodingError.dataCorruptedError(
                forKey: .reliefDepth,
                in: container,
                debugDescription: "reliefDepth must be finite and within [0.0, 1.0]."
            )
        }
        guard BasaltBoardTextureBounds.isValidMossEdgeAmount(decodedMoss) else {
            throw DecodingError.dataCorruptedError(
                forKey: .mossEdgeAmount,
                in: container,
                debugDescription: "mossEdgeAmount must be finite and within [0.0, 1.0]."
            )
        }

        self.stoneGrain = decodedGrain
        self.reliefDepth = decodedRelief == 0.0 ? 0.0 : decodedRelief
        self.mossEdgeAmount = decodedMoss == 0.0 ? 0.0 : decodedMoss
        self.dampSheenEnabled = decodedDamp
    }

    public func validated() -> BasaltBoardTexturePreferencesSnapshot {
        BasaltBoardTexturePreferencesSnapshot(
            stoneGrain: stoneGrain,
            reliefDepth: reliefDepth,
            mossEdgeAmount: mossEdgeAmount,
            dampSheenEnabled: dampSheenEnabled
        )
    }

    public func effectiveShadowContrast(bevelAngleDegrees: Double) -> Double {
        guard bevelAngleDegrees.isFinite else { return 0.0 }
        let absoluteAngle = abs(bevelAngleDegrees)
        let clampedAngle = min(
            max(absoluteAngle, BasaltBoardTextureBounds.minBevelAngleDegrees),
            BasaltBoardTextureBounds.maxBevelAngleDegrees
        )
        let angleRatio = clampedAngle / BasaltBoardTextureBounds.maxBevelAngleDegrees
        let result = stoneGrain.shadowBias * reliefDepth * (0.3 + 0.7 * angleRatio)
        guard result.isFinite else { return 0.0 }
        let clamped = min(max(result, 0.0), 1.0)
        return clamped == 0.0 ? 0.0 : clamped
    }

    public func dampnessReflection(ambientHumidity: Double) -> Double {
        guard dampSheenEnabled, ambientHumidity.isFinite else { return 0.0 }
        let clampedHumidity = min(max(ambientHumidity, 0.0), 1.0)
        let mossReduction = 1.0 - 0.4 * mossEdgeAmount
        let result = clampedHumidity * mossReduction * (0.4 + 0.6 * reliefDepth)
        guard result.isFinite else { return 0.0 }
        let clamped = min(max(result, 0.0), 1.0)
        return clamped == 0.0 ? 0.0 : clamped
    }
}

public enum BasaltBoardTexturePreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed(String)
}

public protocol BasaltBoardTexturePreferencesStore: Sendable {
    func load() -> Result<BasaltBoardTexturePreferencesSnapshot, BasaltBoardTexturePreferencesError>
    func save(_ snapshot: BasaltBoardTexturePreferencesSnapshot) -> Result<Void, BasaltBoardTexturePreferencesError>
    func clear() -> Result<Void, BasaltBoardTexturePreferencesError>
}

public final class InMemoryBasaltBoardTexturePreferencesStore: BasaltBoardTexturePreferencesStore, @unchecked Sendable {
    private let lock = NSLock()
    private var stored: BasaltBoardTexturePreferencesSnapshot
    private var forcedSaveError: BasaltBoardTexturePreferencesError?
    private var forcedLoadError: BasaltBoardTexturePreferencesError?

    public init(initial: BasaltBoardTexturePreferencesSnapshot = .default) {
        self.stored = initial.validated()
    }

    public func setForcedSaveError(_ error: BasaltBoardTexturePreferencesError?) {
        lock.lock()
        defer { lock.unlock() }
        forcedSaveError = error
    }

    public func setForcedLoadError(_ error: BasaltBoardTexturePreferencesError?) {
        lock.lock()
        defer { lock.unlock() }
        forcedLoadError = error
    }

    public func load() -> Result<BasaltBoardTexturePreferencesSnapshot, BasaltBoardTexturePreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        if let forcedLoadError {
            return .failure(forcedLoadError)
        }
        return .success(stored)
    }

    public func save(_ snapshot: BasaltBoardTexturePreferencesSnapshot) -> Result<Void, BasaltBoardTexturePreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        if let forcedSaveError {
            return .failure(forcedSaveError)
        }
        stored = snapshot.validated()
        return .success(())
    }

    public func clear() -> Result<Void, BasaltBoardTexturePreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        stored = .default
        return .success(())
    }
}

public final class UserDefaultsBasaltBoardTexturePreferencesStore: BasaltBoardTexturePreferencesStore, @unchecked Sendable {
    public static let defaultStorageKey = "com.puzzlegame.basaltBoardTexturePreferences.v1"

    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = UserDefaultsBasaltBoardTexturePreferencesStore.defaultStorageKey
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() -> Result<BasaltBoardTexturePreferencesSnapshot, BasaltBoardTexturePreferencesError> {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return .success(.default)
        }
        do {
            let decoded = try decoder.decode(BasaltBoardTexturePreferencesSnapshot.self, from: data)
            return .success(decoded.validated())
        } catch {
            return .failure(.corruptedData)
        }
    }

    public func save(_ snapshot: BasaltBoardTexturePreferencesSnapshot) -> Result<Void, BasaltBoardTexturePreferencesError> {
        do {
            let data = try encoder.encode(snapshot.validated())
            userDefaults.set(data, forKey: storageKey)
            return .success(())
        } catch {
            return .failure(.saveFailed(error.localizedDescription))
        }
    }

    public func clear() -> Result<Void, BasaltBoardTexturePreferencesError> {
        userDefaults.removeObject(forKey: storageKey)
        return .success(())
    }
}

@MainActor
public final class BasaltBoardTexturePreferencesController: ObservableObject {
    @Published public private(set) var snapshot: BasaltBoardTexturePreferencesSnapshot
    @Published public private(set) var error: BasaltBoardTexturePreferencesError?

    private let store: any BasaltBoardTexturePreferencesStore

    public init(store: any BasaltBoardTexturePreferencesStore = UserDefaultsBasaltBoardTexturePreferencesStore()) {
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

    public func setStoneGrain(_ grain: BasaltStoneGrain) {
        var next = snapshot
        next.stoneGrain = grain
        apply(next)
    }

    public func setReliefDepth(_ depth: Double) {
        var next = snapshot
        next.reliefDepth = BasaltBoardTextureBounds.clampReliefDepth(depth)
        apply(next)
    }

    public func setMossEdgeAmount(_ amount: Double) {
        var next = snapshot
        next.mossEdgeAmount = BasaltBoardTextureBounds.clampMossEdgeAmount(amount)
        apply(next)
    }

    public func setDampSheenEnabled(_ enabled: Bool) {
        var next = snapshot
        next.dampSheenEnabled = enabled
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

    private func apply(_ candidate: BasaltBoardTexturePreferencesSnapshot) {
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

public struct BasaltBoardTextureErrorBannerView: View {
    public let error: BasaltBoardTexturePreferencesError
    public let onDismiss: () -> Void

    public init(error: BasaltBoardTexturePreferencesError, onDismiss: @escaping () -> Void) {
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
            return "Saved basalt texture settings were corrupted and reset to defaults."
        case .saveFailed(let reason):
            return "Could not save basalt texture settings: \(reason)"
        }
    }
}

public struct BasaltBoardTextureCardView: View {
    @ObservedObject public var controller: BasaltBoardTexturePreferencesController

    public init(controller: BasaltBoardTexturePreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Basalt Board Texture")
                .font(.headline)

            if let error = controller.error {
                BasaltBoardTextureErrorBannerView(error: error) {
                    controller.dismissError()
                }
            }

            Picker(
                "Stone Grain",
                selection: Binding(
                    get: { controller.snapshot.stoneGrain },
                    set: { controller.setStoneGrain($0) }
                )
            ) {
                ForEach(BasaltStoneGrain.allCases) { grain in
                    Text(grain.displayName).tag(grain)
                }
            }
            .pickerStyle(.segmented)

            VStack(alignment: .leading, spacing: 4) {
                Text("Relief Depth: \(Int((controller.snapshot.reliefDepth * 100).rounded()))%")
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.reliefDepth },
                        set: { controller.setReliefDepth($0) }
                    ),
                    in: BasaltBoardTextureBounds.minReliefDepth...BasaltBoardTextureBounds.maxReliefDepth
                )
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("Moss Edge Amount: \(Int((controller.snapshot.mossEdgeAmount * 100).rounded()))%")
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.mossEdgeAmount },
                        set: { controller.setMossEdgeAmount($0) }
                    ),
                    in: BasaltBoardTextureBounds.minMossEdgeAmount...BasaltBoardTextureBounds.maxMossEdgeAmount
                )
            }

            Toggle(
                "Damp Sheen",
                isOn: Binding(
                    get: { controller.snapshot.dampSheenEnabled },
                    set: { controller.setDampSheenEnabled($0) }
                )
            )

            Button("Reset Texture Defaults") {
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
