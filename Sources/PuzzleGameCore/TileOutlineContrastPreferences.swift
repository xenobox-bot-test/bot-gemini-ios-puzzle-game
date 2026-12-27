import Foundation

public enum TileOutlineContrastBounds {
    public static let minStrokeWidthPoints: Double = 0.5
    public static let maxStrokeWidthPoints: Double = 4.0
    public static let defaultStrokeWidthPoints: Double = 1.5

    public static func isValidStrokeWidthPoints(_ value: Double) -> Bool {
        value.isFinite && value >= minStrokeWidthPoints && value <= maxStrokeWidthPoints
    }

    public static func clampStrokeWidthPoints(_ value: Double) -> Double {
        guard value.isFinite else {
            return defaultStrokeWidthPoints
        }
        return Swift.min(maxStrokeWidthPoints, Swift.max(minStrokeWidthPoints, value))
    }
}

public enum TileOutlineMode: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case auto
    case dark
    case light
    case adaptive

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .auto:
            return "Automatic"
        case .dark:
            return "Dark Border"
        case .light:
            return "Light Border"
        case .adaptive:
            return "Adaptive Contrast"
        }
    }
}

public struct TileOutlineContrastPreferencesSnapshot: Codable, Equatable, Sendable {
    public let isEnabled: Bool
    public let strokeWidthPoints: Double
    public let mode: TileOutlineMode
    public let lowValueTilesOnly: Bool

    public init(
        isEnabled: Bool = false,
        strokeWidthPoints: Double = TileOutlineContrastBounds.defaultStrokeWidthPoints,
        mode: TileOutlineMode = .auto,
        lowValueTilesOnly: Bool = false
    ) {
        self.isEnabled = isEnabled
        self.strokeWidthPoints = TileOutlineContrastBounds.clampStrokeWidthPoints(strokeWidthPoints)
        self.mode = mode
        self.lowValueTilesOnly = lowValueTilesOnly
    }

    private enum CodingKeys: String, CodingKey {
        case isEnabled
        case strokeWidthPoints
        case mode
        case lowValueTilesOnly
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let decodedWidth = try container.decode(Double.self, forKey: .strokeWidthPoints)
        guard TileOutlineContrastBounds.isValidStrokeWidthPoints(decodedWidth) else {
            throw DecodingError.dataCorruptedError(
                forKey: .strokeWidthPoints,
                in: container,
                debugDescription: "strokeWidthPoints must be finite and between 0.5 and 4.0"
            )
        }
        self.isEnabled = try container.decode(Bool.self, forKey: .isEnabled)
        self.strokeWidthPoints = decodedWidth
        self.mode = try container.decode(TileOutlineMode.self, forKey: .mode)
        self.lowValueTilesOnly = try container.decode(Bool.self, forKey: .lowValueTilesOnly)
    }

    public static let `default` = TileOutlineContrastPreferencesSnapshot()

    public func effectiveStrokeWidthPoints(forTileValue tileValue: Int) -> Double {
        guard isEnabled, tileValue > 0 else {
            return 0.0
        }
        if lowValueTilesOnly && tileValue > 64 {
            return 0.0
        }
        return strokeWidthPoints
    }
}

public enum TileOutlineContrastPreferencesError: Error, Equatable, Sendable {
    case loadFailed(String)
    case saveFailed(String)
    case corruptedData(String)

    public var message: String {
        switch self {
        case .loadFailed(let detail):
            return "Failed to load tile outline contrast preferences: \(detail)"
        case .saveFailed(let detail):
            return "Failed to save tile outline contrast preferences: \(detail)"
        case .corruptedData(let detail):
            return "Tile outline contrast preferences were corrupted: \(detail)"
        }
    }
}

public protocol TileOutlineContrastPreferencesStore: AnyObject {
    func load() throws -> TileOutlineContrastPreferencesSnapshot?
    func save(_ snapshot: TileOutlineContrastPreferencesSnapshot) throws
    func clear() throws
}

public final class InMemoryTileOutlineContrastPreferencesStore: TileOutlineContrastPreferencesStore {
    public private(set) var storedSnapshot: TileOutlineContrastPreferencesSnapshot?
    public private(set) var saveCallCount: Int = 0
    public private(set) var clearCallCount: Int = 0
    public var forcedLoadError: TileOutlineContrastPreferencesError?
    public var forcedSaveError: TileOutlineContrastPreferencesError?

    public init(initialSnapshot: TileOutlineContrastPreferencesSnapshot? = nil) {
        self.storedSnapshot = initialSnapshot
    }

    public func load() throws -> TileOutlineContrastPreferencesSnapshot? {
        if let forcedLoadError {
            throw forcedLoadError
        }
        return storedSnapshot
    }

    public func save(_ snapshot: TileOutlineContrastPreferencesSnapshot) throws {
        if let forcedSaveError {
            throw forcedSaveError
        }
        saveCallCount += 1
        storedSnapshot = snapshot
    }

    public func clear() throws {
        clearCallCount += 1
        storedSnapshot = nil
    }
}

public final class UserDefaultsTileOutlineContrastPreferencesStore: TileOutlineContrastPreferencesStore {
    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = "com.puzzlegame.tileOutlineContrastPreferences.v1"
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() throws -> TileOutlineContrastPreferencesSnapshot? {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return nil
        }
        do {
            return try decoder.decode(TileOutlineContrastPreferencesSnapshot.self, from: data)
        } catch {
            throw TileOutlineContrastPreferencesError.corruptedData(error.localizedDescription)
        }
    }

    public func save(_ snapshot: TileOutlineContrastPreferencesSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: storageKey)
        } catch {
            throw TileOutlineContrastPreferencesError.saveFailed(error.localizedDescription)
        }
    }

    public func clear() throws {
        userDefaults.removeObject(forKey: storageKey)
    }
}

