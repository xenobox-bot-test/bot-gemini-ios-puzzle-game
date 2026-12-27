import Foundation

public enum MalachiteBandStyle: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case emerald
    case viridian
    case deepForest

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .emerald:
            return "Emerald"
        case .viridian:
            return "Viridian"
        case .deepForest:
            return "Deep Forest"
        }
    }

    public var baseContrast: Double {
        switch self {
        case .emerald:
            return 0.76
        case .viridian:
            return 0.64
        case .deepForest:
            return 0.52
        }
    }
}

public enum MalachiteVeinOverlayBounds {
    public static let minVeinOpacity: Double = 0.0
    public static let maxVeinOpacity: Double = 1.0
    public static let defaultVeinOpacity: Double = 0.32

    public static let minBandScale: Double = 0.5
    public static let maxBandScale: Double = 2.5
    public static let defaultBandScale: Double = 1.2

    public static let defaultBandStyle: MalachiteBandStyle = .viridian
    public static let defaultShimmerEnabled: Bool = false

    public static let minTileSizePoints: Double = 24.0
    public static let maxTileSizePoints: Double = 240.0

    public static func isValidVeinOpacity(_ value: Double) -> Bool {
        value.isFinite && value >= minVeinOpacity && value <= maxVeinOpacity
    }

    public static func clampVeinOpacity(_ value: Double) -> Double {
        guard value.isFinite else { return defaultVeinOpacity }
        let clamped = min(max(value, minVeinOpacity), maxVeinOpacity)
        return clamped == 0.0 ? 0.0 : clamped
    }

    public static func isValidBandScale(_ value: Double) -> Bool {
        value.isFinite && value >= minBandScale && value <= maxBandScale
    }

    public static func clampBandScale(_ value: Double) -> Double {
        guard value.isFinite else { return defaultBandScale }
        let clamped = min(max(value, minBandScale), maxBandScale)
        return clamped == 0.0 ? 0.0 : clamped
    }
}

public struct MalachiteVeinOverlayPreferencesSnapshot: Codable, Equatable, Sendable {
    public var bandStyle: MalachiteBandStyle
    public var veinOpacity: Double
    public var bandScale: Double
    public var shimmerEnabled: Bool

    public static let `default` = MalachiteVeinOverlayPreferencesSnapshot(
        bandStyle: MalachiteVeinOverlayBounds.defaultBandStyle,
        veinOpacity: MalachiteVeinOverlayBounds.defaultVeinOpacity,
        bandScale: MalachiteVeinOverlayBounds.defaultBandScale,
        shimmerEnabled: MalachiteVeinOverlayBounds.defaultShimmerEnabled
    )

    public init(
        bandStyle: MalachiteBandStyle = MalachiteVeinOverlayBounds.defaultBandStyle,
        veinOpacity: Double = MalachiteVeinOverlayBounds.defaultVeinOpacity,
        bandScale: Double = MalachiteVeinOverlayBounds.defaultBandScale,
        shimmerEnabled: Bool = MalachiteVeinOverlayBounds.defaultShimmerEnabled
    ) {
        self.bandStyle = bandStyle
        self.veinOpacity = MalachiteVeinOverlayBounds.clampVeinOpacity(veinOpacity)
        self.bandScale = MalachiteVeinOverlayBounds.clampBandScale(bandScale)
        self.shimmerEnabled = shimmerEnabled
    }

    private enum CodingKeys: String, CodingKey {
        case bandStyle
        case veinOpacity
        case bandScale
        case shimmerEnabled
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let decodedStyle = try container.decode(MalachiteBandStyle.self, forKey: .bandStyle)
        let decodedOpacity = try container.decode(Double.self, forKey: .veinOpacity)
        let decodedScale = try container.decode(Double.self, forKey: .bandScale)
        let decodedShimmer = try container.decode(Bool.self, forKey: .shimmerEnabled)

        guard MalachiteVeinOverlayBounds.isValidVeinOpacity(decodedOpacity) else {
            throw DecodingError.dataCorruptedError(
                forKey: .veinOpacity,
                in: container,
                debugDescription: "veinOpacity must be finite and within [0.0, 1.0]."
            )
        }
        guard MalachiteVeinOverlayBounds.isValidBandScale(decodedScale) else {
            throw DecodingError.dataCorruptedError(
                forKey: .bandScale,
                in: container,
                debugDescription: "bandScale must be finite and within [0.5, 2.5]."
            )
        }

