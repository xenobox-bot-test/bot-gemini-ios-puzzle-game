import Foundation

public enum UndoPeekBounds {
    public static let minPeekDurationSeconds: Int = 1
    public static let maxPeekDurationSeconds: Int = 6
    public static let defaultPeekDurationSeconds: Int = 2
    public static let minOverlayOpacityPercent: Int = 20
    public static let maxOverlayOpacityPercent: Int = 90
    public static let defaultOverlayOpacityPercent: Int = 55

    public static func isValidPeekDurationSeconds(_ value: Int) -> Bool {
        value >= minPeekDurationSeconds && value <= maxPeekDurationSeconds
    }

    public static func clampPeekDurationSeconds(_ value: Int) -> Int {
        Swift.min(maxPeekDurationSeconds, Swift.max(minPeekDurationSeconds, value))
    }

    public static func isValidOverlayOpacityPercent(_ value: Int) -> Bool {
        value >= minOverlayOpacityPercent && value <= maxOverlayOpacityPercent
    }

    public static func clampOverlayOpacityPercent(_ value: Int) -> Int {
        Swift.min(maxOverlayOpacityPercent, Swift.max(minOverlayOpacityPercent, value))
    }
}

public enum UndoPeekMode: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case off
    case holdToPeek
    case previewBeforeConfirm

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .off:
            return "Off"
        case .holdToPeek:
            return "Hold to Peek"
        case .previewBeforeConfirm:
            return "Preview Before Confirm"
        }
    }
}

public struct UndoPeekPreferencesSnapshot: Codable, Equatable, Sendable {
    public let mode: UndoPeekMode
    public let peekDurationSeconds: Int
    public let overlayOpacityPercent: Int
    public let highlightChangedTiles: Bool
    public let showScoreDeltaBadge: Bool

    public init(
        mode: UndoPeekMode = .previewBeforeConfirm,
        peekDurationSeconds: Int = UndoPeekBounds.defaultPeekDurationSeconds,
        overlayOpacityPercent: Int = UndoPeekBounds.defaultOverlayOpacityPercent,
        highlightChangedTiles: Bool = true,
        showScoreDeltaBadge: Bool = true
    ) {
        self.mode = mode
        self.peekDurationSeconds = UndoPeekBounds.clampPeekDurationSeconds(peekDurationSeconds)
        self.overlayOpacityPercent = UndoPeekBounds.clampOverlayOpacityPercent(overlayOpacityPercent)
        self.highlightChangedTiles = highlightChangedTiles
        self.showScoreDeltaBadge = showScoreDeltaBadge
    }

    public static let `default` = UndoPeekPreferencesSnapshot()

    public func shouldShowPreview(canUndo: Bool, isHolding: Bool) -> Bool {
        guard canUndo else {
            return false
        }
        switch mode {
        case .off:
            return false
        case .holdToPeek:
            return isHolding
        case .previewBeforeConfirm:
            return true
        }
    }

    public func validated() -> UndoPeekPreferencesSnapshot {
        UndoPeekPreferencesSnapshot(
            mode: mode,
            peekDurationSeconds: peekDurationSeconds,
            overlayOpacityPercent: overlayOpacityPercent,
            highlightChangedTiles: highlightChangedTiles,
            showScoreDeltaBadge: showScoreDeltaBadge
        )
    }

    private enum CodingKeys: String, CodingKey {
        case mode
        case peekDurationSeconds
        case overlayOpacityPercent
        case highlightChangedTiles
        case showScoreDeltaBadge
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let mode = try container.decodeIfPresent(UndoPeekMode.self, forKey: .mode) ?? .previewBeforeConfirm
        let duration = try container.decodeIfPresent(Int.self, forKey: .peekDurationSeconds)
            ?? UndoPeekBounds.defaultPeekDurationSeconds
        let opacity = try container.decodeIfPresent(Int.self, forKey: .overlayOpacityPercent)
            ?? UndoPeekBounds.defaultOverlayOpacityPercent
        let highlight = try container.decodeIfPresent(Bool.self, forKey: .highlightChangedTiles) ?? true
        let showDelta = try container.decodeIfPresent(Bool.self, forKey: .showScoreDeltaBadge) ?? true

        guard UndoPeekBounds.isValidPeekDurationSeconds(duration) else {
            throw DecodingError.dataCorruptedError(
                forKey: .peekDurationSeconds,
                in: container,
                debugDescription: "peekDurationSeconds out of bounds"
            )
        }
        guard UndoPeekBounds.isValidOverlayOpacityPercent(opacity) else {
            throw DecodingError.dataCorruptedError(
                forKey: .overlayOpacityPercent,
                in: container,
                debugDescription: "overlayOpacityPercent out of bounds"
            )
        }

