import Foundation

public struct BoardPresetFavorite: Codable, Equatable, Identifiable, Sendable {
    public let id: String
    public let name: String
    public let boardSize: Int
    public let focusPreset: FocusModePreset

    public init(
        id: String = UUID().uuidString,
        name: String,
        boardSize: Int,
        focusPreset: FocusModePreset = .standard
    ) {
        self.id = id
        self.name = name
        self.boardSize = max(2, boardSize)
        self.focusPreset = focusPreset
    }
}

public struct BoardPresetFavoritesSnapshot: Codable, Equatable, Sendable {
    public static let defaultMaxPresets = 4

    public let presets: [BoardPresetFavorite]
    public let maxPresets: Int

    public init(
        presets: [BoardPresetFavorite] = [],
        maxPresets: Int = BoardPresetFavoritesSnapshot.defaultMaxPresets
    ) {
        let clampedMax = max(1, maxPresets)
        self.maxPresets = clampedMax
        self.presets = Array(presets.prefix(clampedMax))
    }

    public var isFull: Bool {
        presets.count >= maxPresets
    }
}

public enum BoardPresetFavoritesError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed
    case emptyName
    case duplicateName
    case limitReached(maxPresets: Int)

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Saved board presets could not be loaded."
        case .saveFailed:
            return "Board preset changes could not be saved."
        case .emptyName:
            return "Enter a name for this board preset."
        case .duplicateName:
            return "A board preset with that name already exists."
        case .limitReached(let maxPresets):
            return "Board preset limit reached (\(maxPresets) max)."
        }
    }
}

public protocol BoardPresetFavoritesStore {
    func load() throws -> BoardPresetFavoritesSnapshot
    func save(_ snapshot: BoardPresetFavoritesSnapshot) throws
    func clear()
}

public final class InMemoryBoardPresetFavoritesStore: BoardPresetFavoritesStore {
    private var snapshot: BoardPresetFavoritesSnapshot

    public init(initialSnapshot: BoardPresetFavoritesSnapshot = BoardPresetFavoritesSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> BoardPresetFavoritesSnapshot {
        snapshot
    }

    public func save(_ snapshot: BoardPresetFavoritesSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = BoardPresetFavoritesSnapshot(maxPresets: snapshot.maxPresets)
    }
}

public final class UserDefaultsBoardPresetFavoritesStore: BoardPresetFavoritesStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.board_preset_favorites.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> BoardPresetFavoritesSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return BoardPresetFavoritesSnapshot()
        }
        do {
            return try decoder.decode(BoardPresetFavoritesSnapshot.self, from: data)
        } catch {
            throw BoardPresetFavoritesError.corruptedData
        }
    }

    public func save(_ snapshot: BoardPresetFavoritesSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw BoardPresetFavoritesError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class BoardPresetFavoritesController {
    private let store: BoardPresetFavoritesStore
    public private(set) var snapshot: BoardPresetFavoritesSnapshot
    public private(set) var lastError: BoardPresetFavoritesError?

    public init(store: BoardPresetFavoritesStore = InMemoryBoardPresetFavoritesStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as BoardPresetFavoritesError {
            self.snapshot = BoardPresetFavoritesSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = BoardPresetFavoritesSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func addPreset(name: String, boardSize: Int, focusPreset: FocusModePreset = .standard) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            lastError = .emptyName
            return false
        }
        if snapshot.presets.contains(where: { $0.name.caseInsensitiveCompare(trimmed) == .orderedSame }) {
            lastError = .duplicateName
            return false
        }
        guard !snapshot.isFull else {
            lastError = .limitReached(maxPresets: snapshot.maxPresets)
            return false
        }
        let preset = BoardPresetFavorite(name: trimmed, boardSize: boardSize, focusPreset: focusPreset)
        let updated = BoardPresetFavoritesSnapshot(
            presets: snapshot.presets + [preset],
            maxPresets: snapshot.maxPresets
        )
        return persist(updated)
    }

    @discardableResult
    public func removePreset(id: String) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        let remaining = snapshot.presets.filter { $0.id != id }
        guard remaining.count != snapshot.presets.count else {
            return false
        }
        let updated = BoardPresetFavoritesSnapshot(presets: remaining, maxPresets: snapshot.maxPresets)
        return persist(updated)
    }

    public func reset() {
        store.clear()
        snapshot = BoardPresetFavoritesSnapshot(maxPresets: snapshot.maxPresets)
        lastError = nil
    }

    private func persist(_ updated: BoardPresetFavoritesSnapshot) -> Bool {
        do {
            try store.save(updated)
            snapshot = updated
            lastError = nil
            return true
        } catch let error as BoardPresetFavoritesError {
            lastError = error
            return false
        } catch {
            lastError = .saveFailed
            return false
        }
    }
}

