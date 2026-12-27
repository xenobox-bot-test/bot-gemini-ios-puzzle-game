import Foundation

public enum TilePalettePreset: String, Codable, CaseIterable, Equatable, Hashable, Sendable, Identifiable {
    case classic
    case oceanic
    case sunset
    case highContrast
    case monochrome

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .classic:
            return "Classic"
        case .oceanic:
            return "Oceanic"
        case .sunset:
            return "Sunset"
        case .highContrast:
            return "High Contrast"
        case .monochrome:
            return "Monochrome"
        }
    }

    public var accentHex: String {
        switch self {
        case .classic:
            return "#F59563"
        case .oceanic:
            return "#2B8AC6"
        case .sunset:
            return "#E86A4A"
        case .highContrast:
            return "#FFD400"
        case .monochrome:
            return "#4A4A4A"
        }
    }

    public var backgroundHex: String {
        switch self {
        case .classic:
            return "#BBADA0"
        case .oceanic:
            return "#1B3A4B"
        case .sunset:
            return "#3B2231"
        case .highContrast:
            return "#111111"
        case .monochrome:
            return "#D6D6D6"
        }
    }

    public var requiresUnlock: Bool {
        switch self {
        case .classic, .oceanic, .highContrast:
            return false
        case .sunset, .monochrome:
            return true
        }
    }

    public static var defaultUnlocked: Set<TilePalettePreset> {
        Set(allCases.filter { !$0.requiresUnlock })
    }
}

public struct TilePalettePresetCatalogSnapshot: Codable, Equatable, Sendable {
    public let selectedPreset: TilePalettePreset
    public let unlockedPresets: Set<TilePalettePreset>
    public let favoritePresetIDs: [String]

    public init(
        selectedPreset: TilePalettePreset = .classic,
        unlockedPresets: Set<TilePalettePreset> = TilePalettePreset.defaultUnlocked,
        favoritePresetIDs: [String] = []
    ) {
        self.selectedPreset = selectedPreset
        self.unlockedPresets = unlockedPresets.union(TilePalettePreset.defaultUnlocked)
        self.favoritePresetIDs = favoritePresetIDs
    }

    public func isUnlocked(_ preset: TilePalettePreset) -> Bool {
        unlockedPresets.contains(preset)
    }

    public func isFavorite(_ preset: TilePalettePreset) -> Bool {
        favoritePresetIDs.contains(preset.rawValue)
    }

    public var availablePresets: [TilePalettePreset] {
        TilePalettePreset.allCases.filter { unlockedPresets.contains($0) }
    }

    public var isCustomized: Bool {
        selectedPreset != .classic || !favoritePresetIDs.isEmpty || unlockedPresets.count > TilePalettePreset.defaultUnlocked.count
    }
}

public enum TilePalettePresetCatalogError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed
    case presetLocked
    case invalidPresetID

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Tile palette catalog could not be loaded."
        case .saveFailed:
            return "Tile palette catalog could not be saved."
        case .presetLocked:
            return "Unlock this palette preset before using it."
        case .invalidPresetID:
            return "Palette preset identifier is not valid."
        }
    }
}

public protocol TilePalettePresetCatalogStore: AnyObject {
    func load() throws -> TilePalettePresetCatalogSnapshot?
    func save(_ snapshot: TilePalettePresetCatalogSnapshot) throws
    func clear()
}

public final class InMemoryTilePalettePresetCatalogStore: TilePalettePresetCatalogStore {
    private var snapshot: TilePalettePresetCatalogSnapshot?

    public init(initialSnapshot: TilePalettePresetCatalogSnapshot? = nil) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> TilePalettePresetCatalogSnapshot? {
        snapshot
    }

    public func save(_ snapshot: TilePalettePresetCatalogSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = nil
    }
}

