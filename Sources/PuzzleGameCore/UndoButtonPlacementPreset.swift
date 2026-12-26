import Foundation

public enum UndoButtonPlacementOption: String, Codable, Equatable, Sendable, CaseIterable {
    case headerTrailing
    case bottomLeading
    case bottomTrailing
    case hidden

    public var displayName: String {
        switch self {
        case .headerTrailing:
            return "Header Trailing"
        case .bottomLeading:
            return "Bottom Leading"
        case .bottomTrailing:
            return "Bottom Trailing"
        case .hidden:
            return "Hidden"
        }
    }

    public var isBottomToolbar: Bool {
        switch self {
        case .bottomLeading, .bottomTrailing:
            return true
        case .headerTrailing, .hidden:
            return false
        }
    }
}

public struct UndoButtonPlacementPresetSnapshot: Codable, Equatable, Sendable {
    public let placement: UndoButtonPlacementOption
    public let showRemainingCountBadge: Bool
    public let confirmInBottomBar: Bool

    public init(
        placement: UndoButtonPlacementOption = .headerTrailing,
        showRemainingCountBadge: Bool = true,
        confirmInBottomBar: Bool = false
    ) {
        self.placement = placement
        self.showRemainingCountBadge = showRemainingCountBadge
        self.confirmInBottomBar = confirmInBottomBar
    }

    public var isVisible: Bool {
        placement != .hidden
    }

    public var requiresConfirmation: Bool {
        confirmInBottomBar && placement.isBottomToolbar
    }

    public var statusLabel: String {
        guard isVisible else {
            return "Hidden"
        }
        var flags: [String] = []
        if showRemainingCountBadge {
            flags.append("badge")
        }
        if requiresConfirmation {
            flags.append("confirm")
        }
        guard !flags.isEmpty else {
            return placement.displayName
        }
        return "\(placement.displayName) (\(flags.joined(separator: ", ")))"
    }
}

public enum UndoButtonPlacementPresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Undo button placement settings could not be loaded."
        case .saveFailed:
            return "Undo button placement settings could not be saved."
        }
    }
}

public protocol UndoButtonPlacementPresetStore {
    func load() throws -> UndoButtonPlacementPresetSnapshot
    func save(_ snapshot: UndoButtonPlacementPresetSnapshot) throws
    func clear()
}

public final class InMemoryUndoButtonPlacementPresetStore: UndoButtonPlacementPresetStore {
    private var snapshot: UndoButtonPlacementPresetSnapshot

    public init(initialSnapshot: UndoButtonPlacementPresetSnapshot = UndoButtonPlacementPresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> UndoButtonPlacementPresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: UndoButtonPlacementPresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = UndoButtonPlacementPresetSnapshot()
    }
}

