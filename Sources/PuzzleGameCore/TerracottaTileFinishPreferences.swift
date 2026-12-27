import Foundation

public enum TerracottaClayTone: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case sienna
    case ochre
    case slate

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .sienna:
            return "Sienna"
        case .ochre:
            return "Ochre"
        case .slate:
            return "Slate"
        }
    }

    public var baseReflectance: Double {
        switch self {
        case .sienna:
            return 0.42
        case .ochre:
            return 0.56
        case .slate:
            return 0.34
        }
    }
}

public enum TerracottaTileFinishBounds {
    public static let minGrainRoughness: Double = 0.0
    public static let maxGrainRoughness: Double = 1.0
    public static let defaultGrainRoughness: Double = 0.45

    public static let minRimGlazeSheen: Double = 0.0
    public static let maxRimGlazeSheen: Double = 1.0
    public static let defaultRimGlazeSheen: Double = 0.30

    public static let defaultClayTone: TerracottaClayTone = .sienna
    public static let defaultWearPatinaEnabled: Bool = true

    public static let maxPatinaMoveCount: Int = 500
    public static let minLightAngleDegrees: Double = -90.0
    public static let maxLightAngleDegrees: Double = 90.0

    public static func isValidGrainRoughness(_ value: Double) -> Bool {
        value.isFinite && value >= minGrainRoughness && value <= maxGrainRoughness
    }

    public static func clampGrainRoughness(_ value: Double) -> Double {
        guard value.isFinite else { return defaultGrainRoughness }
        let clamped = min(max(value, minGrainRoughness), maxGrainRoughness)
        return clamped == 0.0 ? 0.0 : clamped
    }

    public static func isValidRimGlazeSheen(_ value: Double) -> Bool {
        value.isFinite && value >= minRimGlazeSheen && value <= maxRimGlazeSheen
    }

    public static func clampRimGlazeSheen(_ value: Double) -> Double {
        guard value.isFinite else { return defaultRimGlazeSheen }
        let clamped = min(max(value, minRimGlazeSheen), maxRimGlazeSheen)
        return clamped == 0.0 ? 0.0 : clamped
    }
}

public struct TerracottaTileFinishPreferencesSnapshot: Codable, Equatable, Sendable {
    public var clayTone: TerracottaClayTone
    public var grainRoughness: Double
    public var rimGlazeSheen: Double
    public var wearPatinaEnabled: Bool

    public static let `default` = TerracottaTileFinishPreferencesSnapshot(
        clayTone: TerracottaTileFinishBounds.defaultClayTone,
        grainRoughness: TerracottaTileFinishBounds.defaultGrainRoughness,
        rimGlazeSheen: TerracottaTileFinishBounds.defaultRimGlazeSheen,
        wearPatinaEnabled: TerracottaTileFinishBounds.defaultWearPatinaEnabled
    )

    public init(
        clayTone: TerracottaClayTone = TerracottaTileFinishBounds.defaultClayTone,
        grainRoughness: Double = TerracottaTileFinishBounds.defaultGrainRoughness,
        rimGlazeSheen: Double = TerracottaTileFinishBounds.defaultRimGlazeSheen,
        wearPatinaEnabled: Bool = TerracottaTileFinishBounds.defaultWearPatinaEnabled
    ) {
        self.clayTone = clayTone
        self.grainRoughness = TerracottaTileFinishBounds.clampGrainRoughness(grainRoughness)
        self.rimGlazeSheen = TerracottaTileFinishBounds.clampRimGlazeSheen(rimGlazeSheen)
        self.wearPatinaEnabled = wearPatinaEnabled
    }

    private enum CodingKeys: String, CodingKey {
        case clayTone
        case grainRoughness
        case rimGlazeSheen
        case wearPatinaEnabled
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let decodedTone = try container.decode(TerracottaClayTone.self, forKey: .clayTone)
        let decodedRoughness = try container.decode(Double.self, forKey: .grainRoughness)
        let decodedSheen = try container.decode(Double.self, forKey: .rimGlazeSheen)
        let decodedPatina = try container.decode(Bool.self, forKey: .wearPatinaEnabled)

        guard TerracottaTileFinishBounds.isValidGrainRoughness(decodedRoughness) else {
            throw DecodingError.dataCorruptedError(
                forKey: .grainRoughness,
                in: container,
                debugDescription: "grainRoughness must be finite and within [0.0, 1.0]."
            )
        }
        guard TerracottaTileFinishBounds.isValidRimGlazeSheen(decodedSheen) else {
            throw DecodingError.dataCorruptedError(
                forKey: .rimGlazeSheen,
                in: container,
                debugDescription: "rimGlazeSheen must be finite and within [0.0, 1.0]."
            )
        }

