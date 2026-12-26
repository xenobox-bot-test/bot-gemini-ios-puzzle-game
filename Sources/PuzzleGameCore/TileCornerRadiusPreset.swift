import Foundation

public enum TileCornerRadiusOption: String, Codable, Equatable, Sendable, CaseIterable {
    case sharp
    case crisp
    case rounded
    case pill

    public var displayName: String {
        switch self {
        case .sharp:
            return "Sharp"
        case .crisp:
            return "Crisp"
        case .rounded:
            return "Rounded"
        case .pill:
            return "Pill"
        }
    }

    public var baseRadiusPoints: Double {
        switch self {
        case .sharp:
            return 0.0
        case .crisp:
            return 4.0
        case .rounded:
            return 10.0
        case .pill:
            return 22.0
        }
    }
}

public struct TileCornerRadiusPresetSnapshot: Codable, Equatable, Sendable {
    public let option: TileCornerRadiusOption
    public let scaleWithTileSize: Bool
    public let matchBoardCorner: Bool

    public init(
        option: TileCornerRadiusOption = .rounded,
        scaleWithTileSize: Bool = true,
        matchBoardCorner: Bool = false
    ) {
        self.option = option
        self.scaleWithTileSize = scaleWithTileSize
        self.matchBoardCorner = matchBoardCorner
    }

    public var isRounded: Bool {
        option != .sharp
    }

    public func effectiveRadiusPoints(forTileSidePoints sidePoints: Double) -> Double {
        guard isRounded, sidePoints.isFinite, sidePoints > 0.0 else {
            return 0.0
        }
        let maxAllowed = sidePoints * 0.5
        guard scaleWithTileSize else {
            return min(option.baseRadiusPoints, maxAllowed)
        }
        let scale = sidePoints / 72.0
        return min(option.baseRadiusPoints * scale, maxAllowed)
    }

    public var statusLabel: String {
        guard option != .sharp else {
            return "Sharp"
        }
        var flags: [String] = []
        if scaleWithTileSize {
            flags.append("scaled")
        }
        if matchBoardCorner {
            flags.append("board sync")
        }
        guard !flags.isEmpty else {
            return "\(option.displayName) (\(Int(option.baseRadiusPoints))pt)"
        }
        return "\(option.displayName) (\(flags.joined(separator: ", ")))"
    }
}

public enum TileCornerRadiusPresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Tile corner radius settings could not be loaded."
        case .saveFailed:
            return "Tile corner radius settings could not be saved."
        }
    }
}

public protocol TileCornerRadiusPresetStore {
    func load() throws -> TileCornerRadiusPresetSnapshot
    func save(_ snapshot: TileCornerRadiusPresetSnapshot) throws
    func clear()
}

public final class InMemoryTileCornerRadiusPresetStore: TileCornerRadiusPresetStore {
    private var snapshot: TileCornerRadiusPresetSnapshot

    public init(initialSnapshot: TileCornerRadiusPresetSnapshot = TileCornerRadiusPresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> TileCornerRadiusPresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: TileCornerRadiusPresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = TileCornerRadiusPresetSnapshot()
    }
}

