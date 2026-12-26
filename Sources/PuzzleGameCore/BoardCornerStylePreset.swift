import Foundation

public enum BoardCornerStyleOption: String, Codable, Equatable, Sendable, CaseIterable {
    case sharp
    case soft
    case rounded
    case pillow

    public var displayName: String {
        switch self {
        case .sharp:
            return "Sharp"
        case .soft:
            return "Soft"
        case .rounded:
            return "Rounded"
        case .pillow:
            return "Pillow"
        }
    }

    public var cornerRadiusPoints: Double {
        switch self {
        case .sharp:
            return 0.0
        case .soft:
            return 8.0
        case .rounded:
            return 14.0
        case .pillow:
            return 22.0
        }
    }
}

public struct BoardCornerStylePresetSnapshot: Codable, Equatable, Sendable {
    public let style: BoardCornerStyleOption
    public let continuousCurve: Bool
    public let syncWithTileCorners: Bool

    public init(
        style: BoardCornerStyleOption = .rounded,
        continuousCurve: Bool = true,
        syncWithTileCorners: Bool = false
    ) {
        self.style = style
        self.continuousCurve = continuousCurve
        self.syncWithTileCorners = syncWithTileCorners
    }

    public var isRounded: Bool {
        style != .sharp
    }

    public var effectiveCornerRadiusPoints: Double {
        style.cornerRadiusPoints
    }

    public var statusLabel: String {
        guard isRounded else {
            return "Sharp"
        }
        var suffixes: [String] = []
        if continuousCurve {
            suffixes.append("smooth")
        }
        if syncWithTileCorners {
            suffixes.append("synced")
        }
        if suffixes.isEmpty {
            return style.displayName
        }
        return "\(style.displayName) (\(suffixes.joined(separator: ", ")))"
    }
}

public enum BoardCornerStylePresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Saved board corner style preset could not be read. Reset to defaults to continue."
        case .saveFailed:
            return "Could not save board corner style preset changes. Please try again."
        }
    }
}

public protocol BoardCornerStylePresetStore {
    func load() throws -> BoardCornerStylePresetSnapshot
    func save(_ snapshot: BoardCornerStylePresetSnapshot) throws
    func clear()
}

public final class InMemoryBoardCornerStylePresetStore: BoardCornerStylePresetStore {
    private var snapshot: BoardCornerStylePresetSnapshot

    public init(initialSnapshot: BoardCornerStylePresetSnapshot = BoardCornerStylePresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> BoardCornerStylePresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: BoardCornerStylePresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = BoardCornerStylePresetSnapshot()
    }
}

public final class UserDefaultsBoardCornerStylePresetStore: BoardCornerStylePresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.board_corner_style_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> BoardCornerStylePresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return BoardCornerStylePresetSnapshot()
        }
        do {
            return try decoder.decode(BoardCornerStylePresetSnapshot.self, from: data)
        } catch {
            throw BoardCornerStylePresetError.corruptedData
        }
    }

    public func save(_ snapshot: BoardCornerStylePresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw BoardCornerStylePresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class BoardCornerStylePresetController {
    private let store: BoardCornerStylePresetStore
    public private(set) var snapshot: BoardCornerStylePresetSnapshot
    public private(set) var lastError: BoardCornerStylePresetError?

    public init(store: BoardCornerStylePresetStore = InMemoryBoardCornerStylePresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as BoardCornerStylePresetError {
            self.snapshot = BoardCornerStylePresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = BoardCornerStylePresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectStyle(_ style: BoardCornerStyleOption) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.style != style else {
            return false
        }
        let next = BoardCornerStylePresetSnapshot(
            style: style,
            continuousCurve: snapshot.continuousCurve,
            syncWithTileCorners: snapshot.syncWithTileCorners
        )
        return persist(next)
    }

    @discardableResult
    public func setContinuousCurve(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isRounded else {
            return false
        }
        guard snapshot.continuousCurve != enabled else {
            return false
        }
        let next = BoardCornerStylePresetSnapshot(
            style: snapshot.style,
            continuousCurve: enabled,
            syncWithTileCorners: snapshot.syncWithTileCorners
        )
        return persist(next)
    }

    @discardableResult
    public func setSyncWithTileCorners(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isRounded else {
            return false
        }
        guard snapshot.syncWithTileCorners != enabled else {
            return false
        }
        let next = BoardCornerStylePresetSnapshot(
            style: snapshot.style,
            continuousCurve: snapshot.continuousCurve,
            syncWithTileCorners: enabled
        )
        return persist(next)
    }

    public func reset() {
        store.clear()
        snapshot = BoardCornerStylePresetSnapshot()
        lastError = nil
    }

    private func persist(_ next: BoardCornerStylePresetSnapshot) -> Bool {
        do {
            try store.save(next)
            snapshot = next
            lastError = nil
            return true
        } catch let error as BoardCornerStylePresetError {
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

public enum BoardCornerStylePresetVisualState: Equatable, Sendable {
    case squared
    case soft
    case plush
}

@available(macOS 11.0, iOS 14.0, *)
public struct BoardCornerStylePresetCardView: View {
    public let snapshot: BoardCornerStylePresetSnapshot
    public let onSelectStyle: ((BoardCornerStyleOption) -> Void)?
    public let onToggleContinuousCurve: (() -> Void)?
    public let onToggleSyncWithTileCorners: (() -> Void)?

    public init(
        snapshot: BoardCornerStylePresetSnapshot,
        onSelectStyle: ((BoardCornerStyleOption) -> Void)? = nil,
        onToggleContinuousCurve: (() -> Void)? = nil,
        onToggleSyncWithTileCorners: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectStyle = onSelectStyle
        self.onToggleContinuousCurve = onToggleContinuousCurve
        self.onToggleSyncWithTileCorners = onToggleSyncWithTileCorners
    }

    public var visualState: BoardCornerStylePresetVisualState {
        switch snapshot.style {
        case .sharp:
            return .squared
        case .soft, .rounded:
            return .soft
        case .pillow:
            return .plush
        }
    }

    public var smoothCurveButtonLabel: String {
        guard snapshot.isRounded else {
            return "Smooth Curve: Disabled"
        }
        return snapshot.continuousCurve ? "Smooth Curve: On" : "Smooth Curve: Off"
    }

    public var syncTilesButtonLabel: String {
        guard snapshot.isRounded else {
            return "Sync Tiles: Disabled"
        }
        return snapshot.syncWithTileCorners ? "Sync Tiles: On" : "Sync Tiles: Off"
    }

    public var accessibilitySummary: String {
        var parts = ["Board corner style: \(snapshot.statusLabel)"]
        guard snapshot.isRounded else {
            return parts[0]
        }
        if snapshot.continuousCurve {
            parts.append("Continuous smooth curve enabled")
        }
        if snapshot.syncWithTileCorners {
            parts.append("Synced with tile corners")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Board Corner Style")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(BoardCornerStyleOption.allCases, id: \.self) { style in
                    Button(action: { onSelectStyle?(style) }) {
                        Text(style.displayName)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 8) {
                Button(action: { onToggleContinuousCurve?() }) {
                    Text(smoothCurveButtonLabel)
                        .font(.caption)
                }
                .disabled(!snapshot.isRounded)
                Button(action: { onToggleSyncWithTileCorners?() }) {
                    Text(syncTilesButtonLabel)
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
public struct BoardCornerStylePresetErrorBannerView: View {
    public let error: BoardCornerStylePresetError
    public let onReset: (() -> Void)?

    public init(error: BoardCornerStylePresetError, onReset: (() -> Void)? = nil) {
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