public final class UserDefaultsUndoButtonPlacementPresetStore: UndoButtonPlacementPresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.undo_button_placement_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> UndoButtonPlacementPresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return UndoButtonPlacementPresetSnapshot()
        }
        do {
            return try decoder.decode(UndoButtonPlacementPresetSnapshot.self, from: data)
        } catch {
            throw UndoButtonPlacementPresetError.corruptedData
        }
    }

    public func save(_ snapshot: UndoButtonPlacementPresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw UndoButtonPlacementPresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class UndoButtonPlacementPresetController {
    private let store: UndoButtonPlacementPresetStore
    public private(set) var snapshot: UndoButtonPlacementPresetSnapshot
    public private(set) var lastError: UndoButtonPlacementPresetError?

    public init(store: UndoButtonPlacementPresetStore = InMemoryUndoButtonPlacementPresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as UndoButtonPlacementPresetError {
            self.snapshot = UndoButtonPlacementPresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = UndoButtonPlacementPresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectPlacement(_ placement: UndoButtonPlacementOption) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.placement != placement else {
            return false
        }
        return persist(UndoButtonPlacementPresetSnapshot(
            placement: placement,
            showRemainingCountBadge: snapshot.showRemainingCountBadge,
            confirmInBottomBar: snapshot.confirmInBottomBar
        ))
    }

    @discardableResult
    public func setShowRemainingCountBadge(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isVisible else {
            return false
        }
        guard snapshot.showRemainingCountBadge != enabled else {
            return false
        }
        return persist(UndoButtonPlacementPresetSnapshot(
            placement: snapshot.placement,
            showRemainingCountBadge: enabled,
            confirmInBottomBar: snapshot.confirmInBottomBar
        ))
    }

    @discardableResult
    public func setConfirmInBottomBar(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isVisible else {
            return false
        }
        guard snapshot.confirmInBottomBar != enabled else {
            return false
        }
        return persist(UndoButtonPlacementPresetSnapshot(
            placement: snapshot.placement,
            showRemainingCountBadge: snapshot.showRemainingCountBadge,
            confirmInBottomBar: enabled
        ))
    }

    public func reset() {
        store.clear()
        snapshot = UndoButtonPlacementPresetSnapshot()
        lastError = nil
    }

    private func persist(_ updated: UndoButtonPlacementPresetSnapshot) -> Bool {
        do {
            try store.save(updated)
            snapshot = updated
            lastError = nil
            return true
        } catch let error as UndoButtonPlacementPresetError {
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
public enum UndoButtonPlacementPresetVisualState: Equatable, Sendable {
    case hidden
    case topBar
    case thumbZone
}

@available(macOS 11.0, iOS 14.0, *)
public struct UndoButtonPlacementPresetCardView: View {
    public let snapshot: UndoButtonPlacementPresetSnapshot
    public let onSelectPlacement: ((UndoButtonPlacementOption) -> Void)?
    public let onToggleShowRemainingCountBadge: (() -> Void)?
    public let onToggleConfirmInBottomBar: (() -> Void)?

    public init(
        snapshot: UndoButtonPlacementPresetSnapshot,
        onSelectPlacement: ((UndoButtonPlacementOption) -> Void)? = nil,
        onToggleShowRemainingCountBadge: (() -> Void)? = nil,
        onToggleConfirmInBottomBar: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectPlacement = onSelectPlacement
        self.onToggleShowRemainingCountBadge = onToggleShowRemainingCountBadge
        self.onToggleConfirmInBottomBar = onToggleConfirmInBottomBar
    }

    public var visualState: UndoButtonPlacementPresetVisualState {
        switch snapshot.placement {
        case .hidden:
            return .hidden
        case .headerTrailing:
            return .topBar
        case .bottomLeading, .bottomTrailing:
            return .thumbZone
        }
    }

    public var accessibilitySummary: String {
        var parts = ["Undo button placement: \(snapshot.statusLabel)"]
        guard snapshot.isVisible else {
            return parts[0]
        }
        if snapshot.showRemainingCountBadge {
            parts.append("Remaining count badge enabled")
        }
        if snapshot.requiresConfirmation {
            parts.append("Bottom bar confirmation enabled")
        }
        return parts.joined(separator: ". ")
    }

    public var countBadgeButtonLabel: String {
        guard snapshot.isVisible else {
            return "Count Badge: Hidden"
        }
        return snapshot.showRemainingCountBadge ? "Count Badge: On" : "Count Badge: Off"
    }

    public var confirmButtonLabel: String {
        guard snapshot.isVisible else {
            return "Confirm: Hidden"
        }
        return snapshot.requiresConfirmation ? "Confirm: On" : (snapshot.confirmInBottomBar ? "Confirm: Bottom Only" : "Confirm: Off")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Undo Button Placement")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(UndoButtonPlacementOption.allCases, id: \.self) { placement in
                    Button(action: { onSelectPlacement?(placement) }) {
                        Text(placement.displayName)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 8) {
                Button(action: { onToggleShowRemainingCountBadge?() }) {
                    Text(countBadgeButtonLabel)
                        .font(.caption)
                }
                .disabled(!snapshot.isVisible)
                Button(action: { onToggleConfirmInBottomBar?() }) {
                    Text(confirmButtonLabel)
                        .font(.caption)
                }
                .disabled(!snapshot.isVisible)
            }
        }
        .padding(12)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilitySummary)
    }
}

@available(macOS 11.0, iOS 14.0, *)
public struct UndoButtonPlacementPresetErrorBannerView: View {
    public let error: UndoButtonPlacementPresetError
    public let onReset: (() -> Void)?

    public init(error: UndoButtonPlacementPresetError, onReset: (() -> Void)? = nil) {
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
