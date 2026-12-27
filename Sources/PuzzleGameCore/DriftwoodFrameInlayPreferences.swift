import Foundation

public enum DriftwoodGrainPalette: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case birch
    case cedar
    case weathered

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .birch:
            return "Birch"
        case .cedar:
            return "Cedar"
        case .weathered:
            return "Weathered"
        }
    }

    public var warmthFactor: Double {
        switch self {
        case .birch:
            return 0.68
        case .cedar:
            return 0.84
        case .weathered:
            return 0.56
        }
    }
}

public enum DriftwoodFrameInlayBounds {
    public static let minInlayWidthPoints: Double = 1.0
    public static let maxInlayWidthPoints: Double = 16.0
    public static let defaultInlayWidthPoints: Double = 4.0

    public static let minBevelSoftness: Double = 0.0
    public static let maxBevelSoftness: Double = 1.0
    public static let defaultBevelSoftness: Double = 0.35

    public static let defaultGrainPalette: DriftwoodGrainPalette = .cedar
    public static let defaultCornerBrassPinsEnabled: Bool = true

    public static let minBoardDimensionPoints: Double = 120.0
    public static let maxBoardDimensionPoints: Double = 1200.0
    public static let maxBorderFraction: Double = 0.05

    public static func isValidInlayWidthPoints(_ value: Double) -> Bool {
        value.isFinite && value >= minInlayWidthPoints && value <= maxInlayWidthPoints
    }

    public static func clampInlayWidthPoints(_ value: Double) -> Double {
        guard value.isFinite else { return defaultInlayWidthPoints }
        let clamped = min(max(value, minInlayWidthPoints), maxInlayWidthPoints)
        return clamped == 0.0 ? 0.0 : clamped
    }

    public static func isValidBevelSoftness(_ value: Double) -> Bool {
        value.isFinite && value >= minBevelSoftness && value <= maxBevelSoftness
    }

    public static func clampBevelSoftness(_ value: Double) -> Double {
        guard value.isFinite else { return defaultBevelSoftness }
        let clamped = min(max(value, minBevelSoftness), maxBevelSoftness)
        return clamped == 0.0 ? 0.0 : clamped
    }
}

public struct DriftwoodFrameInlayPreferencesSnapshot: Codable, Equatable, Sendable {
    public var grainPalette: DriftwoodGrainPalette
    public var inlayWidthPoints: Double
    public var bevelSoftness: Double
    public var cornerBrassPinsEnabled: Bool

    public static let `default` = DriftwoodFrameInlayPreferencesSnapshot(
        grainPalette: DriftwoodFrameInlayBounds.defaultGrainPalette,
        inlayWidthPoints: DriftwoodFrameInlayBounds.defaultInlayWidthPoints,
        bevelSoftness: DriftwoodFrameInlayBounds.defaultBevelSoftness,
        cornerBrassPinsEnabled: DriftwoodFrameInlayBounds.defaultCornerBrassPinsEnabled
    )

    public init(
        grainPalette: DriftwoodGrainPalette = DriftwoodFrameInlayBounds.defaultGrainPalette,
        inlayWidthPoints: Double = DriftwoodFrameInlayBounds.defaultInlayWidthPoints,
        bevelSoftness: Double = DriftwoodFrameInlayBounds.defaultBevelSoftness,
        cornerBrassPinsEnabled: Bool = DriftwoodFrameInlayBounds.defaultCornerBrassPinsEnabled
    ) {
        self.grainPalette = grainPalette
        self.inlayWidthPoints = DriftwoodFrameInlayBounds.clampInlayWidthPoints(inlayWidthPoints)
        self.bevelSoftness = DriftwoodFrameInlayBounds.clampBevelSoftness(bevelSoftness)
        self.cornerBrassPinsEnabled = cornerBrassPinsEnabled
    }

    private enum CodingKeys: String, CodingKey {
        case grainPalette
        case inlayWidthPoints
        case bevelSoftness
        case cornerBrassPinsEnabled
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let decodedPalette = try container.decode(DriftwoodGrainPalette.self, forKey: .grainPalette)
        let decodedWidth = try container.decode(Double.self, forKey: .inlayWidthPoints)
        let decodedSoftness = try container.decode(Double.self, forKey: .bevelSoftness)
        let decodedPins = try container.decode(Bool.self, forKey: .cornerBrassPinsEnabled)

