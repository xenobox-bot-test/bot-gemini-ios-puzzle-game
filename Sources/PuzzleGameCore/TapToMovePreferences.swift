import Foundation

public enum TapToMoveBounds {
    public static let minButtonSizeScale: Double = 0.8
    public static let maxButtonSizeScale: Double = 1.6
    public static let defaultButtonSizeScale: Double = 1.0

    public static func isValidButtonSizeScale(_ value: Double) -> Bool {
        value.isFinite && value >= minButtonSizeScale && value <= maxButtonSizeScale
    }

    public static func clampButtonSizeScale(_ value: Double) -> Double {
        guard value.isFinite else {
            return defaultButtonSizeScale
        }
        return Swift.min(maxButtonSizeScale, Swift.max(minButtonSizeScale, value))
    }
}

public enum TapToMoveLayout: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case edgeButtons
    case compassOverlay

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .edgeButtons:
            return "Edge Buttons"
        case .compassOverlay:
            return "Compass Overlay"
        }
    }
}

public struct TapToMovePreferencesSnapshot: Codable, Equatable, Sendable {
    public let isEnabled: Bool
    public let layout: TapToMoveLayout
    public let buttonSizeScale: Double
    public let requireDoubleTapConfirm: Bool

    public init(
        isEnabled: Bool = false,
        layout: TapToMoveLayout = .edgeButtons,
        buttonSizeScale: Double = TapToMoveBounds.defaultButtonSizeScale,
        requireDoubleTapConfirm: Bool = false
    ) {
        self.isEnabled = isEnabled
        self.layout = layout
        self.buttonSizeScale = TapToMoveBounds.clampButtonSizeScale(buttonSizeScale)
        self.requireDoubleTapConfirm = requireDoubleTapConfirm
    }

    private enum CodingKeys: String, CodingKey {
        case isEnabled
        case layout
        case buttonSizeScale
        case requireDoubleTapConfirm
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let decodedScale = try container.decode(Double.self, forKey: .buttonSizeScale)
        guard TapToMoveBounds.isValidButtonSizeScale(decodedScale) else {
            throw DecodingError.dataCorruptedError(
                forKey: .buttonSizeScale,
                in: container,
                debugDescription: "buttonSizeScale must be finite and between 0.8 and 1.6"
            )
        }
        self.isEnabled = try container.decode(Bool.self, forKey: .isEnabled)
        self.layout = try container.decode(TapToMoveLayout.self, forKey: .layout)
        self.buttonSizeScale = decodedScale
        self.requireDoubleTapConfirm = try container.decode(Bool.self, forKey: .requireDoubleTapConfirm)
    }

    public static let `default` = TapToMovePreferencesSnapshot()

    public func effectiveButtonSizePoints(basePoints: Double) -> Double {
        guard isEnabled, basePoints.isFinite, basePoints > 0 else {
            return 0
        }
        return basePoints * buttonSizeScale
    }
}

public enum TapToMovePreferencesError: Error, Equatable, Sendable {
    case loadFailed(String)
    case saveFailed(String)
    case corruptedData(String)

    public var message: String {
        switch self {
        case .loadFailed(let detail):
            return "Failed to load tap-to-move preferences: \(detail)"
        case .saveFailed(let detail):
            return "Failed to save tap-to-move preferences: \(detail)"
        case .corruptedData(let detail):
            return "Tap-to-move preferences were corrupted: \(detail)"
        }
    }
}

public protocol TapToMovePreferencesStore: AnyObject {
    func load() throws -> TapToMovePreferencesSnapshot?
    func save(_ snapshot: TapToMovePreferencesSnapshot) throws
    func clear() throws
}

public final class InMemoryTapToMovePreferencesStore: TapToMovePreferencesStore {
    public private(set) var storedSnapshot: TapToMovePreferencesSnapshot?
    public private(set) var saveCallCount: Int = 0
    public private(set) var clearCallCount: Int = 0
    public var forcedLoadError: TapToMovePreferencesError?
    public var forcedSaveError: TapToMovePreferencesError?

    public init(initialSnapshot: TapToMovePreferencesSnapshot? = nil) {
        self.storedSnapshot = initialSnapshot
    }

    public func load() throws -> TapToMovePreferencesSnapshot? {
        if let forcedLoadError {
            throw forcedLoadError
        }
        return storedSnapshot
    }

