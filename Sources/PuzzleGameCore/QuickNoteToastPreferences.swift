import Foundation

public enum QuickNoteToastBounds {
    public static let minDurationMs: Int = 600
    public static let maxDurationMs: Int = 3500
    public static let defaultDurationMs: Int = 1600
    public static let minMaxVisibleCount: Int = 1
    public static let maxMaxVisibleCount: Int = 3
    public static let defaultMaxVisibleCount: Int = 2

    public static func isValidDurationMs(_ value: Int) -> Bool {
        value >= minDurationMs && value <= maxDurationMs
    }

    public static func clampDurationMs(_ value: Int) -> Int {
        Swift.min(maxDurationMs, Swift.max(minDurationMs, value))
    }

    public static func isValidMaxVisibleCount(_ value: Int) -> Bool {
        value >= minMaxVisibleCount && value <= maxMaxVisibleCount
    }

    public static func clampMaxVisibleCount(_ value: Int) -> Int {
        Swift.min(maxMaxVisibleCount, Swift.max(minMaxVisibleCount, value))
    }
}

public enum QuickNoteToastMode: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case off
    case minimal
    case standard

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .off:
            return "Off"
        case .minimal:
            return "Minimal"
        case .standard:
            return "Standard"
        }
    }
}

public enum QuickNoteToastPosition: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case top
    case aboveBoard
    case bottom

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .top:
            return "Top"
        case .aboveBoard:
            return "Above Board"
        case .bottom:
            return "Bottom"
        }
    }
}

public struct QuickNoteToastPreferencesSnapshot: Codable, Equatable, Sendable {
    public let mode: QuickNoteToastMode
    public let position: QuickNoteToastPosition
    public let durationMs: Int
    public let maxVisibleCount: Int
    public let stackVertically: Bool

    public init(
        mode: QuickNoteToastMode = .standard,
        position: QuickNoteToastPosition = .aboveBoard,
        durationMs: Int = QuickNoteToastBounds.defaultDurationMs,
        maxVisibleCount: Int = QuickNoteToastBounds.defaultMaxVisibleCount,
        stackVertically: Bool = true
    ) {
        self.mode = mode
        self.position = position
        self.durationMs = QuickNoteToastBounds.clampDurationMs(durationMs)
        self.maxVisibleCount = QuickNoteToastBounds.clampMaxVisibleCount(maxVisibleCount)
        self.stackVertically = stackVertically
    }

    public static let `default` = QuickNoteToastPreferencesSnapshot()

    public func visibleToastCount(pendingCount: Int) -> Int {
        guard mode != .off, pendingCount > 0 else {
            return 0
        }
        return Swift.min(pendingCount, maxVisibleCount)
    }

    public func validated() -> QuickNoteToastPreferencesSnapshot {
        QuickNoteToastPreferencesSnapshot(
            mode: mode,
            position: position,
            durationMs: durationMs,
            maxVisibleCount: maxVisibleCount,
            stackVertically: stackVertically
        )
    }

    private enum CodingKeys: String, CodingKey {
        case mode
        case position
        case durationMs
        case maxVisibleCount
        case stackVertically
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let mode = try container.decodeIfPresent(QuickNoteToastMode.self, forKey: .mode) ?? .standard
        let position = try container.decodeIfPresent(QuickNoteToastPosition.self, forKey: .position) ?? .aboveBoard
        let durationMs = try container.decodeIfPresent(Int.self, forKey: .durationMs)
            ?? QuickNoteToastBounds.defaultDurationMs
        let maxVisibleCount = try container.decodeIfPresent(Int.self, forKey: .maxVisibleCount)
            ?? QuickNoteToastBounds.defaultMaxVisibleCount
        let stackVertically = try container.decodeIfPresent(Bool.self, forKey: .stackVertically) ?? true

        guard QuickNoteToastBounds.isValidDurationMs(durationMs) else {
            throw DecodingError.dataCorruptedError(
                forKey: .durationMs,
                in: container,
                debugDescription: "durationMs out of bounds"
            )
        }
        guard QuickNoteToastBounds.isValidMaxVisibleCount(maxVisibleCount) else {
            throw DecodingError.dataCorruptedError(
                forKey: .maxVisibleCount,
                in: container,
                debugDescription: "maxVisibleCount out of bounds"
            )
        }

