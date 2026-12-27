import Foundation

public enum MoveHistoryStripBounds {
    public static let minVisibleCount: Int = 3
    public static let maxVisibleCount: Int = 12
    public static let defaultVisibleCount: Int = 6

    public static let minOpacityPercent: Int = 30
    public static let maxOpacityPercent: Int = 100
    public static let defaultOpacityPercent: Int = 85

    public static func isValidVisibleCount(_ value: Int) -> Bool {
        value >= minVisibleCount && value <= maxVisibleCount
    }

    public static func clampVisibleCount(_ value: Int) -> Int {
        Swift.min(maxVisibleCount, Swift.max(minVisibleCount, value))
    }

    public static func isValidOpacityPercent(_ value: Int) -> Bool {
        value >= minOpacityPercent && value <= maxOpacityPercent
    }

    public static func clampOpacityPercent(_ value: Int) -> Int {
        Swift.min(maxOpacityPercent, Swift.max(minOpacityPercent, value))
    }
}

public enum MoveHistoryStripPlacement: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case top
    case bottom
    case hidden

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .top:
            return "Above Board"
        case .bottom:
            return "Below Board"
        case .hidden:
            return "Hidden"
        }
    }
}

public struct MoveHistoryStripPreferencesSnapshot: Codable, Equatable, Sendable {
    public let isEnabled: Bool
    public let placement: MoveHistoryStripPlacement
    public let visibleCount: Int
    public let opacityPercent: Int
    public let highlightMergeMoves: Bool

    public init(
        isEnabled: Bool = true,
        placement: MoveHistoryStripPlacement = .bottom,
        visibleCount: Int = MoveHistoryStripBounds.defaultVisibleCount,
        opacityPercent: Int = MoveHistoryStripBounds.defaultOpacityPercent,
        highlightMergeMoves: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.placement = placement
        self.visibleCount = MoveHistoryStripBounds.clampVisibleCount(visibleCount)
        self.opacityPercent = MoveHistoryStripBounds.clampOpacityPercent(opacityPercent)
        self.highlightMergeMoves = highlightMergeMoves
    }

    public static let `default` = MoveHistoryStripPreferencesSnapshot()

    public var isEffectivelyVisible: Bool {
        isEnabled && placement != .hidden
    }

    public func displayedMoveCount(totalMoves: Int) -> Int {
        guard isEnabled, placement != .hidden, totalMoves > 0 else {
            return 0
        }
        return Swift.min(visibleCount, totalMoves)
    }

    public func fadeOpacity(forAgeIndex ageIndex: Double) -> Double {
        guard isEnabled, placement != .hidden, ageIndex.isFinite, ageIndex >= 0 else {
            return 0
        }
        let maxCount = Double(visibleCount)
        let baseOpacity = Double(opacityPercent) / 100.0
        guard maxCount.isFinite, maxCount > 0, baseOpacity.isFinite, ageIndex < maxCount else {
            return 0
        }
        let decay = 1.0 - (ageIndex / maxCount) * 0.65
        let result = baseOpacity * decay
        guard result.isFinite else {
            return 0
        }
        return Swift.min(1.0, Swift.max(0.0, result))
    }

    public func validated() -> MoveHistoryStripPreferencesSnapshot {
        MoveHistoryStripPreferencesSnapshot(
            isEnabled: isEnabled,
            placement: placement,
            visibleCount: visibleCount,
            opacityPercent: opacityPercent,
            highlightMergeMoves: highlightMergeMoves
        )
    }

    private enum CodingKeys: String, CodingKey {
        case isEnabled
        case placement
        case visibleCount
        case opacityPercent
        case highlightMergeMoves
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let isEnabled = try container.decode(Bool.self, forKey: .isEnabled)
        let placement = try container.decode(MoveHistoryStripPlacement.self, forKey: .placement)
        let visibleCount = try container.decode(Int.self, forKey: .visibleCount)
        let opacityPercent = try container.decode(Int.self, forKey: .opacityPercent)
        let highlightMergeMoves = try container.decode(Bool.self, forKey: .highlightMergeMoves)

        guard MoveHistoryStripBounds.isValidVisibleCount(visibleCount) else {
            throw DecodingError.dataCorruptedError(
                forKey: .visibleCount,
                in: container,
                debugDescription: "visibleCount out of range"
            )
        }
        guard MoveHistoryStripBounds.isValidOpacityPercent(opacityPercent) else {
            throw DecodingError.dataCorruptedError(
                forKey: .opacityPercent,
                in: container,
                debugDescription: "opacityPercent out of range"
            )
        }