        self.bandStyle = decodedStyle
        self.veinOpacity = decodedOpacity == 0.0 ? 0.0 : decodedOpacity
        self.bandScale = decodedScale == 0.0 ? 0.0 : decodedScale
        self.shimmerEnabled = decodedShimmer
    }

    public func validated() -> MalachiteVeinOverlayPreferencesSnapshot {
        MalachiteVeinOverlayPreferencesSnapshot(
            bandStyle: bandStyle,
            veinOpacity: veinOpacity,
            bandScale: bandScale,
            shimmerEnabled: shimmerEnabled
        )
    }

    public func effectiveOverlayOpacity(elapsedSeconds: Double) -> Double {
        let base = veinOpacity * bandStyle.baseContrast
        guard base.isFinite else { return 0.0 }
        if !shimmerEnabled {
            let clamped = min(max(base, 0.0), 1.0)
            return clamped == 0.0 ? 0.0 : clamped
        }
        guard elapsedSeconds.isFinite, elapsedSeconds >= 0.0 else { return 0.0 }
        let wave = 0.8 + 0.2 * sin(elapsedSeconds * 1.4)
        let result = base * wave
        guard result.isFinite else { return 0.0 }
        let clamped = min(max(result, 0.0), 1.0)
        return clamped == 0.0 ? 0.0 : clamped
    }

    public func patternFrequency(tileSizePoints: Double) -> Double {
        guard tileSizePoints.isFinite, tileSizePoints > 0.0, bandScale.isFinite, bandScale > 0.0 else {
            return 0.0
        }
        let boundedSize = min(
            max(tileSizePoints, MalachiteVeinOverlayBounds.minTileSizePoints),
            MalachiteVeinOverlayBounds.maxTileSizePoints
        )
        let result = (boundedSize / 48.0) / bandScale
        guard result.isFinite, result >= 0.0 else { return 0.0 }
        return result == 0.0 ? 0.0 : result
    }
}

public enum MalachiteVeinOverlayPreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed(String)
}

public protocol MalachiteVeinOverlayPreferencesStore: Sendable {
    func load() -> Result<MalachiteVeinOverlayPreferencesSnapshot, MalachiteVeinOverlayPreferencesError>
    func save(_ snapshot: MalachiteVeinOverlayPreferencesSnapshot) -> Result<Void, MalachiteVeinOverlayPreferencesError>
    func clear() -> Result<Void, MalachiteVeinOverlayPreferencesError>
}

public final class InMemoryMalachiteVeinOverlayPreferencesStore: MalachiteVeinOverlayPreferencesStore, @unchecked Sendable {
    private let lock = NSLock()
    private var stored: MalachiteVeinOverlayPreferencesSnapshot
    private var forcedSaveError: MalachiteVeinOverlayPreferencesError?
    private var forcedLoadError: MalachiteVeinOverlayPreferencesError?

    public init(initial: MalachiteVeinOverlayPreferencesSnapshot = .default) {
        self.stored = initial.validated()
    }

    public func setForcedSaveError(_ error: MalachiteVeinOverlayPreferencesError?) {
        lock.lock()
        defer { lock.unlock() }
        forcedSaveError = error
    }

    public func setForcedLoadError(_ error: MalachiteVeinOverlayPreferencesError?) {
        lock.lock()
        defer { lock.unlock() }
        forcedLoadError = error
    }

    public func load() -> Result<MalachiteVeinOverlayPreferencesSnapshot, MalachiteVeinOverlayPreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        if let forcedLoadError {
            return .failure(forcedLoadError)
        }
        return .success(stored)
    }

    public func save(_ snapshot: MalachiteVeinOverlayPreferencesSnapshot) -> Result<Void, MalachiteVeinOverlayPreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        if let forcedSaveError {
            return .failure(forcedSaveError)
        }
        stored = snapshot.validated()
        return .success(())
    }

    public func clear() -> Result<Void, MalachiteVeinOverlayPreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        stored = .default
        return .success(())
    }
}