        guard DriftwoodFrameInlayBounds.isValidInlayWidthPoints(decodedWidth) else {
            throw DecodingError.dataCorruptedError(
                forKey: .inlayWidthPoints,
                in: container,
                debugDescription: "inlayWidthPoints must be finite and within [1.0, 16.0]."
            )
        }
        guard DriftwoodFrameInlayBounds.isValidBevelSoftness(decodedSoftness) else {
            throw DecodingError.dataCorruptedError(
                forKey: .bevelSoftness,
                in: container,
                debugDescription: "bevelSoftness must be finite and within [0.0, 1.0]."
            )
        }

        self.grainPalette = decodedPalette
        self.inlayWidthPoints = decodedWidth == 0.0 ? 0.0 : decodedWidth
        self.bevelSoftness = decodedSoftness == 0.0 ? 0.0 : decodedSoftness
        self.cornerBrassPinsEnabled = decodedPins
    }

    public func validated() -> DriftwoodFrameInlayPreferencesSnapshot {
        DriftwoodFrameInlayPreferencesSnapshot(
            grainPalette: grainPalette,
            inlayWidthPoints: inlayWidthPoints,
            bevelSoftness: bevelSoftness,
            cornerBrassPinsEnabled: cornerBrassPinsEnabled
        )
    }

    public func effectiveBorderWidth(boardDimensionPoints: Double) -> Double {
        guard boardDimensionPoints.isFinite, boardDimensionPoints > 0.0 else { return 0.0 }
        let boundedDimension = min(
            max(boardDimensionPoints, DriftwoodFrameInlayBounds.minBoardDimensionPoints),
            DriftwoodFrameInlayBounds.maxBoardDimensionPoints
        )
        let maxAllowed = boundedDimension * DriftwoodFrameInlayBounds.maxBorderFraction
        let scaled = inlayWidthPoints * (1.0 - 0.15 * bevelSoftness)
        guard maxAllowed.isFinite, scaled.isFinite else { return 0.0 }
        let clamped = min(max(scaled, DriftwoodFrameInlayBounds.minInlayWidthPoints), maxAllowed)
        return clamped == 0.0 ? 0.0 : clamped
    }

    public func pinHighlightOpacity(lightIntensity: Double) -> Double {
        guard cornerBrassPinsEnabled, lightIntensity.isFinite else { return 0.0 }
        let clampedLight = min(max(lightIntensity, 0.0), 1.0)
        let result = clampedLight * grainPalette.warmthFactor * (1.0 - 0.25 * bevelSoftness)
        guard result.isFinite else { return 0.0 }
        let clamped = min(max(result, 0.0), 1.0)
        return clamped == 0.0 ? 0.0 : clamped
    }
}

public enum DriftwoodFrameInlayPreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed(String)
}

public protocol DriftwoodFrameInlayPreferencesStore: Sendable {
    func load() -> Result<DriftwoodFrameInlayPreferencesSnapshot, DriftwoodFrameInlayPreferencesError>
    func save(_ snapshot: DriftwoodFrameInlayPreferencesSnapshot) -> Result<Void, DriftwoodFrameInlayPreferencesError>
    func clear() -> Result<Void, DriftwoodFrameInlayPreferencesError>
}

public final class InMemoryDriftwoodFrameInlayPreferencesStore: DriftwoodFrameInlayPreferencesStore, @unchecked Sendable {
    private let lock = NSLock()
    private var stored: DriftwoodFrameInlayPreferencesSnapshot
    private var forcedSaveError: DriftwoodFrameInlayPreferencesError?
    private var forcedLoadError: DriftwoodFrameInlayPreferencesError?

    public init(initial: DriftwoodFrameInlayPreferencesSnapshot = .default) {
        self.stored = initial.validated()
    }

    public func setForcedSaveError(_ error: DriftwoodFrameInlayPreferencesError?) {
        lock.lock()
        defer { lock.unlock() }
        forcedSaveError = error
    }

    public func setForcedLoadError(_ error: DriftwoodFrameInlayPreferencesError?) {
        lock.lock()
        defer { lock.unlock() }
        forcedLoadError = error
    }

    public func load() -> Result<DriftwoodFrameInlayPreferencesSnapshot, DriftwoodFrameInlayPreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        if let forcedLoadError {
            return .failure(forcedLoadError)
        }
        return .success(stored)
    }

    public func save(_ snapshot: DriftwoodFrameInlayPreferencesSnapshot) -> Result<Void, DriftwoodFrameInlayPreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        if let forcedSaveError {
            return .failure(forcedSaveError)
        }
        stored = snapshot.validated()
        return .success(())
    }

    public func clear() -> Result<Void, DriftwoodFrameInlayPreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        stored = .default
        return .success(())
    }
}