        self.isEnabled = isEnabled
        self.placement = placement
        self.visibleCount = visibleCount
        self.opacityPercent = opacityPercent
        self.highlightMergeMoves = highlightMergeMoves
    }
}

public enum MoveHistoryStripPreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed(String)

    public var displayMessage: String {
        switch self {
        case .corruptedData:
            return "Saved move history strip preferences are corrupted. Defaults were restored."
        case .saveFailed(let reason):
            return "Could not save move history strip preferences: \(reason)"
        }
    }
}

public protocol MoveHistoryStripPreferencesStore: AnyObject {
    func load() -> Result<MoveHistoryStripPreferencesSnapshot?, MoveHistoryStripPreferencesError>
    func save(_ snapshot: MoveHistoryStripPreferencesSnapshot) -> Result<Void, MoveHistoryStripPreferencesError>
    func clear() -> Result<Void, MoveHistoryStripPreferencesError>
}

public final class InMemoryMoveHistoryStripPreferencesStore: MoveHistoryStripPreferencesStore {
    private var stored: MoveHistoryStripPreferencesSnapshot?
    public var nextLoadError: MoveHistoryStripPreferencesError?
    public var nextSaveError: MoveHistoryStripPreferencesError?
    public var nextClearError: MoveHistoryStripPreferencesError?
    public private(set) var saveCount: Int = 0
    public private(set) var clearCount: Int = 0

    public init(initial: MoveHistoryStripPreferencesSnapshot? = nil) {
        self.stored = initial
    }

    public func load() -> Result<MoveHistoryStripPreferencesSnapshot?, MoveHistoryStripPreferencesError> {
        if let error = nextLoadError {
            nextLoadError = nil
            return .failure(error)
        }
        return .success(stored)
    }

    public func save(_ snapshot: MoveHistoryStripPreferencesSnapshot) -> Result<Void, MoveHistoryStripPreferencesError> {
        if let error = nextSaveError {
            nextSaveError = nil
            return .failure(error)
        }
        stored = snapshot.validated()
        saveCount += 1
        return .success(())
    }

    public func clear() -> Result<Void, MoveHistoryStripPreferencesError> {
        if let error = nextClearError {
            nextClearError = nil
            return .failure(error)
        }
        stored = nil
        clearCount += 1
        return .success(())
    }
}

public final class UserDefaultsMoveHistoryStripPreferencesStore: MoveHistoryStripPreferencesStore {
    public static let defaultStorageKey = "com.puzzlegame.moveHistoryStripPreferences.v1"

    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = UserDefaultsMoveHistoryStripPreferencesStore.defaultStorageKey
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() -> Result<MoveHistoryStripPreferencesSnapshot?, MoveHistoryStripPreferencesError> {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return .success(nil)
        }
        do {
            let decoded = try decoder.decode(MoveHistoryStripPreferencesSnapshot.self, from: data)
            return .success(decoded)
        } catch {
            return .failure(.corruptedData)
        }
    }

    public func save(_ snapshot: MoveHistoryStripPreferencesSnapshot) -> Result<Void, MoveHistoryStripPreferencesError> {
        do {
            let data = try encoder.encode(snapshot.validated())
            userDefaults.set(data, forKey: storageKey)
            return .success(())
        } catch {
            return .failure(.saveFailed(error.localizedDescription))
        }
    }

    public func clear() -> Result<Void, MoveHistoryStripPreferencesError> {
        userDefaults.removeObject(forKey: storageKey)
        return .success(())
    }
}