        self.init(
            mode: mode,
            position: position,
            durationMs: durationMs,
            maxVisibleCount: maxVisibleCount,
            stackVertically: stackVertically
        )
    }
}

public enum QuickNoteToastPreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed(String)

    public var userMessage: String {
        switch self {
        case .corruptedData:
            return "Saved toast notification settings could not be read."
        case .saveFailed(let detail):
            return "Could not save toast notification settings: \(detail)"
        }
    }
}

public protocol QuickNoteToastPreferencesStore: AnyObject {
    func load() -> Result<QuickNoteToastPreferencesSnapshot?, QuickNoteToastPreferencesError>
    func save(_ snapshot: QuickNoteToastPreferencesSnapshot) -> Result<Void, QuickNoteToastPreferencesError>
    func clear() -> Result<Void, QuickNoteToastPreferencesError>
}

public final class InMemoryQuickNoteToastPreferencesStore: QuickNoteToastPreferencesStore {
    public private(set) var stored: QuickNoteToastPreferencesSnapshot?
    public private(set) var saveCallCount: Int = 0
    public private(set) var clearCallCount: Int = 0
    public var nextLoadError: QuickNoteToastPreferencesError?
    public var nextSaveError: QuickNoteToastPreferencesError?
    public var nextClearError: QuickNoteToastPreferencesError?

    public init(initial: QuickNoteToastPreferencesSnapshot? = nil) {
        self.stored = initial
    }

    public func load() -> Result<QuickNoteToastPreferencesSnapshot?, QuickNoteToastPreferencesError> {
        if let error = nextLoadError {
            nextLoadError = nil
            return .failure(error)
        }
        return .success(stored?.validated())
    }

    public func save(_ snapshot: QuickNoteToastPreferencesSnapshot) -> Result<Void, QuickNoteToastPreferencesError> {
        saveCallCount += 1
        if let error = nextSaveError {
            nextSaveError = nil
            return .failure(error)
        }
        stored = snapshot.validated()
        return .success(())
    }

    public func clear() -> Result<Void, QuickNoteToastPreferencesError> {
        clearCallCount += 1
        if let error = nextClearError {
            nextClearError = nil
            return .failure(error)
        }
        stored = nil
        return .success(())
    }
}

public final class UserDefaultsQuickNoteToastPreferencesStore: QuickNoteToastPreferencesStore {
    public static let defaultStorageKey = "com.puzzlegame.quickNoteToastPreferences.v1"

    private let defaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        defaults: UserDefaults = .standard,
        storageKey: String = UserDefaultsQuickNoteToastPreferencesStore.defaultStorageKey
    ) {
        self.defaults = defaults
        self.storageKey = storageKey
    }

    public func load() -> Result<QuickNoteToastPreferencesSnapshot?, QuickNoteToastPreferencesError> {
        guard let data = defaults.data(forKey: storageKey) else {
            return .success(nil)
        }
        do {
            let decoded = try decoder.decode(QuickNoteToastPreferencesSnapshot.self, from: data)
            return .success(decoded.validated())
        } catch {
            return .failure(.corruptedData)
        }
    }

    public func save(_ snapshot: QuickNoteToastPreferencesSnapshot) -> Result<Void, QuickNoteToastPreferencesError> {
        do {
            let data = try encoder.encode(snapshot.validated())
            defaults.set(data, forKey: storageKey)
            return .success(())
        } catch {
            return .failure(.saveFailed(error.localizedDescription))
        }
    }

    public func clear() -> Result<Void, QuickNoteToastPreferencesError> {
        defaults.removeObject(forKey: storageKey)
        return .success(())
    }
}