public final class UserDefaultsDriftwoodFrameInlayPreferencesStore: DriftwoodFrameInlayPreferencesStore, @unchecked Sendable {
    public static let defaultStorageKey = "com.puzzlegame.driftwoodFrameInlayPreferences.v1"

    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = UserDefaultsDriftwoodFrameInlayPreferencesStore.defaultStorageKey
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() -> Result<DriftwoodFrameInlayPreferencesSnapshot, DriftwoodFrameInlayPreferencesError> {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return .success(.default)
        }
        do {
            let decoded = try decoder.decode(DriftwoodFrameInlayPreferencesSnapshot.self, from: data)
            return .success(decoded.validated())
        } catch {
            return .failure(.corruptedData)
        }
    }

    public func save(_ snapshot: DriftwoodFrameInlayPreferencesSnapshot) -> Result<Void, DriftwoodFrameInlayPreferencesError> {
        do {
            let data = try encoder.encode(snapshot.validated())
            userDefaults.set(data, forKey: storageKey)
            return .success(())
        } catch {
            return .failure(.saveFailed(error.localizedDescription))
        }
    }

    public func clear() -> Result<Void, DriftwoodFrameInlayPreferencesError> {
        userDefaults.removeObject(forKey: storageKey)
        return .success(())
    }
}

@MainActor
public final class DriftwoodFrameInlayPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: DriftwoodFrameInlayPreferencesSnapshot
    @Published public private(set) var error: DriftwoodFrameInlayPreferencesError?

    private let store: any DriftwoodFrameInlayPreferencesStore

    public init(store: any DriftwoodFrameInlayPreferencesStore = UserDefaultsDriftwoodFrameInlayPreferencesStore()) {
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

    public func setGrainPalette(_ palette: DriftwoodGrainPalette) {
        var next = snapshot
        next.grainPalette = palette
        apply(next)
    }

    public func setInlayWidthPoints(_ width: Double) {
        var next = snapshot
        next.inlayWidthPoints = DriftwoodFrameInlayBounds.clampInlayWidthPoints(width)
        apply(next)
    }

    public func setBevelSoftness(_ softness: Double) {
        var next = snapshot
        next.bevelSoftness = DriftwoodFrameInlayBounds.clampBevelSoftness(softness)
        apply(next)
    }

    public func setCornerBrassPinsEnabled(_ enabled: Bool) {
        var next = snapshot
        next.cornerBrassPinsEnabled = enabled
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

    private func apply(_ candidate: DriftwoodFrameInlayPreferencesSnapshot) {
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

public struct DriftwoodFrameInlayErrorBannerView: View {
    public let error: DriftwoodFrameInlayPreferencesError
    public let onDismiss: () -> Void

    public init(error: DriftwoodFrameInlayPreferencesError, onDismiss: @escaping () -> Void) {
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
            return "Saved driftwood frame inlay settings were corrupted and reset to defaults."
        case .saveFailed(let reason):
            return "Could not save driftwood frame inlay settings: \(reason)"
        }
    }
}

public struct DriftwoodFrameInlayCardView: View {
    @ObservedObject public var controller: DriftwoodFrameInlayPreferencesController

    public init(controller: DriftwoodFrameInlayPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Driftwood Frame Inlay")
                .font(.headline)

            if let error = controller.error {
                DriftwoodFrameInlayErrorBannerView(error: error) {
                    controller.dismissError()
                }
            }

            Picker(
                "Grain Palette",
                selection: Binding(
                    get: { controller.snapshot.grainPalette },
                    set: { controller.setGrainPalette($0) }
                )
            ) {
                ForEach(DriftwoodGrainPalette.allCases) { palette in
                    Text(palette.displayName).tag(palette)
                }
            }
            .pickerStyle(.segmented)

            VStack(alignment: .leading, spacing: 4) {
                Text("Inlay Width: \(Int(controller.snapshot.inlayWidthPoints.rounded())) pt")
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.inlayWidthPoints },
                        set: { controller.setInlayWidthPoints($0) }
                    ),
                    in: DriftwoodFrameInlayBounds.minInlayWidthPoints...DriftwoodFrameInlayBounds.maxInlayWidthPoints
                )
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("Bevel Softness: \(Int((controller.snapshot.bevelSoftness * 100).rounded()))%")
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.bevelSoftness },
                        set: { controller.setBevelSoftness($0) }
                    ),
                    in: DriftwoodFrameInlayBounds.minBevelSoftness...DriftwoodFrameInlayBounds.maxBevelSoftness
                )
            }

            Toggle(
                "Corner Brass Pins",
                isOn: Binding(
                    get: { controller.snapshot.cornerBrassPinsEnabled },
                    set: { controller.setCornerBrassPinsEnabled($0) }
                )
            )

            Button("Reset Frame Defaults") {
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