#if canImport(SwiftUI)
import SwiftUI

public enum BoardPresetFavoritesVisualState: String, Equatable, Sendable {
    case empty
    case populated
    case full
}

@available(macOS 11.0, iOS 14.0, *)
public struct BoardPresetFavoritesCardView: View {
    public let snapshot: BoardPresetFavoritesSnapshot
    public let onSelectPreset: ((BoardPresetFavorite) -> Void)?

    public init(snapshot: BoardPresetFavoritesSnapshot, onSelectPreset: ((BoardPresetFavorite) -> Void)? = nil) {
        self.snapshot = snapshot
        self.onSelectPreset = onSelectPreset
    }

    public var visualState: BoardPresetFavoritesVisualState {
        if snapshot.presets.isEmpty { return .empty }
        return snapshot.isFull ? .full : .populated
    }

    public var accessibilitySummary: String {
        switch visualState {
        case .empty:
            return "No favorite board presets saved"
        case .populated:
            let noun = snapshot.presets.count == 1 ? "preset" : "presets"
            return "\(snapshot.presets.count) favorite board \(noun) saved"
        case .full:
            return "Favorite board presets full, \(snapshot.presets.count) of \(snapshot.maxPresets) saved"
        }
    }

    public var accessibilityHintText: String {
        "Save your preferred board sizes and focus modes for quick starts."
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Label("Favorite Presets", systemImage: visualState == .full ? "heart.fill" : "heart")
                    .font(.caption.weight(.semibold))
                Spacer()
                Text("\(snapshot.presets.count)/\(snapshot.maxPresets)")
                    .font(.caption2.monospacedDigit())
                    .foregroundColor(.secondary)
            }
            if snapshot.presets.isEmpty {
                Text("No saved presets yet.")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            } else {
                ForEach(snapshot.presets) { preset in
                    HStack {
                        Text("\(preset.name) · \(preset.boardSize)x\(preset.boardSize) · \(preset.focusPreset.displayName)")
                            .font(.caption2)
                            .lineLimit(1)
                        Spacer()
                        if let onSelectPreset {
                            Button("Start") {
                                onSelectPreset(preset)
                            }
                            .font(.caption2.weight(.semibold))
                        }
                    }
                }
            }
        }
        .padding(12)
        .background(Color.secondary.opacity(0.08))
        .cornerRadius(10)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text(accessibilitySummary))
        .accessibilityHint(Text(accessibilityHintText))
    }
}

@available(macOS 11.0, iOS 14.0, *)
public struct BoardPresetFavoritesErrorBannerView: View {
    public let error: BoardPresetFavoritesError
    public let onReset: (() -> Void)?

    public init(error: BoardPresetFavoritesError, onReset: (() -> Void)? = nil) {
        self.error = error
        self.onReset = onReset
    }

    public var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundColor(.orange)
            Text(error.userFacingMessage)
                .font(.caption)
            Spacer()
            if let onReset {
                Button("Reset", action: onReset)
                    .font(.caption.weight(.semibold))
            }
        }
        .padding(10)
        .background(Color.orange.opacity(0.12))
        .cornerRadius(10)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text(error.userFacingMessage))
        .accessibilityHint(Text("Activate Reset to clear corrupted board presets."))
    }
}
#endif