@MainActor
public final class QuickNoteToastPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: QuickNoteToastPreferencesSnapshot
    @Published public private(set) var error: QuickNoteToastPreferencesError?

    private let store: QuickNoteToastPreferencesStore

    public init(store: QuickNoteToastPreferencesStore = InMemoryQuickNoteToastPreferencesStore()) {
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
    public func setMode(_ mode: QuickNoteToastMode) -> Bool {
        apply(
            QuickNoteToastPreferencesSnapshot(
                mode: mode,
                position: snapshot.position,
                durationMs: snapshot.durationMs,
                maxVisibleCount: snapshot.maxVisibleCount,
                stackVertically: snapshot.stackVertically
            )
        )
    }

    @discardableResult
    public func setPosition(_ position: QuickNoteToastPosition) -> Bool {
        apply(
            QuickNoteToastPreferencesSnapshot(
                mode: snapshot.mode,
                position: position,
                durationMs: snapshot.durationMs,
                maxVisibleCount: snapshot.maxVisibleCount,
                stackVertically: snapshot.stackVertically
            )
        )
    }

    @discardableResult
    public func setDurationMs(_ ms: Int) -> Bool {
        apply(
            QuickNoteToastPreferencesSnapshot(
                mode: snapshot.mode,
                position: snapshot.position,
                durationMs: ms,
                maxVisibleCount: snapshot.maxVisibleCount,
                stackVertically: snapshot.stackVertically
            )
        )
    }

    @discardableResult
    public func setMaxVisibleCount(_ count: Int) -> Bool {
        apply(
            QuickNoteToastPreferencesSnapshot(
                mode: snapshot.mode,
                position: snapshot.position,
                durationMs: snapshot.durationMs,
                maxVisibleCount: count,
                stackVertically: snapshot.stackVertically
            )
        )
    }

    @discardableResult
    public func setStackVertically(_ enabled: Bool) -> Bool {
        apply(
            QuickNoteToastPreferencesSnapshot(
                mode: snapshot.mode,
                position: snapshot.position,
                durationMs: snapshot.durationMs,
                maxVisibleCount: snapshot.maxVisibleCount,
                stackVertically: enabled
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

    private func apply(_ candidate: QuickNoteToastPreferencesSnapshot) -> Bool {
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

public struct QuickNoteToastPreferencesErrorBannerView: View {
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

public struct QuickNoteToastPreferencesCardView: View {
    @ObservedObject public var controller: QuickNoteToastPreferencesController

    public init(controller: QuickNoteToastPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let error = controller.error {
                QuickNoteToastPreferencesErrorBannerView(
                    message: error.userMessage,
                    onDismiss: { controller.dismissError() }
                )
            }
            Picker(
                "Toast Mode",
                selection: Binding(
                    get: { controller.snapshot.mode },
                    set: { _ = controller.setMode($0) }
                )
            ) {
                ForEach(QuickNoteToastMode.allCases) { option in
                    Text(option.displayName).tag(option)
                }
            }
            Picker(
                "Position",
                selection: Binding(
                    get: { controller.snapshot.position },
                    set: { _ = controller.setPosition($0) }
                )
            ) {
                ForEach(QuickNoteToastPosition.allCases) { option in
                    Text(option.displayName).tag(option)
                }
            }
            .disabled(controller.snapshot.mode == .off)
            Stepper(
                "Duration: \(controller.snapshot.durationMs)ms",
                value: Binding(
                    get: { controller.snapshot.durationMs },
                    set: { _ = controller.setDurationMs($0) }
                ),
                in: QuickNoteToastBounds.minDurationMs...QuickNoteToastBounds.maxDurationMs,
                step: 100
            )
            .disabled(controller.snapshot.mode == .off)
            Stepper(
                "Max Visible: \(controller.snapshot.maxVisibleCount)",
                value: Binding(
                    get: { controller.snapshot.maxVisibleCount },
                    set: { _ = controller.setMaxVisibleCount($0) }
                ),
                in: QuickNoteToastBounds.minMaxVisibleCount...QuickNoteToastBounds.maxMaxVisibleCount
            )
            .disabled(controller.snapshot.mode == .off)
            Toggle(
                "Stack Vertically",
                isOn: Binding(
                    get: { controller.snapshot.stackVertically },
                    set: { _ = controller.setStackVertically($0) }
                )
            )
            .disabled(controller.snapshot.mode == .off)
        }
    }
}
#endif