public final class UserDefaultsTilePalettePresetCatalogStore: TilePalettePresetCatalogStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.tile_palette_preset_catalog.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> TilePalettePresetCatalogSnapshot? {
        guard let data = userDefaults.data(forKey: key) else {
            return nil
        }
        do {
            let decoded = try decoder.decode(TilePalettePresetCatalogSnapshot.self, from: data)
            let validIDs = Set(TilePalettePreset.allCases.map(\.rawValue))
            let unlockedIDs = Set(decoded.unlockedPresets.map(\.rawValue))
            guard decoded.unlockedPresets.contains(decoded.selectedPreset),
                  Set(decoded.favoritePresetIDs).count == decoded.favoritePresetIDs.count,
                  decoded.favoritePresetIDs.allSatisfy({ validIDs.contains($0) && unlockedIDs.contains($0) }) else {
                throw TilePalettePresetCatalogError.corruptedData
            }
            return decoded
        } catch let error as TilePalettePresetCatalogError {
            throw error
        } catch {
            throw TilePalettePresetCatalogError.corruptedData
        }
    }

    public func save(_ snapshot: TilePalettePresetCatalogSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw TilePalettePresetCatalogError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class TilePalettePresetCatalogController {
    private let store: TilePalettePresetCatalogStore
    public private(set) var snapshot: TilePalettePresetCatalogSnapshot
    public private(set) var lastError: TilePalettePresetCatalogError?

    public init(store: TilePalettePresetCatalogStore = InMemoryTilePalettePresetCatalogStore()) {
        self.store = store
        do {
            self.snapshot = try store.load() ?? TilePalettePresetCatalogSnapshot()
            self.lastError = nil
        } catch let error as TilePalettePresetCatalogError {
            self.snapshot = TilePalettePresetCatalogSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = TilePalettePresetCatalogSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectPreset(_ preset: TilePalettePreset) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isUnlocked(preset) else {
            lastError = .presetLocked
            return false
        }
        guard preset != snapshot.selectedPreset else {
            return false
        }
        return persist(TilePalettePresetCatalogSnapshot(
            selectedPreset: preset,
            unlockedPresets: snapshot.unlockedPresets,
            favoritePresetIDs: snapshot.favoritePresetIDs
        ))
    }

    @discardableResult
    public func unlockPreset(_ preset: TilePalettePreset) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard !snapshot.isUnlocked(preset) else {
            return false
        }
        var updatedUnlocked = snapshot.unlockedPresets
        updatedUnlocked.insert(preset)
        return persist(TilePalettePresetCatalogSnapshot(
            selectedPreset: snapshot.selectedPreset,
            unlockedPresets: updatedUnlocked,
            favoritePresetIDs: snapshot.favoritePresetIDs
        ))
    }

    @discardableResult
    public func toggleFavorite(_ preset: TilePalettePreset) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isUnlocked(preset) else {
            lastError = .presetLocked
            return false
        }
        var updatedFavorites = snapshot.favoritePresetIDs
        if let index = updatedFavorites.firstIndex(of: preset.rawValue) {
            updatedFavorites.remove(at: index)
        } else {
            updatedFavorites.append(preset.rawValue)
        }
        return persist(TilePalettePresetCatalogSnapshot(
            selectedPreset: snapshot.selectedPreset,
            unlockedPresets: snapshot.unlockedPresets,
            favoritePresetIDs: updatedFavorites
        ))
    }

    public func reset() {
        store.clear()
        snapshot = TilePalettePresetCatalogSnapshot()
        lastError = nil
    }

    private func persist(_ updated: TilePalettePresetCatalogSnapshot) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard updated != snapshot else {
            return false
        }
        do {
            try store.save(updated)
            snapshot = updated
            lastError = nil
            return true
        } catch let error as TilePalettePresetCatalogError {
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

public enum TilePalettePresetCatalogVisualState: String, Equatable, Sendable {
    case defaultOnly
    case customized
}

@available(macOS 11.0, iOS 14.0, *)
public struct TilePalettePresetCatalogCardView: View {
    public let snapshot: TilePalettePresetCatalogSnapshot
    public let onSelectPreset: ((TilePalettePreset) -> Void)?

    public init(
        snapshot: TilePalettePresetCatalogSnapshot,
        onSelectPreset: ((TilePalettePreset) -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectPreset = onSelectPreset
    }

    public var visualState: TilePalettePresetCatalogVisualState {
        snapshot.isCustomized ? .customized : .defaultOnly
    }

    public var accessibilitySummary: String {
        "Active palette: \(snapshot.selectedPreset.displayName), \(snapshot.availablePresets.count) unlocked"
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Tile Palette Catalog")
                .font(.headline)
            Text("Selected: \(snapshot.selectedPreset.displayName) · Favorites: \(snapshot.favoritePresetIDs.count)")
                .font(.caption)
                .foregroundColor(.secondary)
            ForEach(TilePalettePreset.allCases) { preset in
                HStack {
                    Text(preset.displayName)
                        .font(.caption)
                    Spacer()
                    if snapshot.isUnlocked(preset), let onSelectPreset {
                        Button(snapshot.selectedPreset == preset ? "Selected" : "Use") {
                            onSelectPreset(preset)
                        }
                        .accessibilityLabel("Select \(preset.displayName) palette")
                    } else if !snapshot.isUnlocked(preset) {
                        Text("Locked")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                }
            }
        }
        .padding(12)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(accessibilitySummary)
    }
}

@available(macOS 11.0, iOS 14.0, *)
public struct TilePalettePresetCatalogErrorBannerView: View {
    public let error: TilePalettePresetCatalogError
    public let onReset: () -> Void

    public init(error: TilePalettePresetCatalogError, onReset: @escaping () -> Void) {
        self.error = error
        self.onReset = onReset
    }

    public var body: some View {
        HStack {
            Text(error.userFacingMessage)
                .font(.footnote)
            Spacer()
            Button("Reset", action: onReset)
                .accessibilityLabel("Reset tile palette catalog")
        }
        .padding(10)
    }
}
#endif