        self.init(
            mode: mode,
            peekDurationSeconds: duration,
            overlayOpacityPercent: opacity,
            highlightChangedTiles: highlight,
            showScoreDeltaBadge: showDelta
        )
    }
}

public enum UndoPeekPreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed(String)

    public var userMessage: String {
        switch self {
        case .corruptedData:
            return "Saved undo peek settings could not be read."
        case .saveFailed(let detail):
            return "Could not save undo peek settings: \(detail)"
        }
    }
}

public protocol UndoPeekPreferencesStore: AnyObject {
    func load() -> Result<UndoPeekPreferencesSnapshot?, UndoPeekPreferencesError>
    func save(_ snapshot: UndoPeekPreferencesSnapshot) -> Result<Void, UndoPeekPreferencesError>
    func clear() -> Result<Void, UndoPeekPreferencesError>
}

public final class InMemoryUndoPeekPreferencesStore: UndoPeekPreferencesStore {
    public private(set) var stored: UndoPeekPreferencesSnapshot?
    public private(set) var saveCallCount: Int = 0
    public private(set) var clearCallCount: Int = 0
    public var nextLoadError: UndoPeekPreferencesError?
    public var nextSaveError: UndoPeekPreferencesError?
    public var nextClearError: UndoPeekPreferencesError?

    public init(initial: UndoPeekPreferencesSnapshot? = nil) {
        self.stored = initial
    }

    public func load() -> Result<UndoPeekPreferencesSnapshot?, UndoPeekPreferencesError> {
        if let error = nextLoadError {
            nextLoadError = nil
            return .failure(error)
        }
        return .success(stored?.validated())
    }

    public func save(_ snapshot: UndoPeekPreferencesSnapshot) -> Result<Void, UndoPeekPreferencesError> {
        saveCallCount += 1
        if let error = nextSaveError {
            nextSaveError = nil
            return .failure(error)
        }
        stored = snapshot.validated()
        return .success(())
    }

    public func clear() -> Result<Void, UndoPeekPreferencesError> {
        clearCallCount += 1
        if let error = nextClearError {
            nextClearError = nil
            return .failure(error)
        }
        stored = nil
        return .success(())
    }
}

public final class UserDefaultsUndoPeekPreferencesStore: UndoPeekPreferencesStore {
    public static let defaultStorageKey = "com.puzzlegame.undoPeekPreferences.v1"

    private let defaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        defaults: UserDefaults = .standard,
        storageKey: String = UserDefaultsUndoPeekPreferencesStore.defaultStorageKey
    ) {
        self.defaults = defaults
        self.storageKey = storageKey
    }

    public func load() -> Result<UndoPeekPreferencesSnapshot?, UndoPeekPreferencesError> {
        guard let data = defaults.data(forKey: storageKey) else {
            return .success(nil)
        }
        do {
            let decoded = try decoder.decode(UndoPeekPreferencesSnapshot.self, from: data)
            return .success(decoded.validated())
        } catch {
            return .failure(.corruptedData)
        }
    }

    public func save(_ snapshot: UndoPeekPreferencesSnapshot) -> Result<Void, UndoPeekPreferencesError> {
        do {
            let data = try encoder.encode(snapshot.validated())
            defaults.set(data, forKey: storageKey)
            return .success(())
        } catch {
            return .failure(.saveFailed(error.localizedDescription))
        }
    }

    public func clear() -> Result<Void, UndoPeekPreferencesError> {
        defaults.removeObject(forKey: storageKey)
        return .success(())
    }
}

