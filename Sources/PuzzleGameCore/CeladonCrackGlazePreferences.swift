import Foundation

public enum CeladonGlazeTint: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case jade
    case mist
    case pine

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .jade:
            return "Jade"
        case .mist:
            return "Mist"
        case .pine:
            return "Pine"
        }
    }

    public var baseLuminance: Double {
        switch self {
        case .jade:
            return 0.54
        case .mist:
            return 0.68
        case .pine:
            return 0.39
        }
    }
}

public enum CeladonCrackGlazeBounds {
    public static let minCrackleDensity: Double = 0.0
    public static let maxCrackleDensity: Double = 1.0
    public static let defaultCrackleDensity: Double = 0.40

    public static let minKilnGloss: Double = 0.0
    public static let maxKilnGloss: Double = 1.0
    public static let defaultKilnGloss: Double = 0.65

    public static let defaultGlazeTint: CeladonGlazeTint = .jade
    public static let defaultCrazingAccentEnabled: Bool = true

    public static let minZoomScale: Double = 0.25
    public static let maxZoomScale: Double = 4.0
    public static let minViewingAngleDegrees: Double = 0.0
    public static let maxViewingAngleDegrees: Double = 90.0

    public static func isValidCrackleDensity(_ value: Double) -> Bool {
        value.isFinite && value >= minCrackleDensity && value <= maxCrackleDensity
    }

    public static func clampCrackleDensity(_ value: Double) -> Double {
        guard value.isFinite else { return defaultCrackleDensity }
        let clamped = min(max(value, minCrackleDensity), maxCrackleDensity)
        return clamped == 0.0 ? 0.0 : clamped
    }

    public static func isValidKilnGloss(_ value: Double) -> Bool {
        value.isFinite && value >= minKilnGloss && value <= maxKilnGloss
    }

    public static func clampKilnGloss(_ value: Double) -> Double {
        guard value.isFinite else { return defaultKilnGloss }
        let clamped = min(max(value, minKilnGloss), maxKilnGloss)
        return clamped == 0.0 ? 0.0 : clamped
    }
}

public struct CeladonCrackGlazePreferencesSnapshot: Codable, Equatable, Sendable {
    public var glazeTint: CeladonGlazeTint
    public var crackleDensity: Double
    public var kilnGloss: Double
    public var crazingAccentEnabled: Bool

    public static let `default` = CeladonCrackGlazePreferencesSnapshot(
        glazeTint: CeladonCrackGlazeBounds.defaultGlazeTint,
        crackleDensity: CeladonCrackGlazeBounds.defaultCrackleDensity,
        kilnGloss: CeladonCrackGlazeBounds.defaultKilnGloss,
        crazingAccentEnabled: CeladonCrackGlazeBounds.defaultCrazingAccentEnabled
    )

    public init(
        glazeTint: CeladonGlazeTint = CeladonCrackGlazeBounds.defaultGlazeTint,
        crackleDensity: Double = CeladonCrackGlazeBounds.defaultCrackleDensity,
        kilnGloss: Double = CeladonCrackGlazeBounds.defaultKilnGloss,
        crazingAccentEnabled: Bool = CeladonCrackGlazeBounds.defaultCrazingAccentEnabled
    ) {
        self.glazeTint = glazeTint
        self.crackleDensity = CeladonCrackGlazeBounds.clampCrackleDensity(crackleDensity)
        self.kilnGloss = CeladonCrackGlazeBounds.clampKilnGloss(kilnGloss)
        self.crazingAccentEnabled = crazingAccentEnabled
    }

    private enum CodingKeys: String, CodingKey {
        case glazeTint
        case crackleDensity
        case kilnGloss
        case crazingAccentEnabled
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let decodedTint = try container.decode(CeladonGlazeTint.self, forKey: .glazeTint)
        let decodedDensity = try container.decode(Double.self, forKey: .crackleDensity)
        let decodedGloss = try container.decode(Double.self, forKey: .kilnGloss)
        let decodedAccent = try container.decode(Bool.self, forKey: .crazingAccentEnabled)

        guard CeladonCrackGlazeBounds.isValidCrackleDensity(decodedDensity) else {
            throw DecodingError.dataCorruptedError(
                forKey: .crackleDensity,
                in: container,
                debugDescription: "crackleDensity must be finite and within [0.0, 1.0]."
            )
        }
        guard CeladonCrackGlazeBounds.isValidKilnGloss(decodedGloss) else {
            throw DecodingError.dataCorruptedError(
                forKey: .kilnGloss,
                in: container,
                debugDescription: "kilnGloss must be finite and within [0.0, 1.0]."
            )
        }

