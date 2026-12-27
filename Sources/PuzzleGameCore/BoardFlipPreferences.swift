import Foundation

public struct BoardFlipPreferencesSnapshot: Codable, Equatable, Sendable {
    public let mirrorHorizontally: Bool
    public let mirrorVertically: Bool
    public let applyToNewGamesOnly: Bool
    public let showMirroredBadge: Bool

    public init(
        mirrorHorizontally: Bool = false,
        mirrorVertically: Bool = false,
        applyToNewGamesOnly: Bool = false,
        showMirroredBadge: Bool = true
    ) {
        self.mirrorHorizontally = mirrorHorizontally
        self.mirrorVertically = mirrorVertically
        self.applyToNewGamesOnly = applyToNewGamesOnly
        self.showMirroredBadge = showMirroredBadge
    }

    public static let `default` = BoardFlipPreferencesSnapshot()

    public var isMirrored: Bool {
        mirrorHorizontally || mirrorVertically
    }

    public var shouldDisplayBadge: Bool {
        isMirrored && showMirroredBadge
    }

    public func mappedColumn(column: Int, gridSize: Int) -> Int {
        guard gridSize > 0, column >= 0, column < gridSize else {
            return column
        }
        return mirrorHorizontally ? (gridSize - 1 - column) : column
    }

    public func mappedRow(row: Int, gridSize: Int) -> Int {
        guard gridSize > 0, row >= 0, row < gridSize else {
            return row
        }
        return mirrorVertically ? (gridSize - 1 - row) : row
    }

    public func mappedDirection(_ direction: MoveDirection) -> MoveDirection {
        switch direction {
        case .left:
            return mirrorHorizontally ? .right : .left
        case .right:
            return mirrorHorizontally ? .left : .right
        case .up:
            return mirrorVertically ? .down : .up
        case .down:
            return mirrorVertically ? .up : .down
        }
    }
}

public enum BoardFlipPreferencesError: Error, Equatable, Sendable {
    case loadFailed(String)
    case saveFailed(String)
    case corruptedData(String)

    public var message: String {
        switch self {
        case .loadFailed(let detail):
            return "Failed to load board flip preferences: \(detail)"
        case .saveFailed(let detail):
            return "Failed to save board flip preferences: \(detail)"
        case .corruptedData(let detail):
            return "Board flip preferences were corrupted: \(detail)"
        }
    }
}

public protocol BoardFlipPreferencesStore: AnyObject {
    func load() throws -> BoardFlipPreferencesSnapshot?
    func save(_ snapshot: BoardFlipPreferencesSnapshot) throws
    func clear() throws
}

public final class InMemoryBoardFlipPreferencesStore: BoardFlipPreferencesStore {
    public private(set) var storedSnapshot: BoardFlipPreferencesSnapshot?
    public private(set) var saveCallCount: Int = 0
    public private(set) var clearCallCount: Int = 0
    public var forcedLoadError: BoardFlipPreferencesError?
    public var forcedSaveError: BoardFlipPreferencesError?

    public init(initialSnapshot: BoardFlipPreferencesSnapshot? = nil) {
        self.storedSnapshot = initialSnapshot
    }

    public func load() throws -> BoardFlipPreferencesSnapshot? {
        if let forcedLoadError {
            throw forcedLoadError
        }
        return storedSnapshot
    }

    public func save(_ snapshot: BoardFlipPreferencesSnapshot) throws {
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

public final class UserDefaultsBoardFlipPreferencesStore: BoardFlipPreferencesStore {
    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = "com.puzzlegame.boardFlipPreferences.v1"
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() throws -> BoardFlipPreferencesSnapshot? {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return nil
        }
        do {
            return try decoder.decode(BoardFlipPreferencesSnapshot.self, from: data)
        } catch {
            throw BoardFlipPreferencesError.corruptedData(error.localizedDescription)
        }
    }

    public func save(_ snapshot: BoardFlipPreferencesSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: storageKey)
        } catch {
            throw BoardFlipPreferencesError.saveFailed(error.localizedDescription)
        }
    }

    public func clear() throws {
        userDefaults.removeObject(forKey: storageKey)
    }
}