public final class UserDefaultsMalachiteVeinOverlayPreferencesStore: MalachiteVeinOverlayPreferencesStore, @unchecked Sendable {
    public static let defaultStorageKey = "com.puzzlegame.malachiteVeinOverlayPreferences.v1"

    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = UserDefaultsMalachiteVeinOverlayPreferencesStore.defaultStorageKey
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() -> Result<MalachiteVeinOverlayPreferencesSnapshot, MalachiteVeinOverlayPreferencesError> {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return .success(.default)
        }
        do {
            let decoded = try decoder.decode(MalachiteVeinOverlayPreferencesSnapshot.self, from: data)
            return .success(decoded.validated())
        } catch {
            return .failure(.corruptedData)
        }
    }

    public func save(_ snapshot: MalachiteVeinOverlayPreferencesSnapshot) -> Result<Void, MalachiteVeinOverlayPreferencesError> {
        do {
            let data = try encoder.encode(snapshot.validated())
            userDefaults.set(data, forKey: storageKey)
            return .success(())
        } catch {
            return .failure(.saveFailed(error.localizedDescription))
        }
    }

    public func clear() -> Result<Void, MalachiteVeinOverlayPreferencesError> {
        userDefaults.removeObject(forKey: storageKey)
        return .success(())
    }
}

@MainActor
public final class MalachiteVeinOverlayPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: MalachiteVeinOverlayPreferencesSnapshot
    @Published public private(set) var error: MalachiteVeinOverlayPreferencesError?

    private let store: any MalachiteVeinOverlayPreferencesStore

    public init(store: any MalachiteVeinOverlayPreferencesStore = UserDefaultsMalachiteVeinOverlayPreferencesStore()) {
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

    public func setBandStyle(_ style: MalachiteBandStyle) {
        var next = snapshot
        next.bandStyle = style
        apply(next)
    }

    public func setVeinOpacity(_ opacity: Double) {
        var next = snapshot
        next.veinOpacity = MalachiteVeinOverlayBounds.clampVeinOpacity(opacity)
        apply(next)
    }

    public func setBandScale(_ scale: Double) {
        var next = snapshot
        next.bandScale = MalachiteVeinOverlayBounds.clampBandScale(scale)
        apply(next)
    }

    public func setShimmerEnabled(_ enabled: Bool) {
        var next = snapshot
        next.shimmerEnabled = enabled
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

    private func apply(_ candidate: MalachiteVeinOverlayPreferencesSnapshot) {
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

public struct MalachiteVeinOverlayErrorBannerView: View {
    public let error: MalachiteVeinOverlayPreferencesError
    public let onDismiss: () -> Void

    public init(error: MalachiteVeinOverlayPreferencesError, onDismiss: @escaping () -> Void) {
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
            return "Saved malachite vein overlay settings were corrupted and reset to defaults."
        case .saveFailed(let reason):
            return "Could not save malachite vein overlay settings: \(reason)"
        }
    }
}

public struct MalachiteVeinOverlayCardView: View {
    @ObservedObject public var controller: MalachiteVeinOverlayPreferencesController

    public init(controller: MalachiteVeinOverlayPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Malachite Vein Overlay")
                .font(.headline)

            if let error = controller.error {
                MalachiteVeinOverlayErrorBannerView(error: error) {
                    controller.dismissError()
                }
            }

            Picker(
                "Band Style",
                selection: Binding(
                    get: { controller.snapshot.bandStyle },
                    set: { controller.setBandStyle($0) }
                )
            ) {
                ForEach(MalachiteBandStyle.allCases) { style in
                    Text(style.displayName).tag(style)
                }
            }
            .pickerStyle(.segmented)

            VStack(alignment: .leading, spacing: 4) {
                Text("Vein Opacity: \(Int((controller.snapshot.veinOpacity * 100).rounded()))%")
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.veinOpacity },
                        set: { controller.setVeinOpacity($0) }
                    ),
                    in: MalachiteVeinOverlayBounds.minVeinOpacity...MalachiteVeinOverlayBounds.maxVeinOpacity
                )
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("Band Scale: \(String(format: "%.2fx", controller.snapshot.bandScale))")
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.bandScale },
                        set: { controller.setBandScale($0) }
                    ),
                    in: MalachiteVeinOverlayBounds.minBandScale...MalachiteVeinOverlayBounds.maxBandScale
                )
            }

            Toggle(
                "Subtle Shimmer",
                isOn: Binding(
                    get: { controller.snapshot.shimmerEnabled },
                    set: { controller.setShimmerEnabled($0) }
                )
            )

            Button("Reset Overlay Defaults") {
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
