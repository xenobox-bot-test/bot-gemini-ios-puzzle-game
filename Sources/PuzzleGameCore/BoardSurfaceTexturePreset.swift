import Foundation

public enum BoardSurfaceTextureOption: String, Codable, Equatable, Sendable, CaseIterable {
    case none
    case matte
    case grain
    case slate

    public var displayName: String {
        switch self {
        case .none:
            return "None"
        case .matte:
            return "Matte"
        case .grain:
            return "Grain"
        case .slate:
            return "Slate"
        }
    }

    public var intensity: Double {
        switch self {
        case .none:
            return 0.0
        case .matte:
            return 0.12
        case .grain:
            return 0.22
        case .slate:
            return 0.30
        }
    }
}

public struct BoardSurfaceTexturePresetSnapshot: Codable, Equatable, Sendable {
    public let texture: BoardSurfaceTextureOption
    public let reduceInLowPowerMode: Bool
    public let subtleInDarkMode: Bool

    public init(
        texture: BoardSurfaceTextureOption = .matte,
        reduceInLowPowerMode: Bool = true,
        subtleInDarkMode: Bool = true
    ) {
        self.texture = texture
        self.reduceInLowPowerMode = reduceInLowPowerMode
        self.subtleInDarkMode = subtleInDarkMode
    }

    public var isEnabled: Bool {
        texture != .none
    }

    public func effectiveIntensity(isDarkMode: Bool = false, lowPowerModeEnabled: Bool = false) -> Double {
        guard isEnabled else {
            return 0.0
        }
        if reduceInLowPowerMode && lowPowerModeEnabled {
            return 0.0
        }
        if subtleInDarkMode && isDarkMode {
            return texture.intensity * 0.5
        }
        return texture.intensity
    }

    public var statusLabel: String {
        guard isEnabled else {
            return "None"
        }
        var suffixes: [String] = []
        if reduceInLowPowerMode {
            suffixes.append("power-safe")
        }
        if subtleInDarkMode {
            suffixes.append("dark-soft")
        }
        if suffixes.isEmpty {
            return texture.displayName
        }
        return "\(texture.displayName) (\(suffixes.joined(separator: ", ")))"
    }
}

public enum BoardSurfaceTexturePresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Saved board surface texture preset could not be read. Reset to defaults to continue."
        case .saveFailed:
            return "Could not save board surface texture preset changes. Please try again."
        }
    }
}

public protocol BoardSurfaceTexturePresetStore {
    func load() throws -> BoardSurfaceTexturePresetSnapshot
    func save(_ snapshot: BoardSurfaceTexturePresetSnapshot) throws
    func clear()
}

public final class InMemoryBoardSurfaceTexturePresetStore: BoardSurfaceTexturePresetStore {
    private var snapshot: BoardSurfaceTexturePresetSnapshot

    public init(initialSnapshot: BoardSurfaceTexturePresetSnapshot = BoardSurfaceTexturePresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> BoardSurfaceTexturePresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: BoardSurfaceTexturePresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = BoardSurfaceTexturePresetSnapshot()
    }
}

