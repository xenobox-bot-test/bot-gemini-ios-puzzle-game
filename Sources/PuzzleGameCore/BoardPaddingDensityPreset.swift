import Foundation

public enum BoardPaddingDensityOption: String, Codable, Equatable, Sendable, CaseIterable {
    case tight
    case balanced
    case airy
    case edgeToEdge

    public var displayName: String {
        switch self {
        case .tight:
            return "Tight"
        case .balanced:
            return "Balanced"
        case .airy:
            return "Airy"
        case .edgeToEdge:
            return "Edge to Edge"
        }
    }

    public var outerPaddingPoints: Double {
        switch self {
        case .tight:
            return 8.0
        case .balanced:
            return 14.0
        case .airy:
            return 22.0
        case .edgeToEdge:
            return 2.0
        }
    }
}

public struct BoardPaddingDensityPresetSnapshot: Codable, Equatable, Sendable {
    public let density: BoardPaddingDensityOption
    public let compactOnSmallScreens: Bool
    public let mirrorInnerSpacing: Bool

    public init(
        density: BoardPaddingDensityOption = .balanced,
        compactOnSmallScreens: Bool = true,
        mirrorInnerSpacing: Bool = false
    ) {
        self.density = density
        self.compactOnSmallScreens = compactOnSmallScreens
        self.mirrorInnerSpacing = mirrorInnerSpacing
    }

    public var hasAdjustablePadding: Bool {
        density != .edgeToEdge
    }

    public func effectivePaddingPoints(isSmallScreen: Bool = false) -> Double {
        let base = density.outerPaddingPoints
        guard hasAdjustablePadding else {
            return base
        }
        if compactOnSmallScreens && isSmallScreen {
            return max(2.0, base - 4.0)
        }
        return base
    }

    public var statusLabel: String {
        guard hasAdjustablePadding else {
            return density.displayName
        }
        var flags: [String] = []
        if compactOnSmallScreens {
            flags.append("small-compact")
        }
        if mirrorInnerSpacing {
            flags.append("mirrored")
        }
        guard !flags.isEmpty else {
            return density.displayName
        }
        return "\(density.displayName) (\(flags.joined(separator: ", ")))"
    }
}

public enum BoardPaddingDensityPresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Board padding density settings could not be loaded."
        case .saveFailed:
            return "Board padding density settings could not be saved."
        }
    }
}

public protocol BoardPaddingDensityPresetStore {
    func load() throws -> BoardPaddingDensityPresetSnapshot
    func save(_ snapshot: BoardPaddingDensityPresetSnapshot) throws
    func clear()
}

public final class InMemoryBoardPaddingDensityPresetStore: BoardPaddingDensityPresetStore {
    private var snapshot: BoardPaddingDensityPresetSnapshot

    public init(initialSnapshot: BoardPaddingDensityPresetSnapshot = BoardPaddingDensityPresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> BoardPaddingDensityPresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: BoardPaddingDensityPresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = BoardPaddingDensityPresetSnapshot()
    }
}

