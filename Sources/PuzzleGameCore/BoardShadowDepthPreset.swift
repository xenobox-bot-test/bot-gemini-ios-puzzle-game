import Foundation

public enum BoardShadowDepthOption: String, Codable, Equatable, Sendable, CaseIterable {
    case off
    case shallow
    case standard
    case deep

    public var displayName: String {
        switch self {
        case .off:
            return "Off"
        case .shallow:
            return "Shallow"
        case .standard:
            return "Standard"
        case .deep:
            return "Deep"
        }
    }

    public var blurPoints: Double {
        switch self {
        case .off:
            return 0.0
        case .shallow:
            return 4.0
        case .standard:
            return 8.0
        case .deep:
            return 14.0
        }
    }
}

public struct BoardShadowDepthPresetSnapshot: Codable, Equatable, Sendable {
    public let depth: BoardShadowDepthOption
    public let softenInDarkMode: Bool
    public let flattenInLowPowerMode: Bool

    public init(
        depth: BoardShadowDepthOption = .shallow,
        softenInDarkMode: Bool = true,
        flattenInLowPowerMode: Bool = true
    ) {
        self.depth = depth
        self.softenInDarkMode = softenInDarkMode
        self.flattenInLowPowerMode = flattenInLowPowerMode
    }

    public var isEnabled: Bool {
        depth != .off
    }

    public func effectiveBlur(isDarkMode: Bool = false, isLowPowerMode: Bool = false) -> Double {
        guard isEnabled else {
            return 0.0
        }
        if flattenInLowPowerMode && isLowPowerMode {
            return 0.0
        }
        if softenInDarkMode && isDarkMode {
            return depth.blurPoints * 0.65
        }
        return depth.blurPoints
    }

    public var statusLabel: String {
        guard isEnabled else {
            return "Off"
        }
        var suffixes: [String] = []
        if softenInDarkMode {
            suffixes.append("dark-soft")
        }
        if flattenInLowPowerMode {
            suffixes.append("power-flat")
        }
        if suffixes.isEmpty {
            return depth.displayName
        }
        return "\(depth.displayName) (\(suffixes.joined(separator: ", ")))"
    }
}

public enum BoardShadowDepthPresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Saved board shadow depth preset could not be read. Reset to defaults to continue."
        case .saveFailed:
            return "Could not save board shadow depth preset changes. Please try again."
        }
    }
}

public protocol BoardShadowDepthPresetStore {
    func load() throws -> BoardShadowDepthPresetSnapshot
    func save(_ snapshot: BoardShadowDepthPresetSnapshot) throws
    func clear()
}

public final class InMemoryBoardShadowDepthPresetStore: BoardShadowDepthPresetStore {
    private var snapshot: BoardShadowDepthPresetSnapshot

    public init(initialSnapshot: BoardShadowDepthPresetSnapshot = BoardShadowDepthPresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> BoardShadowDepthPresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: BoardShadowDepthPresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = BoardShadowDepthPresetSnapshot()
    }
}