        self.glazeTint = decodedTint
        self.crackleDensity = decodedDensity == 0.0 ? 0.0 : decodedDensity
        self.kilnGloss = decodedGloss == 0.0 ? 0.0 : decodedGloss
        self.crazingAccentEnabled = decodedAccent
    }

    public func validated() -> CeladonCrackGlazePreferencesSnapshot {
        CeladonCrackGlazePreferencesSnapshot(
            glazeTint: glazeTint,
            crackleDensity: crackleDensity,
            kilnGloss: kilnGloss,
            crazingAccentEnabled: crazingAccentEnabled
        )
    }

    public func crackleVisibility(zoomScale: Double) -> Double {
        guard crazingAccentEnabled, zoomScale.isFinite, zoomScale > 0.0 else { return 0.0 }
        let boundedZoom = min(
            max(zoomScale, CeladonCrackGlazeBounds.minZoomScale),
            CeladonCrackGlazeBounds.maxZoomScale
        )
        let zoomFactor = boundedZoom / CeladonCrackGlazeBounds.maxZoomScale
        let value = crackleDensity * (0.35 + 0.65 * zoomFactor)
        guard value.isFinite else { return 0.0 }
        let clamped = min(max(value, 0.0), 1.0)
        return clamped == 0.0 ? 0.0 : clamped
    }

    public func specularSheen(viewingAngleDegrees: Double) -> Double {
        guard viewingAngleDegrees.isFinite else { return 0.0 }
        let absoluteAngle = abs(viewingAngleDegrees)
        let clampedAngle = min(
            max(absoluteAngle, CeladonCrackGlazeBounds.minViewingAngleDegrees),
            CeladonCrackGlazeBounds.maxViewingAngleDegrees
        )
        let grazingRatio = clampedAngle / CeladonCrackGlazeBounds.maxViewingAngleDegrees
        let result = glazeTint.baseLuminance * kilnGloss * (0.25 + 0.75 * grazingRatio)
        guard result.isFinite else { return 0.0 }
        let clamped = min(max(result, 0.0), 1.0)
        return clamped == 0.0 ? 0.0 : clamped
    }
}

public enum CeladonCrackGlazePreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed(String)
}

public protocol CeladonCrackGlazePreferencesStore: Sendable {
    func load() -> Result<CeladonCrackGlazePreferencesSnapshot, CeladonCrackGlazePreferencesError>
    func save(_ snapshot: CeladonCrackGlazePreferencesSnapshot) -> Result<Void, CeladonCrackGlazePreferencesError>
    func clear() -> Result<Void, CeladonCrackGlazePreferencesError>
}

public final class InMemoryCeladonCrackGlazePreferencesStore: CeladonCrackGlazePreferencesStore, @unchecked Sendable {
    private let lock = NSLock()
    private var stored: CeladonCrackGlazePreferencesSnapshot
    private var forcedSaveError: CeladonCrackGlazePreferencesError?
    private var forcedLoadError: CeladonCrackGlazePreferencesError?

    public init(initial: CeladonCrackGlazePreferencesSnapshot = .default) {
        self.stored = initial.validated()
    }

    public func setForcedSaveError(_ error: CeladonCrackGlazePreferencesError?) {
        lock.lock()
        defer { lock.unlock() }
        forcedSaveError = error
    }

    public func setForcedLoadError(_ error: CeladonCrackGlazePreferencesError?) {
        lock.lock()
        defer { lock.unlock() }
        forcedLoadError = error
    }

    public func load() -> Result<CeladonCrackGlazePreferencesSnapshot, CeladonCrackGlazePreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        if let forcedLoadError {
            return .failure(forcedLoadError)
        }
        return .success(stored)
    }

    public func save(_ snapshot: CeladonCrackGlazePreferencesSnapshot) -> Result<Void, CeladonCrackGlazePreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        if let forcedSaveError {
            return .failure(forcedSaveError)
        }
        stored = snapshot.validated()
        return .success(())
    }

    public func clear() -> Result<Void, CeladonCrackGlazePreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        stored = .default
        return .success(())
    }
}

