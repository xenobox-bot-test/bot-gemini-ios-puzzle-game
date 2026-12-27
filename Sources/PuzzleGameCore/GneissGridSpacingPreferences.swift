import Foundation

public enum GneissSpacingPreset: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case tight
    case balanced
    case airy

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .tight:
            return "Tight"
        case .balanced:
            return "Balanced"
        case .airy:
            return "Airy"
        }
    }

    public var gapMultiplier: Double {
        switch self {
        case .tight:
            return 0.75
        case .balanced:
            return 1.00
        case .airy:
            return 1.35
        }
    }
}

public enum GneissGridSpacingBounds {
    public static let minCellGapPoints: Double = 0.0
    public static let maxCellGapPoints: Double = 16.0
    public static let defaultCellGapPoints: Double = 4.0

    public static let minBoardPaddingPoints: Double = 0.0
    public static let maxBoardPaddingPoints: Double = 32.0
    public static let defaultBoardPaddingPoints: Double = 12.0

    public static let defaultSpacingPreset: GneissSpacingPreset = .balanced
    public static let defaultAutoCompactEnabled: Bool = true

    public static let maxEffectiveGapPoints: Double = 24.0
    public static let maxEffectivePaddingPoints: Double = 48.0

    public static func isValidCellGapPoints(_ value: Double) -> Bool {
        value.isFinite && value >= minCellGapPoints && value <= maxCellGapPoints
    }

    public static func clampCellGapPoints(_ value: Double) -> Double {
        guard value.isFinite else { return defaultCellGapPoints }
        let clamped = min(max(value, minCellGapPoints), maxCellGapPoints)
        return clamped == 0.0 ? 0.0 : clamped
    }

    public static func isValidBoardPaddingPoints(_ value: Double) -> Bool {
        value.isFinite && value >= minBoardPaddingPoints && value <= maxBoardPaddingPoints
    }

    public static func clampBoardPaddingPoints(_ value: Double) -> Double {
        guard value.isFinite else { return defaultBoardPaddingPoints }
        let clamped = min(max(value, minBoardPaddingPoints), maxBoardPaddingPoints)
        return clamped == 0.0 ? 0.0 : clamped
    }
}

public struct GneissGridSpacingPreferencesSnapshot: Codable, Equatable, Sendable {
    public var spacingPreset: GneissSpacingPreset
    public var cellGapPoints: Double
    public var boardPaddingPoints: Double
    public var autoCompactEnabled: Bool

    public static let `default` = GneissGridSpacingPreferencesSnapshot(
        spacingPreset: GneissGridSpacingBounds.defaultSpacingPreset,
        cellGapPoints: GneissGridSpacingBounds.defaultCellGapPoints,
        boardPaddingPoints: GneissGridSpacingBounds.defaultBoardPaddingPoints,
        autoCompactEnabled: GneissGridSpacingBounds.defaultAutoCompactEnabled
    )

    public init(
        spacingPreset: GneissSpacingPreset = GneissGridSpacingBounds.defaultSpacingPreset,
        cellGapPoints: Double = GneissGridSpacingBounds.defaultCellGapPoints,
        boardPaddingPoints: Double = GneissGridSpacingBounds.defaultBoardPaddingPoints,
        autoCompactEnabled: Bool = GneissGridSpacingBounds.defaultAutoCompactEnabled
    ) {
        self.spacingPreset = spacingPreset
        self.cellGapPoints = GneissGridSpacingBounds.clampCellGapPoints(cellGapPoints)
        self.boardPaddingPoints = GneissGridSpacingBounds.clampBoardPaddingPoints(boardPaddingPoints)
        self.autoCompactEnabled = autoCompactEnabled
    }

    private enum CodingKeys: String, CodingKey {
        case spacingPreset
        case cellGapPoints
        case boardPaddingPoints
        case autoCompactEnabled
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let decodedPreset = try container.decode(GneissSpacingPreset.self, forKey: .spacingPreset)
        let decodedGap = try container.decode(Double.self, forKey: .cellGapPoints)
        let decodedPadding = try container.decode(Double.self, forKey: .boardPaddingPoints)
        let decodedCompact = try container.decode(Bool.self, forKey: .autoCompactEnabled)