@MainActor
public final class TileOutlineContrastPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: TileOutlineContrastPreferencesSnapshot
    @Published public private(set) var error: TileOutlineContrastPreferencesError?

    private let store: TileOutlineContrastPreferencesStore

    public init(store: TileOutlineContrastPreferencesStore) {
        self.store = store
        do {
            if let loaded = try store.load() {
                self.snapshot = loaded
                self.error = nil
            } else {
                self.snapshot = .default
                self.error = nil
            }
        } catch let prefError as TileOutlineContrastPreferencesError {
            self.snapshot = .default
            self.error = prefError
        } catch {
            self.snapshot = .default
            self.error = .loadFailed(error.localizedDescription)
        }
    }

    @discardableResult
    public func setEnabled(_ isEnabled: Bool) -> Bool {
        apply(
            TileOutlineContrastPreferencesSnapshot(
                isEnabled: isEnabled,
                strokeWidthPoints: snapshot.strokeWidthPoints,
                mode: snapshot.mode,
                lowValueTilesOnly: snapshot.lowValueTilesOnly
            )
        )
    }

    @discardableResult
    public func setStrokeWidthPoints(_ width: Double) -> Bool {
        apply(
            TileOutlineContrastPreferencesSnapshot(
                isEnabled: snapshot.isEnabled,
                strokeWidthPoints: width,
                mode: snapshot.mode,
                lowValueTilesOnly: snapshot.lowValueTilesOnly
            )
        )
    }

    @discardableResult
    public func setMode(_ mode: TileOutlineMode) -> Bool {
        apply(
            TileOutlineContrastPreferencesSnapshot(
                isEnabled: snapshot.isEnabled,
                strokeWidthPoints: snapshot.strokeWidthPoints,
                mode: mode,
                lowValueTilesOnly: snapshot.lowValueTilesOnly
            )
        )
    }

    @discardableResult
    public func setLowValueTilesOnly(_ lowOnly: Bool) -> Bool {
        apply(
            TileOutlineContrastPreferencesSnapshot(
                isEnabled: snapshot.isEnabled,
                strokeWidthPoints: snapshot.strokeWidthPoints,
                mode: snapshot.mode,
                lowValueTilesOnly: lowOnly
            )
        )
    }

    @discardableResult
    public func reset() -> Bool {
        do {
            try store.clear()
            snapshot = .default
            error = nil
            return true
        } catch let prefError as TileOutlineContrastPreferencesError {
            error = prefError
            return false
        } catch {
            self.error = .saveFailed(error.localizedDescription)
            return false
        }
    }

    public func clearError() {
        error = nil
    }

    private func apply(_ candidate: TileOutlineContrastPreferencesSnapshot) -> Bool {
        if candidate == snapshot {
            return true
        }
        do {
            try store.save(candidate)
            snapshot = candidate
            error = nil
            return true
        } catch let prefError as TileOutlineContrastPreferencesError {
            error = prefError
            return false
        } catch {
            self.error = .saveFailed(error.localizedDescription)
            return false
        }
    }
}

#if canImport(SwiftUI)
import SwiftUI

public struct TileOutlineContrastPreferencesErrorBannerView: View {
    public let error: TileOutlineContrastPreferencesError
    public let onReset: () -> Void

    public init(error: TileOutlineContrastPreferencesError, onReset: @escaping () -> Void) {
        self.error = error
        self.onReset = onReset
    }

    public var body: some View {
        HStack(alignment: .center, spacing: 12) {
            Text(error.message)
                .font(.footnote)
                .foregroundColor(.red)
            Spacer()
            Button("Reset", action: onReset)
                .font(.footnote.weight(.semibold))
        }
        .padding(10)
        .background(Color.red.opacity(0.08))
        .cornerRadius(8)
    }
}

public struct TileOutlineContrastPreferencesCardView: View {
    @ObservedObject private var controller: TileOutlineContrastPreferencesController

    public init(controller: TileOutlineContrastPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let error = controller.error {
                TileOutlineContrastPreferencesErrorBannerView(error: error) {
                    _ = controller.reset()
                }
            }
            Toggle(
                "High-Contrast Tile Outlines",
                isOn: Binding(
                    get: { controller.snapshot.isEnabled },
                    set: { _ = controller.setEnabled($0) }
                )
            )
            Picker(
                "Outline Style",
                selection: Binding(
                    get: { controller.snapshot.mode },
                    set: { _ = controller.setMode($0) }
                )
            ) {
                ForEach(TileOutlineMode.allCases) { mode in
                    Text(mode.displayName).tag(mode)
                }
            }
            .disabled(!controller.snapshot.isEnabled)
            VStack(alignment: .leading, spacing: 4) {
                Text(String(format: "Stroke Width: %.1f pt", controller.snapshot.strokeWidthPoints))
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.strokeWidthPoints },
                        set: { _ = controller.setStrokeWidthPoints($0) }
                    ),
                    in: TileOutlineContrastBounds.minStrokeWidthPoints...TileOutlineContrastBounds.maxStrokeWidthPoints,
                    step: 0.5
                )
            }
            .disabled(!controller.snapshot.isEnabled)
            Toggle(
                "Low-Value Tiles Only (Up to 64)",
                isOn: Binding(
                    get: { controller.snapshot.lowValueTilesOnly },
                    set: { _ = controller.setLowValueTilesOnly($0) }
                )
            )
            .disabled(!controller.snapshot.isEnabled)
        }
    }
}
#endif