public final class UserDefaultsCeladonCrackGlazePreferencesStore: CeladonCrackGlazePreferencesStore, @unchecked Sendable {
    public static let defaultStorageKey = "com.puzzlegame.celadonCrackGlazePreferences.v1"

    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = UserDefaultsCeladonCrackGlazePreferencesStore.defaultStorageKey
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() -> Result<CeladonCrackGlazePreferencesSnapshot, CeladonCrackGlazePreferencesError> {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return .success(.default)
        }
        do {
            let decoded = try decoder.decode(CeladonCrackGlazePreferencesSnapshot.self, from: data)
            return .success(decoded.validated())
        } catch {
            return .failure(.corruptedData)
        }
    }

    public func save(_ snapshot: CeladonCrackGlazePreferencesSnapshot) -> Result<Void, CeladonCrackGlazePreferencesError> {
        do {
            let data = try encoder.encode(snapshot.validated())
            userDefaults.set(data, forKey: storageKey)
            return .success(())
        } catch {
            return .failure(.saveFailed(error.localizedDescription))
        }
    }

    public func clear() -> Result<Void, CeladonCrackGlazePreferencesError> {
        userDefaults.removeObject(forKey: storageKey)
        return .success(())
    }
}

@MainActor
public final class CeladonCrackGlazePreferencesController: ObservableObject {
    @Published public private(set) var snapshot: CeladonCrackGlazePreferencesSnapshot
    @Published public private(set) var error: CeladonCrackGlazePreferencesError?

    private let store: any CeladonCrackGlazePreferencesStore

    public init(store: any CeladonCrackGlazePreferencesStore = UserDefaultsCeladonCrackGlazePreferencesStore()) {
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

    public func setGlazeTint(_ tint: CeladonGlazeTint) {
        var next = snapshot
        next.glazeTint = tint
        apply(next)
    }

    public func setCrackleDensity(_ density: Double) {
        var next = snapshot
        next.crackleDensity = CeladonCrackGlazeBounds.clampCrackleDensity(density)
        apply(next)
    }

    public func setKilnGloss(_ gloss: Double) {
        var next = snapshot
        next.kilnGloss = CeladonCrackGlazeBounds.clampKilnGloss(gloss)
        apply(next)
    }

    public func setCrazingAccentEnabled(_ enabled: Bool) {
        var next = snapshot
        next.crazingAccentEnabled = enabled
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

    private func apply(_ candidate: CeladonCrackGlazePreferencesSnapshot) {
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

public struct CeladonCrackGlazeErrorBannerView: View {
    public let error: CeladonCrackGlazePreferencesError
    public let onDismiss: () -> Void

    public init(error: CeladonCrackGlazePreferencesError, onDismiss: @escaping () -> Void) {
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
            return "Saved celadon glaze settings were corrupted and reset to defaults."
        case .saveFailed(let reason):
            return "Could not save celadon glaze settings: \(reason)"
        }
    }
}

public struct CeladonCrackGlazeCardView: View {
    @ObservedObject public var controller: CeladonCrackGlazePreferencesController

    public init(controller: CeladonCrackGlazePreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Celadon Crack Glaze")
                .font(.headline)

            if let error = controller.error {
                CeladonCrackGlazeErrorBannerView(error: error) {
                    controller.dismissError()
                }
            }

            Picker(
                "Glaze Tint",
                selection: Binding(
                    get: { controller.snapshot.glazeTint },
                    set: { controller.setGlazeTint($0) }
                )
            ) {
                ForEach(CeladonGlazeTint.allCases) { tint in
                    Text(tint.displayName).tag(tint)
                }
            }
            .pickerStyle(.segmented)

            VStack(alignment: .leading, spacing: 4) {
                Text("Crackle Density: \(Int((controller.snapshot.crackleDensity * 100).rounded()))%")
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.crackleDensity },
                        set: { controller.setCrackleDensity($0) }
                    ),
                    in: CeladonCrackGlazeBounds.minCrackleDensity...CeladonCrackGlazeBounds.maxCrackleDensity
                )
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("Kiln Gloss: \(Int((controller.snapshot.kilnGloss * 100).rounded()))%")
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.kilnGloss },
                        set: { controller.setKilnGloss($0) }
                    ),
                    in: CeladonCrackGlazeBounds.minKilnGloss...CeladonCrackGlazeBounds.maxKilnGloss
                )
            }

            Toggle(
                "Crazing Accent",
                isOn: Binding(
                    get: { controller.snapshot.crazingAccentEnabled },
                    set: { controller.setCrazingAccentEnabled($0) }
                )
            )

            Button("Reset Glaze Defaults") {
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