public final class UserDefaultsBoardPaddingDensityPresetStore: BoardPaddingDensityPresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.board_padding_density_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> BoardPaddingDensityPresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return BoardPaddingDensityPresetSnapshot()
        }
        do {
            return try decoder.decode(BoardPaddingDensityPresetSnapshot.self, from: data)
        } catch {
            throw BoardPaddingDensityPresetError.corruptedData
        }
    }

    public func save(_ snapshot: BoardPaddingDensityPresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw BoardPaddingDensityPresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class BoardPaddingDensityPresetController {
    private let store: BoardPaddingDensityPresetStore
    public private(set) var snapshot: BoardPaddingDensityPresetSnapshot
    public private(set) var lastError: BoardPaddingDensityPresetError?

    public init(store: BoardPaddingDensityPresetStore = InMemoryBoardPaddingDensityPresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as BoardPaddingDensityPresetError {
            self.snapshot = BoardPaddingDensityPresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = BoardPaddingDensityPresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectDensity(_ density: BoardPaddingDensityOption) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.density != density else {
            return false
        }
        return persist(BoardPaddingDensityPresetSnapshot(
            density: density,
            compactOnSmallScreens: snapshot.compactOnSmallScreens,
            mirrorInnerSpacing: snapshot.mirrorInnerSpacing
        ))
    }

    @discardableResult
    public func setCompactOnSmallScreens(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.hasAdjustablePadding else {
            return false
        }
        guard snapshot.compactOnSmallScreens != enabled else {
            return false
        }
        return persist(BoardPaddingDensityPresetSnapshot(
            density: snapshot.density,
            compactOnSmallScreens: enabled,
            mirrorInnerSpacing: snapshot.mirrorInnerSpacing
        ))
    }

    @discardableResult
    public func setMirrorInnerSpacing(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.hasAdjustablePadding else {
            return false
        }
        guard snapshot.mirrorInnerSpacing != enabled else {
            return false
        }
        return persist(BoardPaddingDensityPresetSnapshot(
            density: snapshot.density,
            compactOnSmallScreens: snapshot.compactOnSmallScreens,
            mirrorInnerSpacing: enabled
        ))
    }

    public func reset() {
        store.clear()
        snapshot = BoardPaddingDensityPresetSnapshot()
        lastError = nil
    }

    private func persist(_ updated: BoardPaddingDensityPresetSnapshot) -> Bool {
        do {
            try store.save(updated)
            snapshot = updated
            lastError = nil
            return true
        } catch let error as BoardPaddingDensityPresetError {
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
public enum BoardPaddingDensityPresetVisualState: Equatable, Sendable {
    case compact
    case regular
    case roomy
}

@available(macOS 11.0, iOS 14.0, *)
public struct BoardPaddingDensityPresetCardView: View {
    public let snapshot: BoardPaddingDensityPresetSnapshot
    public let onSelectDensity: ((BoardPaddingDensityOption) -> Void)?
    public let onToggleCompactOnSmallScreens: (() -> Void)?
    public let onToggleMirrorInnerSpacing: (() -> Void)?

    public init(
        snapshot: BoardPaddingDensityPresetSnapshot,
        onSelectDensity: ((BoardPaddingDensityOption) -> Void)? = nil,
        onToggleCompactOnSmallScreens: (() -> Void)? = nil,
        onToggleMirrorInnerSpacing: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectDensity = onSelectDensity
        self.onToggleCompactOnSmallScreens = onToggleCompactOnSmallScreens
        self.onToggleMirrorInnerSpacing = onToggleMirrorInnerSpacing
    }

    public var visualState: BoardPaddingDensityPresetVisualState {
        switch snapshot.density {
        case .edgeToEdge, .tight:
            return .compact
        case .balanced:
            return .regular
        case .airy:
            return .roomy
        }
    }

    public var compactButtonLabel: String {
        guard snapshot.hasAdjustablePadding else {
            return "Small Compact: Disabled"
        }
        return snapshot.compactOnSmallScreens ? "Small Compact: On" : "Small Compact: Off"
    }

    public var mirrorButtonLabel: String {
        guard snapshot.hasAdjustablePadding else {
            return "Mirror Inner: Disabled"
        }
        return snapshot.mirrorInnerSpacing ? "Mirror Inner: On" : "Mirror Inner: Off"
    }

    public var accessibilitySummary: String {
        var parts = ["Board padding density: \(snapshot.statusLabel)"]
        guard snapshot.hasAdjustablePadding else {
            return parts.joined(separator: ". ")
        }
        if snapshot.compactOnSmallScreens {
            parts.append("Compact padding on small screens")
        }
        if snapshot.mirrorInnerSpacing {
            parts.append("Mirrored inner spacing enabled")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Board Padding Density")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(BoardPaddingDensityOption.allCases, id: \.self) { density in
                    Button(action: { onSelectDensity?(density) }) {
                        Text(density.displayName)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 8) {
                Button(action: { onToggleCompactOnSmallScreens?() }) {
                    Text(compactButtonLabel)
                        .font(.caption)
                }
                .disabled(!snapshot.hasAdjustablePadding)
                Button(action: { onToggleMirrorInnerSpacing?() }) {
                    Text(mirrorButtonLabel)
                        .font(.caption)
                }
                .disabled(!snapshot.hasAdjustablePadding)
            }
        }
        .padding(12)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilitySummary)
    }
}

@available(macOS 11.0, iOS 14.0, *)
public struct BoardPaddingDensityPresetErrorBannerView: View {
    public let error: BoardPaddingDensityPresetError
    public let onReset: (() -> Void)?

    public init(error: BoardPaddingDensityPresetError, onReset: (() -> Void)? = nil) {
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