@MainActor
public final class UndoPeekPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: UndoPeekPreferencesSnapshot
    @Published public private(set) var error: UndoPeekPreferencesError?

    private let store: UndoPeekPreferencesStore

    public init(store: UndoPeekPreferencesStore = InMemoryUndoPeekPreferencesStore()) {
        self.store = store
        switch store.load() {
        case .success(let loaded):
            self.snapshot = loaded?.validated() ?? .default
            self.error = nil
        case .failure(let loadError):
            self.snapshot = .default
            self.error = loadError
        }
    }

    @discardableResult
    public func setMode(_ mode: UndoPeekMode) -> Bool {
        apply(
            UndoPeekPreferencesSnapshot(
                mode: mode,
                peekDurationSeconds: snapshot.peekDurationSeconds,
                overlayOpacityPercent: snapshot.overlayOpacityPercent,
                highlightChangedTiles: snapshot.highlightChangedTiles,
                showScoreDeltaBadge: snapshot.showScoreDeltaBadge
            )
        )
    }

    @discardableResult
    public func setPeekDurationSeconds(_ seconds: Int) -> Bool {
        apply(
            UndoPeekPreferencesSnapshot(
                mode: snapshot.mode,
                peekDurationSeconds: seconds,
                overlayOpacityPercent: snapshot.overlayOpacityPercent,
                highlightChangedTiles: snapshot.highlightChangedTiles,
                showScoreDeltaBadge: snapshot.showScoreDeltaBadge
            )
        )
    }

    @discardableResult
    public func setOverlayOpacityPercent(_ percent: Int) -> Bool {
        apply(
            UndoPeekPreferencesSnapshot(
                mode: snapshot.mode,
                peekDurationSeconds: snapshot.peekDurationSeconds,
                overlayOpacityPercent: percent,
                highlightChangedTiles: snapshot.highlightChangedTiles,
                showScoreDeltaBadge: snapshot.showScoreDeltaBadge
            )
        )
    }

    @discardableResult
    public func setHighlightChangedTiles(_ enabled: Bool) -> Bool {
        apply(
            UndoPeekPreferencesSnapshot(
                mode: snapshot.mode,
                peekDurationSeconds: snapshot.peekDurationSeconds,
                overlayOpacityPercent: snapshot.overlayOpacityPercent,
                highlightChangedTiles: enabled,
                showScoreDeltaBadge: snapshot.showScoreDeltaBadge
            )
        )
    }

    @discardableResult
    public func setShowScoreDeltaBadge(_ enabled: Bool) -> Bool {
        apply(
            UndoPeekPreferencesSnapshot(
                mode: snapshot.mode,
                peekDurationSeconds: snapshot.peekDurationSeconds,
                overlayOpacityPercent: snapshot.overlayOpacityPercent,
                highlightChangedTiles: snapshot.highlightChangedTiles,
                showScoreDeltaBadge: enabled
            )
        )
    }

    @discardableResult
    public func reset() -> Bool {
        switch store.clear() {
        case .success:
            snapshot = .default
            error = nil
            return true
        case .failure(let clearError):
            error = clearError
            return false
        }
    }

    public func dismissError() {
        error = nil
    }

    private func apply(_ candidate: UndoPeekPreferencesSnapshot) -> Bool {
        let validated = candidate.validated()
        if validated == snapshot {
            error = nil
            return true
        }
        switch store.save(validated) {
        case .success:
            snapshot = validated
            error = nil
            return true
        case .failure(let saveError):
            error = saveError
            return false
        }
    }
}

#if canImport(SwiftUI)
import SwiftUI

public struct UndoPeekPreferencesErrorBannerView: View {
    public let message: String
    public let onDismiss: () -> Void

    public init(message: String, onDismiss: @escaping () -> Void) {
        self.message = message
        self.onDismiss = onDismiss
    }

    public var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundColor(.orange)
            Text(message)
                .font(.footnote)
                .foregroundColor(.primary)
            Spacer()
            Button("Dismiss", action: onDismiss)
                .font(.footnote)
        }
        .padding(12)
        .background(Color.orange.opacity(0.12))
        .cornerRadius(10)
    }
}

public struct UndoPeekPreferencesCardView: View {
    @ObservedObject public var controller: UndoPeekPreferencesController

    public init(controller: UndoPeekPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let error = controller.error {
                UndoPeekPreferencesErrorBannerView(
                    message: error.userMessage,
                    onDismiss: { controller.dismissError() }
                )
            }
            Picker(
                "Undo Peek Mode",
                selection: Binding(
                    get: { controller.snapshot.mode },
                    set: { _ = controller.setMode($0) }
                )
            ) {
                ForEach(UndoPeekMode.allCases) { option in
                    Text(option.displayName).tag(option)
                }
            }
            Stepper(
                "Peek Duration: \(controller.snapshot.peekDurationSeconds)s",
                value: Binding(
                    get: { controller.snapshot.peekDurationSeconds },
                    set: { _ = controller.setPeekDurationSeconds($0) }
                ),
                in: UndoPeekBounds.minPeekDurationSeconds...UndoPeekBounds.maxPeekDurationSeconds
            )
            .disabled(controller.snapshot.mode == .off)
            Stepper(
                "Overlay Opacity: \(controller.snapshot.overlayOpacityPercent)%",
                value: Binding(
                    get: { controller.snapshot.overlayOpacityPercent },
                    set: { _ = controller.setOverlayOpacityPercent($0) }
                ),
                in: UndoPeekBounds.minOverlayOpacityPercent...UndoPeekBounds.maxOverlayOpacityPercent,
                step: 5
            )
            .disabled(controller.snapshot.mode == .off)
            Toggle(
                "Highlight Changed Tiles",
                isOn: Binding(
                    get: { controller.snapshot.highlightChangedTiles },
                    set: { _ = controller.setHighlightChangedTiles($0) }
                )
            )
            .disabled(controller.snapshot.mode == .off)
            Toggle(
                "Show Score Delta Badge",
                isOn: Binding(
                    get: { controller.snapshot.showScoreDeltaBadge },
                    set: { _ = controller.setShowScoreDeltaBadge($0) }
                )
            )
            .disabled(controller.snapshot.mode == .off)
        }
    }
}
#endif
