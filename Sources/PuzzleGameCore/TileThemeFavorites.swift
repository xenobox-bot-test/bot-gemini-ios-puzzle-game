import Foundation

public struct TileThemeFavoritesSnapshot: Codable, Equatable, Sendable {
    public static let maxFavorites: Int = 5

    public let favoriteThemeIDs: [String]
    public let pinnedThemeID: String?

    public init(
        favoriteThemeIDs: [String] = [],
        pinnedThemeID: String? = nil
    ) {
        var seen = Set<String>()
        var normalized: [String] = []
        for rawID in favoriteThemeIDs {
            let trimmed = rawID.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty, seen.insert(trimmed).inserted else {
                continue
            }
            normalized.append(trimmed)
            if normalized.count == Self.maxFavorites {
                break
            }
        }
        self.favoriteThemeIDs = normalized
        if let rawPinned = pinnedThemeID?.trimmingCharacters(in: .whitespacesAndNewlines),
           !rawPinned.isEmpty,
           normalized.contains(rawPinned) {
            self.pinnedThemeID = rawPinned
        } else {
            self.pinnedThemeID = nil
        }
    }

    public func isFavorite(_ themeID: String) -> Bool {
        let trimmed = themeID.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            return false
        }
        return favoriteThemeIDs.contains(trimmed)
    }

    public var countLabel: String {
        "\(favoriteThemeIDs.count)/\(Self.maxFavorites) favorites"
    }
}

public enum TileThemeFavoritesError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Tile theme favorites could not be loaded."
        case .saveFailed:
            return "Tile theme favorites could not be saved."
        }
    }
}

public protocol TileThemeFavoritesStore {
    func load() throws -> TileThemeFavoritesSnapshot
    func save(_ snapshot: TileThemeFavoritesSnapshot) throws
    func clear()
}

public final class InMemoryTileThemeFavoritesStore: TileThemeFavoritesStore {
    private var snapshot: TileThemeFavoritesSnapshot