@MainActor
public final class BoardFlipPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: BoardFlipPreferencesSnapshot
    @Published public private(set) var error: BoardFlipPreferencesError?

    private let store: BoardFlipPreferencesStore

    public init(store: BoardFlipPreferencesStore) {
        self.store = store
        do {
            if let loaded = try store.load() {
                self.snapshot = loaded
                self.error = nil
            } else {
                self.snapshot = .default
                self.error = nil
            }
        } catch let prefError as BoardFlipPreferencesError {
            self.snapshot = .default
            self.error = prefError
        } catch {
            self.snapshot = .default
            self.error = .loadFailed(error.localizedDescription)
        }
    }

    @discardableResult
    public func setMirrorHorizontally(_ mirror: Bool) -> Bool {
        apply(
            BoardFlipPreferencesSnapshot(
                mirrorHorizontally: mirror,
                mirrorVertically: snapshot.mirrorVertically,
                applyToNewGamesOnly: snapshot.applyToNewGamesOnly,
                showMirroredBadge: snapshot.showMirroredBadge
            )
        )
    }

    @discardableResult
    public func setMirrorVertically(_ mirror: Bool) -> Bool {
        apply(
            BoardFlipPreferencesSnapshot(
                mirrorHorizontally: snapshot.mirrorHorizontally,
                mirrorVertically: mirror,
                applyToNewGamesOnly: snapshot.applyToNewGamesOnly,
                showMirroredBadge: snapshot.showMirroredBadge
            )
        )
    }

    @discardableResult
    public func setApplyToNewGamesOnly(_ newGamesOnly: Bool) -> Bool {
        apply(
            BoardFlipPreferencesSnapshot(
                mirrorHorizontally: snapshot.mirrorHorizontally,
                mirrorVertically: snapshot.mirrorVertically,
                applyToNewGamesOnly: newGamesOnly,
                showMirroredBadge: snapshot.showMirroredBadge
            )
        )
    }

    @discardableResult
    public func setShowMirroredBadge(_ show: Bool) -> Bool {
        apply(
            BoardFlipPreferencesSnapshot(
                mirrorHorizontally: snapshot.mirrorHorizontally,
                mirrorVertically: snapshot.mirrorVertically,
                applyToNewGamesOnly: snapshot.applyToNewGamesOnly,
                showMirroredBadge: show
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
        } catch let prefError as BoardFlipPreferencesError {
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

    private func apply(_ candidate: BoardFlipPreferencesSnapshot) -> Bool {
        if candidate == snapshot {
            return true
        }
        do {
            try store.save(candidate)
            snapshot = candidate
            error = nil
            return true
        } catch let prefError as BoardFlipPreferencesError {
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

public struct BoardFlipPreferencesErrorBannerView: View {
    public let error: BoardFlipPreferencesError
    public let onReset: () -> Void

    public init(error: BoardFlipPreferencesError, onReset: @escaping () -> Void) {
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

public struct BoardFlipPreferencesCardView: View {
    @ObservedObject private var controller: BoardFlipPreferencesController

    public init(controller: BoardFlipPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let error = controller.error {
                BoardFlipPreferencesErrorBannerView(error: error) {
                    _ = controller.reset()
                }
            }
            Toggle(
                "Mirror Board Horizontally",
                isOn: Binding(
                    get: { controller.snapshot.mirrorHorizontally },
                    set: { _ = controller.setMirrorHorizontally($0) }
                )
            )
            Toggle(
                "Mirror Board Vertically",
                isOn: Binding(
                    get: { controller.snapshot.mirrorVertically },
                    set: { _ = controller.setMirrorVertically($0) }
                )
            )
            Toggle(
                "Apply to New Games Only",
                isOn: Binding(
                    get: { controller.snapshot.applyToNewGamesOnly },
                    set: { _ = controller.setApplyToNewGamesOnly($0) }
                )
            )
            .disabled(!controller.snapshot.isMirrored)
            Toggle(
                "Show Mirrored Indicator Badge",
                isOn: Binding(
                    get: { controller.snapshot.showMirroredBadge },
                    set: { _ = controller.setShowMirroredBadge($0) }
                )
            )
            .disabled(!controller.snapshot.isMirrored)
        }
    }
}
#endif