public final class UserDefaultsBoardShadowDepthPresetStore: BoardShadowDepthPresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.board_shadow_depth_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> BoardShadowDepthPresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return BoardShadowDepthPresetSnapshot()
        }
        do {
            return try decoder.decode(BoardShadowDepthPresetSnapshot.self, from: data)
        } catch {
            throw BoardShadowDepthPresetError.corruptedData
        }
    }

    public func save(_ snapshot: BoardShadowDepthPresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw BoardShadowDepthPresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class BoardShadowDepthPresetController {
    private let store: BoardShadowDepthPresetStore
    public private(set) var snapshot: BoardShadowDepthPresetSnapshot
    public private(set) var lastError: BoardShadowDepthPresetError?

    public init(store: BoardShadowDepthPresetStore = InMemoryBoardShadowDepthPresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as BoardShadowDepthPresetError {
            self.snapshot = BoardShadowDepthPresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = BoardShadowDepthPresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectDepth(_ depth: BoardShadowDepthOption) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.depth != depth else {
            return false
        }
        let next = BoardShadowDepthPresetSnapshot(
            depth: depth,
            softenInDarkMode: snapshot.softenInDarkMode,
            flattenInLowPowerMode: snapshot.flattenInLowPowerMode
        )
        return persist(next)
    }

    @discardableResult
    public func setSoftenInDarkMode(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.softenInDarkMode != enabled else {
            return false
        }
        let next = BoardShadowDepthPresetSnapshot(
            depth: snapshot.depth,
            softenInDarkMode: enabled,
            flattenInLowPowerMode: snapshot.flattenInLowPowerMode
        )
        return persist(next)
    }

    @discardableResult
    public func setFlattenInLowPowerMode(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.flattenInLowPowerMode != enabled else {
            return false
        }
        let next = BoardShadowDepthPresetSnapshot(
            depth: snapshot.depth,
            softenInDarkMode: snapshot.softenInDarkMode,
            flattenInLowPowerMode: enabled
        )
        return persist(next)
    }

    public func reset() {
        store.clear()
        snapshot = BoardShadowDepthPresetSnapshot()
        lastError = nil
    }

    private func persist(_ next: BoardShadowDepthPresetSnapshot) -> Bool {
        do {
            try store.save(next)
            snapshot = next
            lastError = nil
            return true
        } catch let error as BoardShadowDepthPresetError {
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

public enum BoardShadowDepthPresetVisualState: Equatable, Sendable {
    case off
    case soft
    case elevated
}

@available(macOS 11.0, iOS 14.0, *)
public struct BoardShadowDepthPresetCardView: View {
    public let snapshot: BoardShadowDepthPresetSnapshot
    public let onSelectDepth: ((BoardShadowDepthOption) -> Void)?
    public let onToggleSoftenInDarkMode: (() -> Void)?
    public let onToggleFlattenInLowPowerMode: (() -> Void)?

    public init(
        snapshot: BoardShadowDepthPresetSnapshot,
        onSelectDepth: ((BoardShadowDepthOption) -> Void)? = nil,
        onToggleSoftenInDarkMode: (() -> Void)? = nil,
        onToggleFlattenInLowPowerMode: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectDepth = onSelectDepth
        self.onToggleSoftenInDarkMode = onToggleSoftenInDarkMode
        self.onToggleFlattenInLowPowerMode = onToggleFlattenInLowPowerMode
    }

    public var visualState: BoardShadowDepthPresetVisualState {
        switch snapshot.depth {
        case .off:
            return .off
        case .shallow:
            return .soft
        case .standard, .deep:
            return .elevated
        }
    }

    public var darkSoftButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Dark Soft: Disabled"
        }
        return snapshot.softenInDarkMode ? "Dark Soft: On" : "Dark Soft: Off"
    }

    public var powerFlatButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Power Flat: Disabled"
        }
        return snapshot.flattenInLowPowerMode ? "Power Flat: On" : "Power Flat: Off"
    }

    public var accessibilitySummary: String {
        var parts = ["Board shadow depth: \(snapshot.statusLabel)"]
        guard snapshot.isEnabled else {
            return parts[0]
        }
        if snapshot.softenInDarkMode {
            parts.append("Softened in dark mode")
        }
        if snapshot.flattenInLowPowerMode {
            parts.append("Flattened in low power mode")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Board Shadow Depth")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(BoardShadowDepthOption.allCases, id: \.self) { depth in
                    Button(action: { onSelectDepth?(depth) }) {
                        Text(depth.displayName)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 8) {
                Button(action: { onToggleSoftenInDarkMode?() }) {
                    Text(darkSoftButtonLabel)
                        .font(.caption)
                }
                .disabled(!snapshot.isEnabled)
                Button(action: { onToggleFlattenInLowPowerMode?() }) {
                    Text(powerFlatButtonLabel)
                        .font(.caption)
                }
                .disabled(!snapshot.isEnabled)
            }
        }
        .padding(12)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilitySummary)
    }
}

@available(macOS 11.0, iOS 14.0, *)
public struct BoardShadowDepthPresetErrorBannerView: View {
    public let error: BoardShadowDepthPresetError
    public let onReset: (() -> Void)?

    public init(error: BoardShadowDepthPresetError, onReset: (() -> Void)? = nil) {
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