@MainActor
public final class MoveHistoryStripPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: MoveHistoryStripPreferencesSnapshot
    @Published public private(set) var error: MoveHistoryStripPreferencesError?

    private let store: MoveHistoryStripPreferencesStore

    public init(store: MoveHistoryStripPreferencesStore = UserDefaultsMoveHistoryStripPreferencesStore()) {
        self.store = store
        switch store.load() {
        case .success(let loaded):
            self.snapshot = loaded ?? .default
            self.error = nil
        case .failure(let loadError):
            self.snapshot = .default
            self.error = loadError
        }
    }

    @discardableResult
    public func setEnabled(_ value: Bool) -> Bool {
        let nextPlacement: MoveHistoryStripPlacement = (value && snapshot.placement == .hidden) ? .bottom : snapshot.placement
        return apply(MoveHistoryStripPreferencesSnapshot(
            isEnabled: value,
            placement: nextPlacement,
            visibleCount: snapshot.visibleCount,
            opacityPercent: snapshot.opacityPercent,
            highlightMergeMoves: snapshot.highlightMergeMoves
        ))
    }

    @discardableResult
    public func setPlacement(_ value: MoveHistoryStripPlacement) -> Bool {
        let nextEnabled: Bool = (value == .hidden) ? false : snapshot.isEnabled
        return apply(MoveHistoryStripPreferencesSnapshot(
            isEnabled: nextEnabled,
            placement: value,
            visibleCount: snapshot.visibleCount,
            opacityPercent: snapshot.opacityPercent,
            highlightMergeMoves: snapshot.highlightMergeMoves
        ))
    }

    @discardableResult
    public func setVisibleCount(_ value: Int) -> Bool {
        apply(MoveHistoryStripPreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            placement: snapshot.placement,
            visibleCount: value,
            opacityPercent: snapshot.opacityPercent,
            highlightMergeMoves: snapshot.highlightMergeMoves
        ))
    }

    @discardableResult
    public func setOpacityPercent(_ value: Int) -> Bool {
        apply(MoveHistoryStripPreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            placement: snapshot.placement,
            visibleCount: snapshot.visibleCount,
            opacityPercent: value,
            highlightMergeMoves: snapshot.highlightMergeMoves
        ))
    }

    @discardableResult
    public func setHighlightMergeMoves(_ value: Bool) -> Bool {
        apply(MoveHistoryStripPreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            placement: snapshot.placement,
            visibleCount: snapshot.visibleCount,
            opacityPercent: snapshot.opacityPercent,
            highlightMergeMoves: value
        ))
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

    private func apply(_ candidate: MoveHistoryStripPreferencesSnapshot) -> Bool {
        if candidate == snapshot {
            return true
        }
        switch store.save(candidate) {
        case .success:
            snapshot = candidate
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

public struct MoveHistoryStripPreferencesErrorBannerView: View {
    public let message: String
    public let onDismiss: () -> Void

    public init(message: String, onDismiss: @escaping () -> Void) {
        self.message = message
        self.onDismiss = onDismiss
    }

    public var body: some View {
        HStack(spacing: 12) {
            Text(message)
                .font(.footnote)
                .foregroundColor(.primary)
            Spacer()
            Button("Dismiss", action: onDismiss)
                .font(.footnote.weight(.semibold))
        }
        .padding(12)
        .background(Color.red.opacity(0.12))
        .cornerRadius(10)
    }
}

public struct MoveHistoryStripPreferencesCardView: View {
    @ObservedObject private var controller: MoveHistoryStripPreferencesController

    public init(controller: MoveHistoryStripPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Move History Strip")
                .font(.headline)

            if let error = controller.error {
                MoveHistoryStripPreferencesErrorBannerView(
                    message: error.displayMessage,
                    onDismiss: { controller.dismissError() }
                )
            }

            Toggle(
                "Show Move History Strip",
                isOn: Binding(
                    get: { controller.snapshot.isEnabled },
                    set: { controller.setEnabled($0) }
                )
            )

            Picker(
                "Placement",
                selection: Binding(
                    get: { controller.snapshot.placement },
                    set: { controller.setPlacement($0) }
                )
            ) {
                ForEach(MoveHistoryStripPlacement.allCases) { placement in
                    Text(placement.displayName).tag(placement)
                }
            }
            .disabled(!controller.snapshot.isEnabled)

            Stepper(
                value: Binding(
                    get: { controller.snapshot.visibleCount },
                    set: { controller.setVisibleCount($0) }
                ),
                in: MoveHistoryStripBounds.minVisibleCount...MoveHistoryStripBounds.maxVisibleCount
            ) {
                Text("Visible Moves: \(controller.snapshot.visibleCount)")
            }
            .disabled(!controller.snapshot.isEnabled || controller.snapshot.placement == .hidden)

            Stepper(
                value: Binding(
                    get: { controller.snapshot.opacityPercent },
                    set: { controller.setOpacityPercent($0) }
                ),
                in: MoveHistoryStripBounds.minOpacityPercent...MoveHistoryStripBounds.maxOpacityPercent,
                step: 5
            ) {
                Text("Opacity: \(controller.snapshot.opacityPercent)%")
            }
            .disabled(!controller.snapshot.isEnabled || controller.snapshot.placement == .hidden)

            Toggle(
                "Highlight Merge Moves",
                isOn: Binding(
                    get: { controller.snapshot.highlightMergeMoves },
                    set: { controller.setHighlightMergeMoves($0) }
                )
            )
            .disabled(!controller.snapshot.isEnabled || controller.snapshot.placement == .hidden)

            HStack {
                Spacer()
                Button("Reset Defaults") {
                    controller.reset()
                }
                .font(.subheadline)
            }
        }
        .padding(16)
        .background(Color.secondary.opacity(0.08))
        .cornerRadius(14)
    }
}
#endif