    public init(initialSnapshot: TileThemeFavoritesSnapshot = TileThemeFavoritesSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> TileThemeFavoritesSnapshot {
        snapshot
    }

    public func save(_ snapshot: TileThemeFavoritesSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = TileThemeFavoritesSnapshot()
    }
}

public final class UserDefaultsTileThemeFavoritesStore: TileThemeFavoritesStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    private struct RawSnapshot: Decodable {
        let favoriteThemeIDs: [String]
        let pinnedThemeID: String?
    }

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.tile_theme_favorites.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> TileThemeFavoritesSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return TileThemeFavoritesSnapshot()
        }
        do {
            let raw = try decoder.decode(RawSnapshot.self, from: data)
            guard raw.favoriteThemeIDs.count <= TileThemeFavoritesSnapshot.maxFavorites else {
                throw TileThemeFavoritesError.corruptedData
            }
            var seen = Set<String>()
            for id in raw.favoriteThemeIDs {
                let trimmed = id.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !trimmed.isEmpty, seen.insert(trimmed).inserted else {
                    throw TileThemeFavoritesError.corruptedData
                }
            }
            if let pinned = raw.pinnedThemeID {
                let trimmedPinned = pinned.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !trimmedPinned.isEmpty, seen.contains(trimmedPinned) else {
                    throw TileThemeFavoritesError.corruptedData
                }
            }
            return TileThemeFavoritesSnapshot(
                favoriteThemeIDs: raw.favoriteThemeIDs,
                pinnedThemeID: raw.pinnedThemeID
            )
        } catch let error as TileThemeFavoritesError {
            throw error
        } catch {
            throw TileThemeFavoritesError.corruptedData
        }
    }

    public func save(_ snapshot: TileThemeFavoritesSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw TileThemeFavoritesError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class TileThemeFavoritesController {
    private let store: TileThemeFavoritesStore
    public private(set) var snapshot: TileThemeFavoritesSnapshot
    public private(set) var lastError: TileThemeFavoritesError?

    public init(store: TileThemeFavoritesStore = InMemoryTileThemeFavoritesStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as TileThemeFavoritesError {
            self.snapshot = TileThemeFavoritesSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = TileThemeFavoritesSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func toggleFavorite(_ themeID: String) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        let trimmed = themeID.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            return false
        }
        var updatedIDs = snapshot.favoriteThemeIDs
        var updatedPin = snapshot.pinnedThemeID
        if let index = updatedIDs.firstIndex(of: trimmed) {
            updatedIDs.remove(at: index)
            if updatedPin == trimmed {
                updatedPin = nil
            }
        } else {
            guard updatedIDs.count < TileThemeFavoritesSnapshot.maxFavorites else {
                return false
            }
            updatedIDs.append(trimmed)
        }
        let updated = TileThemeFavoritesSnapshot(
            favoriteThemeIDs: updatedIDs,
            pinnedThemeID: updatedPin
        )
        return persist(updated)
    }

    @discardableResult
    public func pinTheme(_ themeID: String) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        let trimmed = themeID.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty,
              snapshot.favoriteThemeIDs.contains(trimmed),
              snapshot.pinnedThemeID != trimmed else {
            return false
        }
        let updated = TileThemeFavoritesSnapshot(
            favoriteThemeIDs: snapshot.favoriteThemeIDs,
            pinnedThemeID: trimmed
        )
        return persist(updated)
    }

    @discardableResult
    public func clearPin() -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.pinnedThemeID != nil else {
            return false
        }
        let updated = TileThemeFavoritesSnapshot(
            favoriteThemeIDs: snapshot.favoriteThemeIDs,
            pinnedThemeID: nil
        )
        return persist(updated)
    }

    public func reset() {
        store.clear()
        snapshot = TileThemeFavoritesSnapshot()
        lastError = nil
    }

    private func persist(_ updated: TileThemeFavoritesSnapshot) -> Bool {
        do {
            try store.save(updated)
            snapshot = updated
            lastError = nil
            return true
        } catch let error as TileThemeFavoritesError {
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

public enum TileThemeFavoritesVisualState: String, Equatable, Sendable {
    case empty
    case populated
    case pinned
}

@available(macOS 11.0, iOS 14.0, *)
public struct TileThemeFavoritesCardView: View {
    public let snapshot: TileThemeFavoritesSnapshot
    public let onSelectTheme: ((String) -> Void)?

    public init(
        snapshot: TileThemeFavoritesSnapshot,
        onSelectTheme: ((String) -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectTheme = onSelectTheme
    }

    public var visualState: TileThemeFavoritesVisualState {
        if snapshot.pinnedThemeID != nil {
            return .pinned
        }
        return snapshot.favoriteThemeIDs.isEmpty ? .empty : .populated
    }

    public var accessibilitySummary: String {
        if let pinned = snapshot.pinnedThemeID {
            return "\(snapshot.favoriteThemeIDs.count) favorite themes. Pinned theme: \(pinned)."
        }
        if snapshot.favoriteThemeIDs.isEmpty {
            return "No favorite tile themes saved."
        }
        return "\(snapshot.favoriteThemeIDs.count) favorite tile themes saved."
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Image(systemName: snapshot.favoriteThemeIDs.isEmpty ? "star" : "star.fill")
                    .foregroundColor(snapshot.favoriteThemeIDs.isEmpty ? .secondary : .yellow)
                Text(snapshot.countLabel)
                    .font(.caption.weight(.semibold))
                Spacer()
                if let pinned = snapshot.pinnedThemeID {
                    Text("Pinned: \(pinned)")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }
            if !snapshot.favoriteThemeIDs.isEmpty {
                HStack(spacing: 6) {
                    ForEach(snapshot.favoriteThemeIDs, id: \.self) { themeID in
                        if let onSelectTheme {
                            Button(themeID) {
                                onSelectTheme(themeID)
                            }
                            .font(.caption2.weight(snapshot.pinnedThemeID == themeID ? .bold : .regular))
                        } else {
                            Text(themeID)
                                .font(.caption2)
                                .foregroundColor(.secondary)
                        }
                    }
                }
            }
        }
        .padding(10)
        .background(Color.secondary.opacity(0.08))
        .cornerRadius(10)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text(accessibilitySummary))
    }
}

@available(macOS 11.0, iOS 14.0, *)
public struct TileThemeFavoritesErrorBannerView: View {
    public let error: TileThemeFavoritesError
    public let onReset: (() -> Void)?

    public init(error: TileThemeFavoritesError, onReset: (() -> Void)? = nil) {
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
    }
}
#endif
