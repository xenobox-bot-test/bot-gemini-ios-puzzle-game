import Foundation

public enum SpawnIndicatorBounds {
    public static let minHighlightDurationMilliseconds: Int = 100
    public static let maxHighlightDurationMilliseconds: Int = 1500
    public static let defaultHighlightDurationMilliseconds: Int = 450

    public static func isValidHighlightDurationMilliseconds(_ value: Int) -> Bool {
        value >= minHighlightDurationMilliseconds && value <= maxHighlightDurationMilliseconds
    }

    public static func clampHighlightDurationMilliseconds(_ value: Int) -> Int {
        Swift.min(maxHighlightDurationMilliseconds, Swift.max(minHighlightDurationMilliseconds, value))
    }
}

public enum SpawnIndicatorStyle: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case none
    case subtleOutline
    case popBadge
    case pulseRing

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .none:
            return "None"
        case .subtleOutline:
            return "Subtle Outline"
        case .popBadge:
            return "Pop Badge"
        case .pulseRing:
            return "Pulse Ring"
        }
    }
}

public struct SpawnIndicatorPreferencesSnapshot: Codable, Equatable, Sendable {
    public let isEnabled: Bool
    public let style: SpawnIndicatorStyle
    public let highlightDurationMilliseconds: Int
    public let distinguishFourTile: Bool
    public let dimUntilSettled: Bool

    public init(
        isEnabled: Bool = true,
        style: SpawnIndicatorStyle = .popBadge,
        highlightDurationMilliseconds: Int = SpawnIndicatorBounds.defaultHighlightDurationMilliseconds,
        distinguishFourTile: Bool = true,
        dimUntilSettled: Bool = false
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.highlightDurationMilliseconds = SpawnIndicatorBounds.clampHighlightDurationMilliseconds(
            highlightDurationMilliseconds
        )
        self.distinguishFourTile = distinguishFourTile
        self.dimUntilSettled = dimUntilSettled
    }

    private enum CodingKeys: String, CodingKey {
        case isEnabled
        case style
        case highlightDurationMilliseconds
        case distinguishFourTile
        case dimUntilSettled
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let decodedDuration = try container.decode(Int.self, forKey: .highlightDurationMilliseconds)
        guard SpawnIndicatorBounds.isValidHighlightDurationMilliseconds(decodedDuration) else {
            throw DecodingError.dataCorruptedError(
                forKey: .highlightDurationMilliseconds,
                in: container,
                debugDescription: "highlightDurationMilliseconds must be between 100 and 1500"
            )
        }
        self.isEnabled = try container.decode(Bool.self, forKey: .isEnabled)
        self.style = try container.decode(SpawnIndicatorStyle.self, forKey: .style)
        self.highlightDurationMilliseconds = decodedDuration
        self.distinguishFourTile = try container.decode(Bool.self, forKey: .distinguishFourTile)
        self.dimUntilSettled = try container.decode(Bool.self, forKey: .dimUntilSettled)
    }

    public static let `default` = SpawnIndicatorPreferencesSnapshot()

    public func effectiveHighlightDurationMilliseconds(forTileValue tileValue: Int) -> Int {
        guard isEnabled, style != .none, tileValue > 0 else {
            return 0
        }
        if distinguishFourTile && tileValue >= 4 {
            return Int((Double(highlightDurationMilliseconds) * 1.25).rounded())
        }
        return highlightDurationMilliseconds
    }

    public func shouldUseAccentStyle(forTileValue tileValue: Int) -> Bool {
        isEnabled && style != .none && distinguishFourTile && tileValue >= 4
    }
}

public enum SpawnIndicatorPreferencesError: Error, Equatable, Sendable {
    case loadFailed(String)
    case saveFailed(String)
    case corruptedData(String)

    public var message: String {
        switch self {
        case .loadFailed(let detail):
            return "Failed to load spawn indicator preferences: \(detail)"
        case .saveFailed(let detail):
            return "Failed to save spawn indicator preferences: \(detail)"
        case .corruptedData(let detail):
            return "Spawn indicator preferences were corrupted: \(detail)"
        }
    }
}

public protocol SpawnIndicatorPreferencesStore: AnyObject {
    func load() throws -> SpawnIndicatorPreferencesSnapshot?
    func save(_ snapshot: SpawnIndicatorPreferencesSnapshot) throws
    func clear() throws
}

public final class InMemorySpawnIndicatorPreferencesStore: SpawnIndicatorPreferencesStore {
    public private(set) var storedSnapshot: SpawnIndicatorPreferencesSnapshot?
    public private(set) var saveCallCount: Int = 0
    public private(set) var clearCallCount: Int = 0
    public var forcedLoadError: SpawnIndicatorPreferencesError?
    public var forcedSaveError: SpawnIndicatorPreferencesError?

    public init(initialSnapshot: SpawnIndicatorPreferencesSnapshot? = nil) {
        self.storedSnapshot = initialSnapshot
    }

    public func load() throws -> SpawnIndicatorPreferencesSnapshot? {
        if let forcedLoadError {
            throw forcedLoadError
        }
        return storedSnapshot
    }

    public func save(_ snapshot: SpawnIndicatorPreferencesSnapshot) throws {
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

public final class UserDefaultsSpawnIndicatorPreferencesStore: SpawnIndicatorPreferencesStore {
    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = "com.puzzlegame.spawnIndicatorPreferences.v1"
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() throws -> SpawnIndicatorPreferencesSnapshot? {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return nil
        }
        do {
            return try decoder.decode(SpawnIndicatorPreferencesSnapshot.self, from: data)
        } catch {
            throw SpawnIndicatorPreferencesError.corruptedData(error.localizedDescription)
        }
    }

    public func save(_ snapshot: SpawnIndicatorPreferencesSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: storageKey)
        } catch {
            throw SpawnIndicatorPreferencesError.saveFailed(error.localizedDescription)
        }
    }

    public func clear() throws {
        userDefaults.removeObject(forKey: storageKey)
    }
}