        guard GneissGridSpacingBounds.isValidCellGapPoints(decodedGap) else {
            throw DecodingError.dataCorruptedError(
                forKey: .cellGapPoints,
                in: container,
                debugDescription: "cellGapPoints must be finite and within [0.0, 16.0]."
            )
        }
        guard GneissGridSpacingBounds.isValidBoardPaddingPoints(decodedPadding) else {
            throw DecodingError.dataCorruptedError(
                forKey: .boardPaddingPoints,
                in: container,
                debugDescription: "boardPaddingPoints must be finite and within [0.0, 32.0]."
            )
        }

        self.spacingPreset = decodedPreset
        self.cellGapPoints = decodedGap == 0.0 ? 0.0 : decodedGap
        self.boardPaddingPoints = decodedPadding == 0.0 ? 0.0 : decodedPadding
        self.autoCompactEnabled = decodedCompact
    }

    public func validated() -> GneissGridSpacingPreferencesSnapshot {
        GneissGridSpacingPreferencesSnapshot(
            spacingPreset: spacingPreset,
            cellGapPoints: cellGapPoints,
            boardPaddingPoints: boardPaddingPoints,
            autoCompactEnabled: autoCompactEnabled
        )
    }

    public func effectiveCellGapPoints(gridDimension: Int) -> Double {
        guard cellGapPoints.isFinite, cellGapPoints > 0.0 else { return 0.0 }
        let safeDimension = max(gridDimension, 1)
        let compactFactor = (autoCompactEnabled && safeDimension >= 8) ? 0.70 : 1.0
        let raw = cellGapPoints * spacingPreset.gapMultiplier * compactFactor
        guard raw.isFinite, raw > 0.0 else { return 0.0 }
        let clamped = min(raw, GneissGridSpacingBounds.maxEffectiveGapPoints)
        return clamped == 0.0 ? 0.0 : clamped
    }

    public func effectiveBoardPaddingPoints(viewportWidth: Double) -> Double {
        guard boardPaddingPoints.isFinite, boardPaddingPoints > 0.0 else { return 0.0 }
        let widthFactor: Double
        if viewportWidth == .infinity {
            widthFactor = 1.25
        } else if viewportWidth == -.infinity {
            widthFactor = 0.75
        } else if viewportWidth.isFinite {
            if viewportWidth < 360.0 {
                widthFactor = 0.75
            } else if viewportWidth > 768.0 {
                widthFactor = 1.25
            } else {
                widthFactor = 1.0
            }
        } else {
            widthFactor = 1.0
        }
        let raw = boardPaddingPoints * widthFactor
        guard raw.isFinite, raw > 0.0 else { return 0.0 }
        let clamped = min(raw, GneissGridSpacingBounds.maxEffectivePaddingPoints)
        return clamped == 0.0 ? 0.0 : clamped
    }
}

public enum GneissGridSpacingPreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed(String)
}

public protocol GneissGridSpacingPreferencesStore: Sendable {
    func load() -> Result<GneissGridSpacingPreferencesSnapshot, GneissGridSpacingPreferencesError>
    func save(_ snapshot: GneissGridSpacingPreferencesSnapshot) -> Result<Void, GneissGridSpacingPreferencesError>
    func clear() -> Result<Void, GneissGridSpacingPreferencesError>
}

public final class InMemoryGneissGridSpacingPreferencesStore: GneissGridSpacingPreferencesStore, @unchecked Sendable {
    private let lock = NSLock()
    private var stored: GneissGridSpacingPreferencesSnapshot
    private var forcedSaveError: GneissGridSpacingPreferencesError?
    private var forcedLoadError: GneissGridSpacingPreferencesError?

    public init(initial: GneissGridSpacingPreferencesSnapshot = .default) {
        self.stored = initial.validated()
    }

    public func setForcedSaveError(_ error: GneissGridSpacingPreferencesError?) {
        lock.lock()
        defer { lock.unlock() }
        forcedSaveError = error
    }

    public func setForcedLoadError(_ error: GneissGridSpacingPreferencesError?) {
        lock.lock()
        defer { lock.unlock() }
        forcedLoadError = error
    }

    public func load() -> Result<GneissGridSpacingPreferencesSnapshot, GneissGridSpacingPreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        if let forcedLoadError {
            return .failure(forcedLoadError)
        }
        return .success(stored)
    }

    public func save(_ snapshot: GneissGridSpacingPreferencesSnapshot) -> Result<Void, GneissGridSpacingPreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        if let forcedSaveError {
            return .failure(forcedSaveError)
        }
        stored = snapshot.validated()
        return .success(())
    }

    public func clear() -> Result<Void, GneissGridSpacingPreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        stored = .default
        return .success(())
    }
}