public final class UserDefaultsBoardSurfaceTexturePresetStore: BoardSurfaceTexturePresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.board_surface_texture_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> BoardSurfaceTexturePresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return BoardSurfaceTexturePresetSnapshot()
        }
        do {
            return try decoder.decode(BoardSurfaceTexturePresetSnapshot.self, from: data)
        } catch {
            throw BoardSurfaceTexturePresetError.corruptedData
        }
    }

    public func save(_ snapshot: BoardSurfaceTexturePresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw BoardSurfaceTexturePresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class BoardSurfaceTexturePresetController {
    private let store: BoardSurfaceTexturePresetStore
    public private(set) var snapshot: BoardSurfaceTexturePresetSnapshot
    public private(set) var lastError: BoardSurfaceTexturePresetError?

    public init(store: BoardSurfaceTexturePresetStore = InMemoryBoardSurfaceTexturePresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as BoardSurfaceTexturePresetError {
            self.snapshot = BoardSurfaceTexturePresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = BoardSurfaceTexturePresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectTexture(_ texture: BoardSurfaceTextureOption) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.texture != texture else {
            return false
        }
        let next = BoardSurfaceTexturePresetSnapshot(
            texture: texture,
            reduceInLowPowerMode: snapshot.reduceInLowPowerMode,
            subtleInDarkMode: snapshot.subtleInDarkMode
        )
        return persist(next)
    }

    @discardableResult
    public func setReduceInLowPowerMode(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.reduceInLowPowerMode != enabled else {
            return false
        }
        let next = BoardSurfaceTexturePresetSnapshot(
            texture: snapshot.texture,
            reduceInLowPowerMode: enabled,
            subtleInDarkMode: snapshot.subtleInDarkMode
        )
        return persist(next)
    }

    @discardableResult
    public func setSubtleInDarkMode(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.subtleInDarkMode != enabled else {
            return false
        }
        let next = BoardSurfaceTexturePresetSnapshot(
            texture: snapshot.texture,
            reduceInLowPowerMode: snapshot.reduceInLowPowerMode,
            subtleInDarkMode: enabled
        )
        return persist(next)
    }

    public func reset() {
        store.clear()
        snapshot = BoardSurfaceTexturePresetSnapshot()
        lastError = nil
    }

    private func persist(_ next: BoardSurfaceTexturePresetSnapshot) -> Bool {
        do {
            try store.save(next)
            snapshot = next
            lastError = nil
            return true
        } catch let error as BoardSurfaceTexturePresetError {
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

public enum BoardSurfaceTexturePresetVisualState: Equatable, Sendable {
    case smooth
    case tactile
    case rich
}

@available(macOS 11.0, iOS 14.0, *)
public struct BoardSurfaceTexturePresetCardView: View {
    public let snapshot: BoardSurfaceTexturePresetSnapshot
    public let onSelectTexture: ((BoardSurfaceTextureOption) -> Void)?
    public let onToggleReduceInLowPowerMode: (() -> Void)?
    public let onToggleSubtleInDarkMode: (() -> Void)?

    public init(
        snapshot: BoardSurfaceTexturePresetSnapshot,
        onSelectTexture: ((BoardSurfaceTextureOption) -> Void)? = nil,
        onToggleReduceInLowPowerMode: (() -> Void)? = nil,
        onToggleSubtleInDarkMode: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectTexture = onSelectTexture
        self.onToggleReduceInLowPowerMode = onToggleReduceInLowPowerMode
        self.onToggleSubtleInDarkMode = onToggleSubtleInDarkMode
    }

    public var visualState: BoardSurfaceTexturePresetVisualState {
        switch snapshot.texture {
        case .none:
            return .smooth
        case .matte:
            return .tactile
        case .grain, .slate:
            return .rich
        }
    }

    public var powerSafeButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Power-Safe: Disabled"
        }
        return snapshot.reduceInLowPowerMode ? "Power-Safe: On" : "Power-Safe: Off"
    }

    public var darkSoftButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Dark Soft: Disabled"
        }
        return snapshot.subtleInDarkMode ? "Dark Soft: On" : "Dark Soft: Off"
    }

    public var accessibilitySummary: String {
        var parts = ["Board surface texture: \(snapshot.statusLabel)"]
        guard snapshot.isEnabled else {
            return parts[0]
        }
        if snapshot.reduceInLowPowerMode {
            parts.append("Reduced in Low Power Mode")
        }
        if snapshot.subtleInDarkMode {
            parts.append("Softened in dark mode")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Board Surface Texture")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(BoardSurfaceTextureOption.allCases, id: \.self) { texture in
                    Button(action: { onSelectTexture?(texture) }) {
                        Text(texture.displayName)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 8) {
                Button(action: { onToggleReduceInLowPowerMode?() }) {
                    Text(powerSafeButtonLabel)
                        .font(.caption)
                }
                .disabled(!snapshot.isEnabled)
                Button(action: { onToggleSubtleInDarkMode?() }) {
                    Text(darkSoftButtonLabel)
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
public struct BoardSurfaceTexturePresetErrorBannerView: View {
    public let error: BoardSurfaceTexturePresetError
    public let onReset: (() -> Void)?

    public init(error: BoardSurfaceTexturePresetError, onReset: (() -> Void)? = nil) {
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