@MainActor
public final class SpawnIndicatorPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: SpawnIndicatorPreferencesSnapshot
    @Published public private(set) var error: SpawnIndicatorPreferencesError?

    private let store: SpawnIndicatorPreferencesStore

    public init(store: SpawnIndicatorPreferencesStore) {
        self.store = store
        do {
            if let loaded = try store.load() {
                self.snapshot = loaded
                self.error = nil
            } else {
                self.snapshot = .default
                self.error = nil
            }
        } catch let prefError as SpawnIndicatorPreferencesError {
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
            SpawnIndicatorPreferencesSnapshot(
                isEnabled: isEnabled,
                style: snapshot.style,
                highlightDurationMilliseconds: snapshot.highlightDurationMilliseconds,
                distinguishFourTile: snapshot.distinguishFourTile,
                dimUntilSettled: snapshot.dimUntilSettled
            )
        )
    }

    @discardableResult
    public func setStyle(_ style: SpawnIndicatorStyle) -> Bool {
        apply(
            SpawnIndicatorPreferencesSnapshot(
                isEnabled: snapshot.isEnabled,
                style: style,
                highlightDurationMilliseconds: snapshot.highlightDurationMilliseconds,
                distinguishFourTile: snapshot.distinguishFourTile,
                dimUntilSettled: snapshot.dimUntilSettled
            )
        )
    }

    @discardableResult
    public func setHighlightDurationMilliseconds(_ milliseconds: Int) -> Bool {
        apply(
            SpawnIndicatorPreferencesSnapshot(
                isEnabled: snapshot.isEnabled,
                style: snapshot.style,
                highlightDurationMilliseconds: milliseconds,
                distinguishFourTile: snapshot.distinguishFourTile,
                dimUntilSettled: snapshot.dimUntilSettled
            )
        )
    }

    @discardableResult
    public func setDistinguishFourTile(_ distinguish: Bool) -> Bool {
        apply(
            SpawnIndicatorPreferencesSnapshot(
                isEnabled: snapshot.isEnabled,
                style: snapshot.style,
                highlightDurationMilliseconds: snapshot.highlightDurationMilliseconds,
                distinguishFourTile: distinguish,
                dimUntilSettled: snapshot.dimUntilSettled
            )
        )
    }

    @discardableResult
    public func setDimUntilSettled(_ dim: Bool) -> Bool {
        apply(
            SpawnIndicatorPreferencesSnapshot(
                isEnabled: snapshot.isEnabled,
                style: snapshot.style,
                highlightDurationMilliseconds: snapshot.highlightDurationMilliseconds,
                distinguishFourTile: snapshot.distinguishFourTile,
                dimUntilSettled: dim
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
        } catch let prefError as SpawnIndicatorPreferencesError {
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

    private func apply(_ candidate: SpawnIndicatorPreferencesSnapshot) -> Bool {
        if candidate == snapshot {
            return true
        }
        do {
            try store.save(candidate)
            snapshot = candidate
            error = nil
            return true
        } catch let prefError as SpawnIndicatorPreferencesError {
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

public struct SpawnIndicatorPreferencesErrorBannerView: View {
    public let error: SpawnIndicatorPreferencesError
    public let onReset: () -> Void

    public init(error: SpawnIndicatorPreferencesError, onReset: @escaping () -> Void) {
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

public struct SpawnIndicatorPreferencesCardView: View {
    @ObservedObject private var controller: SpawnIndicatorPreferencesController

    public init(controller: SpawnIndicatorPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let error = controller.error {
                SpawnIndicatorPreferencesErrorBannerView(error: error) {
                    _ = controller.reset()
                }
            }
            Toggle(
                "Highlight Newly Spawned Tiles",
                isOn: Binding(
                    get: { controller.snapshot.isEnabled },
                    set: { _ = controller.setEnabled($0) }
                )
            )
            Picker(
                "Indicator Style",
                selection: Binding(
                    get: { controller.snapshot.style },
                    set: { _ = controller.setStyle($0) }
                )
            ) {
                ForEach(SpawnIndicatorStyle.allCases) { style in
                    Text(style.displayName).tag(style)
                }
            }
            .disabled(!controller.snapshot.isEnabled)
            Stepper(
                "Highlight Duration: \(controller.snapshot.highlightDurationMilliseconds) ms",
                value: Binding(
                    get: { controller.snapshot.highlightDurationMilliseconds },
                    set: { _ = controller.setHighlightDurationMilliseconds($0) }
                ),
                in: SpawnIndicatorBounds.minHighlightDurationMilliseconds...SpawnIndicatorBounds.maxHighlightDurationMilliseconds,
                step: 50
            )
            .disabled(!controller.snapshot.isEnabled || controller.snapshot.style == .none)
            Toggle(
                "Emphasize 4-Tile Spawns",
                isOn: Binding(
                    get: { controller.snapshot.distinguishFourTile },
                    set: { _ = controller.setDistinguishFourTile($0) }
                )
            )
            .disabled(!controller.snapshot.isEnabled || controller.snapshot.style == .none)
            Toggle(
                "Dim Until Move Settles",
                isOn: Binding(
                    get: { controller.snapshot.dimUntilSettled },
                    set: { _ = controller.setDimUntilSettled($0) }
                )
            )
            .disabled(!controller.snapshot.isEnabled || controller.snapshot.style == .none)
        }
    }
}
#endif