public final class UserDefaultsGneissGridSpacingPreferencesStore: GneissGridSpacingPreferencesStore, @unchecked Sendable {
    public static let defaultStorageKey = "com.puzzlegame.gneissGridSpacingPreferences.v1"

    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = UserDefaultsGneissGridSpacingPreferencesStore.defaultStorageKey
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() -> Result<GneissGridSpacingPreferencesSnapshot, GneissGridSpacingPreferencesError> {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return .success(.default)
        }
        do {
            let decoded = try decoder.decode(GneissGridSpacingPreferencesSnapshot.self, from: data)
            return .success(decoded.validated())
        } catch {
            return .failure(.corruptedData)
        }
    }

    public func save(_ snapshot: GneissGridSpacingPreferencesSnapshot) -> Result<Void, GneissGridSpacingPreferencesError> {
        do {
            let data = try encoder.encode(snapshot.validated())
            userDefaults.set(data, forKey: storageKey)
            return .success(())
        } catch {
            return .failure(.saveFailed(error.localizedDescription))
        }
    }

    public func clear() -> Result<Void, GneissGridSpacingPreferencesError> {
        userDefaults.removeObject(forKey: storageKey)
        return .success(())
    }
}

@MainActor
public final class GneissGridSpacingPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: GneissGridSpacingPreferencesSnapshot
    @Published public private(set) var error: GneissGridSpacingPreferencesError?

    private let store: any GneissGridSpacingPreferencesStore

    public init(store: any GneissGridSpacingPreferencesStore = UserDefaultsGneissGridSpacingPreferencesStore()) {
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

    public func setSpacingPreset(_ preset: GneissSpacingPreset) {
        var next = snapshot
        next.spacingPreset = preset
        apply(next)
    }

    public func setCellGapPoints(_ gap: Double) {
        var next = snapshot
        next.cellGapPoints = GneissGridSpacingBounds.clampCellGapPoints(gap)
        apply(next)
    }

    public func setBoardPaddingPoints(_ padding: Double) {
        var next = snapshot
        next.boardPaddingPoints = GneissGridSpacingBounds.clampBoardPaddingPoints(padding)
        apply(next)
    }

    public func setAutoCompactEnabled(_ enabled: Bool) {
        var next = snapshot
        next.autoCompactEnabled = enabled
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

    private func apply(_ candidate: GneissGridSpacingPreferencesSnapshot) {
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

public struct GneissGridSpacingErrorBannerView: View {
    public let error: GneissGridSpacingPreferencesError
    public let onDismiss: () -> Void

    public init(error: GneissGridSpacingPreferencesError, onDismiss: @escaping () -> Void) {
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
            return "Saved gneiss grid spacing settings were corrupted and reset to defaults."
        case .saveFailed(let reason):
            return "Could not save gneiss grid spacing settings: \(reason)"
        }
    }
}

public struct GneissGridSpacingCardView: View {
    @ObservedObject public var controller: GneissGridSpacingPreferencesController

    public init(controller: GneissGridSpacingPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Gneiss Grid Spacing")
                .font(.headline)

            if let error = controller.error {
                GneissGridSpacingErrorBannerView(error: error) {
                    controller.dismissError()
                }
            }

            Picker(
                "Spacing Preset",
                selection: Binding(
                    get: { controller.snapshot.spacingPreset },
                    set: { controller.setSpacingPreset($0) }
                )
            ) {
                ForEach(GneissSpacingPreset.allCases) { preset in
                    Text(preset.displayName).tag(preset)
                }
            }
            .pickerStyle(.segmented)

            VStack(alignment: .leading, spacing: 4) {
                Text("Cell Gap: \(String(format: "%.1fpt", controller.snapshot.cellGapPoints))")
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.cellGapPoints },
                        set: { controller.setCellGapPoints($0) }
                    ),
                    in: GneissGridSpacingBounds.minCellGapPoints...GneissGridSpacingBounds.maxCellGapPoints
                )
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("Board Padding: \(String(format: "%.1fpt", controller.snapshot.boardPaddingPoints))")
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.boardPaddingPoints },
                        set: { controller.setBoardPaddingPoints($0) }
                    ),
                    in: GneissGridSpacingBounds.minBoardPaddingPoints...GneissGridSpacingBounds.maxBoardPaddingPoints
                )
            }

            Toggle(
                "Auto-Compact Large Grids",
                isOn: Binding(
                    get: { controller.snapshot.autoCompactEnabled },
                    set: { controller.setAutoCompactEnabled($0) }
                )
            )

            Button("Reset Spacing Defaults") {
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