    public func save(_ snapshot: TapToMovePreferencesSnapshot) throws {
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

public final class UserDefaultsTapToMovePreferencesStore: TapToMovePreferencesStore {
    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = "com.puzzlegame.tapToMovePreferences.v1"
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() throws -> TapToMovePreferencesSnapshot? {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return nil
        }
        do {
            return try decoder.decode(TapToMovePreferencesSnapshot.self, from: data)
        } catch {
            throw TapToMovePreferencesError.corruptedData(error.localizedDescription)
        }
    }

    public func save(_ snapshot: TapToMovePreferencesSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: storageKey)
        } catch {
            throw TapToMovePreferencesError.saveFailed(error.localizedDescription)
        }
    }

    public func clear() throws {
        userDefaults.removeObject(forKey: storageKey)
    }
}

@MainActor
public final class TapToMovePreferencesController: ObservableObject {
    @Published public private(set) var snapshot: TapToMovePreferencesSnapshot
    @Published public private(set) var error: TapToMovePreferencesError?

    private let store: TapToMovePreferencesStore

    public init(store: TapToMovePreferencesStore) {
        self.store = store
        do {
            if let loaded = try store.load() {
                self.snapshot = loaded
                self.error = nil
            } else {
                self.snapshot = .default
                self.error = nil
            }
        } catch let prefError as TapToMovePreferencesError {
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
            TapToMovePreferencesSnapshot(
                isEnabled: isEnabled,
                layout: snapshot.layout,
                buttonSizeScale: snapshot.buttonSizeScale,
                requireDoubleTapConfirm: snapshot.requireDoubleTapConfirm
            )
        )
    }

    @discardableResult
    public func setLayout(_ layout: TapToMoveLayout) -> Bool {
        apply(
            TapToMovePreferencesSnapshot(
                isEnabled: snapshot.isEnabled,
                layout: layout,
                buttonSizeScale: snapshot.buttonSizeScale,
                requireDoubleTapConfirm: snapshot.requireDoubleTapConfirm
            )
        )
    }

    @discardableResult
    public func setButtonSizeScale(_ scale: Double) -> Bool {
        apply(
            TapToMovePreferencesSnapshot(
                isEnabled: snapshot.isEnabled,
                layout: snapshot.layout,
                buttonSizeScale: scale,
                requireDoubleTapConfirm: snapshot.requireDoubleTapConfirm
            )
        )
    }

    @discardableResult
    public func setRequireDoubleTapConfirm(_ require: Bool) -> Bool {
        apply(
            TapToMovePreferencesSnapshot(
                isEnabled: snapshot.isEnabled,
                layout: snapshot.layout,
                buttonSizeScale: snapshot.buttonSizeScale,
                requireDoubleTapConfirm: require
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
        } catch let prefError as TapToMovePreferencesError {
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

    private func apply(_ candidate: TapToMovePreferencesSnapshot) -> Bool {
        if candidate == snapshot {
            return true
        }
        do {
            try store.save(candidate)
            snapshot = candidate
            error = nil
            return true
        } catch let prefError as TapToMovePreferencesError {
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

public struct TapToMovePreferencesErrorBannerView: View {
    public let error: TapToMovePreferencesError
    public let onReset: () -> Void

    public init(error: TapToMovePreferencesError, onReset: @escaping () -> Void) {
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

public struct TapToMovePreferencesCardView: View {
    @ObservedObject private var controller: TapToMovePreferencesController

    public init(controller: TapToMovePreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let error = controller.error {
                TapToMovePreferencesErrorBannerView(error: error) {
                    _ = controller.reset()
                }
            }
            Toggle(
                "Tap-to-Move Controls",
                isOn: Binding(
                    get: { controller.snapshot.isEnabled },
                    set: { _ = controller.setEnabled($0) }
                )
            )
            Picker(
                "Control Layout",
                selection: Binding(
                    get: { controller.snapshot.layout },
                    set: { _ = controller.setLayout($0) }
                )
            ) {
                ForEach(TapToMoveLayout.allCases) { layout in
                    Text(layout.displayName).tag(layout)
                }
            }
            .disabled(!controller.snapshot.isEnabled)
            VStack(alignment: .leading, spacing: 4) {
                Text("Button Size: \(Int((controller.snapshot.buttonSizeScale * 100).rounded()))%")
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.buttonSizeScale },
                        set: { _ = controller.setButtonSizeScale($0) }
                    ),
                    in: TapToMoveBounds.minButtonSizeScale...TapToMoveBounds.maxButtonSizeScale,
                    step: 0.1
                )
            }
            .disabled(!controller.snapshot.isEnabled)
            Toggle(
                "Require Double-Tap Confirmation",
                isOn: Binding(
                    get: { controller.snapshot.requireDoubleTapConfirm },
                    set: { _ = controller.setRequireDoubleTapConfirm($0) }
                )
            )
            .disabled(!controller.snapshot.isEnabled)
        }
    }
}
#endif