        self.clayTone = decodedTone
        self.grainRoughness = decodedRoughness == 0.0 ? 0.0 : decodedRoughness
        self.rimGlazeSheen = decodedSheen == 0.0 ? 0.0 : decodedSheen
        self.wearPatinaEnabled = decodedPatina
    }

    public func validated() -> TerracottaTileFinishPreferencesSnapshot {
        TerracottaTileFinishPreferencesSnapshot(
            clayTone: clayTone,
            grainRoughness: grainRoughness,
            rimGlazeSheen: rimGlazeSheen,
            wearPatinaEnabled: wearPatinaEnabled
        )
    }

    public func patinaFactor(moveCount: Int) -> Double {
        guard wearPatinaEnabled, moveCount > 0 else { return 0.0 }
        let boundedMoves = min(moveCount, TerracottaTileFinishBounds.maxPatinaMoveCount)
        let ratio = Double(boundedMoves) / Double(TerracottaTileFinishBounds.maxPatinaMoveCount)
        let scaled = ratio * (0.5 + 0.5 * grainRoughness)
        guard scaled.isFinite else { return 0.0 }
        let clamped = min(max(scaled, 0.0), 1.0)
        return clamped == 0.0 ? 0.0 : clamped
    }

    public func surfaceHighlightOpacity(lightAngleDegrees: Double) -> Double {
        guard lightAngleDegrees.isFinite else { return 0.0 }
        let clampedAngle = min(
            max(lightAngleDegrees, TerracottaTileFinishBounds.minLightAngleDegrees),
            TerracottaTileFinishBounds.maxLightAngleDegrees
        )
        let normalizedAngle = abs(clampedAngle) / TerracottaTileFinishBounds.maxLightAngleDegrees
        let grazingFactor = 1.0 - normalizedAngle
        let sheenContribution = rimGlazeSheen * (0.4 + 0.6 * grazingFactor)
        let roughnessDampening = 1.0 - 0.35 * grainRoughness
        let result = clayTone.baseReflectance * sheenContribution * roughnessDampening
        guard result.isFinite else { return 0.0 }
        let clamped = min(max(result, 0.0), 1.0)
        return clamped == 0.0 ? 0.0 : clamped
    }
}

public enum TerracottaTileFinishPreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed(String)
}

public protocol TerracottaTileFinishPreferencesStore: Sendable {
    func load() -> Result<TerracottaTileFinishPreferencesSnapshot, TerracottaTileFinishPreferencesError>
    func save(_ snapshot: TerracottaTileFinishPreferencesSnapshot) -> Result<Void, TerracottaTileFinishPreferencesError>
    func clear() -> Result<Void, TerracottaTileFinishPreferencesError>
}

public final class InMemoryTerracottaTileFinishPreferencesStore: TerracottaTileFinishPreferencesStore, @unchecked Sendable {
    private let lock = NSLock()
    private var stored: TerracottaTileFinishPreferencesSnapshot
    private var forcedSaveError: TerracottaTileFinishPreferencesError?
    private var forcedLoadError: TerracottaTileFinishPreferencesError?

    public init(initial: TerracottaTileFinishPreferencesSnapshot = .default) {
        self.stored = initial.validated()
    }

    public func setForcedSaveError(_ error: TerracottaTileFinishPreferencesError?) {
        lock.lock()
        defer { lock.unlock() }
        forcedSaveError = error
    }

    public func setForcedLoadError(_ error: TerracottaTileFinishPreferencesError?) {
        lock.lock()
        defer { lock.unlock() }
        forcedLoadError = error
    }

    public func load() -> Result<TerracottaTileFinishPreferencesSnapshot, TerracottaTileFinishPreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        if let forcedLoadError {
            return .failure(forcedLoadError)
        }
        return .success(stored)
    }

    public func save(_ snapshot: TerracottaTileFinishPreferencesSnapshot) -> Result<Void, TerracottaTileFinishPreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        if let forcedSaveError {
            return .failure(forcedSaveError)
        }
        stored = snapshot.validated()
        return .success(())
    }

    public func clear() -> Result<Void, TerracottaTileFinishPreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        stored = .default
        return .success(())
    }
}