public final class UserDefaultsTileCornerRadiusPresetStore: TileCornerRadiusPresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.tile_corner_radius_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> TileCornerRadiusPresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return TileCornerRadiusPresetSnapshot()
        }
        do {
            return try decoder.decode(TileCornerRadiusPresetSnapshot.self, from: data)
        } catch {
            throw TileCornerRadiusPresetError.corruptedData
        }
    }

    public func save(_ snapshot: TileCornerRadiusPresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw TileCornerRadiusPresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class TileCornerRadiusPresetController {
    private let store: TileCornerRadiusPresetStore
    public private(set) var snapshot: TileCornerRadiusPresetSnapshot
    public private(set) var lastError: TileCornerRadiusPresetError?

    public init(store: TileCornerRadiusPresetStore = InMemoryTileCornerRadiusPresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as TileCornerRadiusPresetError {
            self.snapshot = TileCornerRadiusPresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = TileCornerRadiusPresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectOption(_ option: TileCornerRadiusOption) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.option != option else {
            return false
        }
        return persist(TileCornerRadiusPresetSnapshot(
            option: option,
            scaleWithTileSize: snapshot.scaleWithTileSize,
            matchBoardCorner: snapshot.matchBoardCorner
        ))
    }

    @discardableResult
    public func setScaleWithTileSize(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isRounded else {
            return false
        }
        guard snapshot.scaleWithTileSize != enabled else {
            return false
        }
        return persist(TileCornerRadiusPresetSnapshot(
            option: snapshot.option,
            scaleWithTileSize: enabled,
            matchBoardCorner: snapshot.matchBoardCorner
        ))
    }

    @discardableResult
    public func setMatchBoardCorner(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isRounded else {
            return false
        }
        guard snapshot.matchBoardCorner != enabled else {
            return false
        }
        return persist(TileCornerRadiusPresetSnapshot(
            option: snapshot.option,
            scaleWithTileSize: snapshot.scaleWithTileSize,
            matchBoardCorner: enabled
        ))
    }

    public func reset() {
        store.clear()
        snapshot = TileCornerRadiusPresetSnapshot()
        lastError = nil
    }

    private func persist(_ updated: TileCornerRadiusPresetSnapshot) -> Bool {
        do {
            try store.save(updated)
            snapshot = updated
            lastError = nil
            return true
        } catch let error as TileCornerRadiusPresetError {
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

@available(macOS 11.0, iOS 14.0, *)
public enum TileCornerRadiusPresetVisualState: Equatable, Sendable {
    case sharp
    case softened
    case pill
}

@available(macOS 11.0, iOS 14.0, *)
public struct TileCornerRadiusPresetCardView: View {
    public let snapshot: TileCornerRadiusPresetSnapshot
    public let onSelectOption: ((TileCornerRadiusOption) -> Void)?
    public let onToggleScaleWithTileSize: (() -> Void)?
    public let onToggleMatchBoardCorner: (() -> Void)?

    public init(
        snapshot: TileCornerRadiusPresetSnapshot,
        onSelectOption: ((TileCornerRadiusOption) -> Void)? = nil,
        onToggleScaleWithTileSize: (() -> Void)? = nil,
        onToggleMatchBoardCorner: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectOption = onSelectOption
        self.onToggleScaleWithTileSize = onToggleScaleWithTileSize
        self.onToggleMatchBoardCorner = onToggleMatchBoardCorner
    }

    public var visualState: TileCornerRadiusPresetVisualState {
        switch snapshot.option {
        case .sharp:
            return .sharp
        case .crisp, .rounded:
            return .softened
        case .pill:
            return .pill
        }
    }

    public var scaleButtonLabel: String {
        guard snapshot.isRounded else {
            return "Scale: Disabled"
        }
        return snapshot.scaleWithTileSize ? "Scale: On" : "Scale: Off"
    }

    public var boardSyncButtonLabel: String {
        guard snapshot.isRounded else {
            return "Board Sync: Disabled"
        }
        return snapshot.matchBoardCorner ? "Board Sync: On" : "Board Sync: Off"
    }

    public var accessibilitySummary: String {
        var parts = ["Tile corner radius: \(snapshot.statusLabel)"]
        guard snapshot.option != .sharp else {
            return parts[0]
        }
        if snapshot.scaleWithTileSize {
            parts.append("Scaled with tile size")
        }
        if snapshot.matchBoardCorner {
            parts.append("Matched to board corner")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Tile Corner Radius")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(TileCornerRadiusOption.allCases, id: \.self) { option in
                    Button(action: { onSelectOption?(option) }) {
                        Text(option.displayName)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 8) {
                Button(action: { onToggleScaleWithTileSize?() }) {
                    Text(scaleButtonLabel)
                        .font(.caption)
                }
                .disabled(!snapshot.isRounded)
                Button(action: { onToggleMatchBoardCorner?() }) {
                    Text(boardSyncButtonLabel)
                        .font(.caption)
                }
                .disabled(!snapshot.isRounded)
            }
        }
        .padding(12)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilitySummary)
    }
}

@available(macOS 11.0, iOS 14.0, *)
public struct TileCornerRadiusPresetErrorBannerView: View {
    public let error: TileCornerRadiusPresetError
    public let onReset: (() -> Void)?

    public init(error: TileCornerRadiusPresetError, onReset: (() -> Void)? = nil) {
        self.error = error
        self.onReset = onReset
    }

    public var body: some View {
        HStack {
            Text(error.userFacingMessage)
                .font(.caption)
            Spacer()
            if let onReset {
                Button("Reset", action: onReset)
                    .font(.caption)
            }
        }
        .padding(8)
    }
}
#endif