public final class UserDefaultsTerracottaTileFinishPreferencesStore: TerracottaTileFinishPreferencesStore, @unchecked Sendable {
    public static let defaultStorageKey = "com.puzzlegame.terracottaTileFinishPreferences.v1"

    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = UserDefaultsTerracottaTileFinishPreferencesStore.defaultStorageKey
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() -> Result<TerracottaTileFinishPreferencesSnapshot, TerracottaTileFinishPreferencesError> {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return .success(.default)
        }
        do {
            let decoded = try decoder.decode(TerracottaTileFinishPreferencesSnapshot.self, from: data)
            return .success(decoded.validated())
        } catch {
            return .failure(.corruptedData)
        }
    }

    public func save(_ snapshot: TerracottaTileFinishPreferencesSnapshot) -> Result<Void, TerracottaTileFinishPreferencesError> {
        do {
            let data = try encoder.encode(snapshot.validated())
            userDefaults.set(data, forKey: storageKey)
            return .success(())
        } catch {
            return .failure(.saveFailed(error.localizedDescription))
        }
    }

    public func clear() -> Result<Void, TerracottaTileFinishPreferencesError> {
        userDefaults.removeObject(forKey: storageKey)
        return .success(())
    }
}

@MainActor
public final class TerracottaTileFinishPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: TerracottaTileFinishPreferencesSnapshot
    @Published public private(set) var error: TerracottaTileFinishPreferencesError?

    private let store: any TerracottaTileFinishPreferencesStore

    public init(store: any TerracottaTileFinishPreferencesStore = UserDefaultsTerracottaTileFinishPreferencesStore()) {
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

    public func setClayTone(_ tone: TerracottaClayTone) {
        var next = snapshot
        next.clayTone = tone
        apply(next)
    }

    public func setGrainRoughness(_ roughness: Double) {
        var next = snapshot
        next.grainRoughness = TerracottaTileFinishBounds.clampGrainRoughness(roughness)
        apply(next)
    }

    public func setRimGlazeSheen(_ sheen: Double) {
        var next = snapshot
        next.rimGlazeSheen = TerracottaTileFinishBounds.clampRimGlazeSheen(sheen)
        apply(next)
    }

    public func setWearPatinaEnabled(_ enabled: Bool) {
        var next = snapshot
        next.wearPatinaEnabled = enabled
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

    private func apply(_ candidate: TerracottaTileFinishPreferencesSnapshot) {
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

public struct TerracottaTileFinishErrorBannerView: View {
    public let error: TerracottaTileFinishPreferencesError
    public let onDismiss: () -> Void

    public init(error: TerracottaTileFinishPreferencesError, onDismiss: @escaping () -> Void) {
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
            return "Saved terracotta finish settings were corrupted and reset to defaults."
        case .saveFailed(let reason):
            return "Could not save terracotta finish settings: \(reason)"
        }
    }
}

public struct TerracottaTileFinishCardView: View {
    @ObservedObject public var controller: TerracottaTileFinishPreferencesController

    public init(controller: TerracottaTileFinishPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Terracotta Tile Finish")
                .font(.headline)

            if let error = controller.error {
                TerracottaTileFinishErrorBannerView(error: error) {
                    controller.dismissError()
                }
            }

            Picker(
                "Clay Tone",
                selection: Binding(
                    get: { controller.snapshot.clayTone },
                    set: { controller.setClayTone($0) }
                )
            ) {
                ForEach(TerracottaClayTone.allCases) { tone in
                    Text(tone.displayName).tag(tone)
                }
            }
            .pickerStyle(.segmented)

            VStack(alignment: .leading, spacing: 4) {
                Text("Grain Roughness: \(Int((controller.snapshot.grainRoughness * 100).rounded()))%")
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.grainRoughness },
                        set: { controller.setGrainRoughness($0) }
                    ),
                    in: TerracottaTileFinishBounds.minGrainRoughness...TerracottaTileFinishBounds.maxGrainRoughness
                )
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("Rim Glaze Sheen: \(Int((controller.snapshot.rimGlazeSheen * 100).rounded()))%")
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.rimGlazeSheen },
                        set: { controller.setRimGlazeSheen($0) }
                    ),
                    in: TerracottaTileFinishBounds.minRimGlazeSheen...TerracottaTileFinishBounds.maxRimGlazeSheen
                )
            }

            Toggle(
                "Wear Patina",
                isOn: Binding(
                    get: { controller.snapshot.wearPatinaEnabled },
                    set: { controller.setWearPatinaEnabled($0) }
                )
            )

            Button("Reset Finish Defaults") {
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
