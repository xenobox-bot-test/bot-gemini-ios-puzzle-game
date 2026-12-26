import Foundation

public enum BoardBackgroundTexture: String, Codable, Equatable, Sendable, CaseIterable {
    case solid
    case subtleNoise
    case linen
    case brushed

    public var displayName: String {
        switch self {
        case .solid:
            return "Solid"
        case .subtleNoise:
            return "Subtle Noise"
        case .linen:
            return "Linen"
        case .brushed:
            return "Brushed"
        }
    }

    public var baseOpacity: Double {
        switch self {
        case .solid:
            return 0.0
        case .subtleNoise:
            return 0.08
        case .linen:
            return 0.14
        case .brushed:
            return 0.18
        }
    }
}

public struct BoardBackgroundTexturePresetSnapshot: Codable, Equatable, Sendable {
    public let texture: BoardBackgroundTexture
    public let highContrastSoftening: Bool
    public let matchSystemAppearance: Bool

    public init(
        texture: BoardBackgroundTexture = .subtleNoise,
        highContrastSoftening: Bool = true,
        matchSystemAppearance: Bool = true
    ) {
        self.texture = texture
        self.highContrastSoftening = highContrastSoftening
        self.matchSystemAppearance = matchSystemAppearance
    }

    public var hasTexture: Bool {
        texture != .solid
    }

    public func effectiveTextureOpacity(isHighContrast: Bool = false, isDarkMode: Bool = false) -> Double {
        guard hasTexture else {
            return 0.0
        }
        var opacity = texture.baseOpacity
        if highContrastSoftening && isHighContrast {
            opacity *= 0.5
        }
        if matchSystemAppearance && isDarkMode {
            opacity *= 0.8
        }
        return min(max(opacity, 0.0), 1.0)
    }

    public var statusLabel: String {
        guard hasTexture else {
            return "Solid"
        }
        var flags: [String] = []
        if highContrastSoftening {
            flags.append("contrast-safe")
        }
        if matchSystemAppearance {
            flags.append("auto")
        }
        guard !flags.isEmpty else {
            return texture.displayName
        }
        return "\(texture.displayName) (\(flags.joined(separator: ", ")))"
    }
}

public enum BoardBackgroundTexturePresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Board background texture settings could not be loaded."
        case .saveFailed:
            return "Board background texture settings could not be saved."
        }
    }
}

public protocol BoardBackgroundTexturePresetStore {
    func load() throws -> BoardBackgroundTexturePresetSnapshot
    func save(_ snapshot: BoardBackgroundTexturePresetSnapshot) throws
    func clear()
}

public final class InMemoryBoardBackgroundTexturePresetStore: BoardBackgroundTexturePresetStore {
    private var snapshot: BoardBackgroundTexturePresetSnapshot

    public init(initialSnapshot: BoardBackgroundTexturePresetSnapshot = BoardBackgroundTexturePresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> BoardBackgroundTexturePresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: BoardBackgroundTexturePresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = BoardBackgroundTexturePresetSnapshot()
    }
}

public final class UserDefaultsBoardBackgroundTexturePresetStore: BoardBackgroundTexturePresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.board_background_texture_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> BoardBackgroundTexturePresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return BoardBackgroundTexturePresetSnapshot()
        }
        do {
            return try decoder.decode(BoardBackgroundTexturePresetSnapshot.self, from: data)
        } catch {
            throw BoardBackgroundTexturePresetError.corruptedData
        }
    }

    public func save(_ snapshot: BoardBackgroundTexturePresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw BoardBackgroundTexturePresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class BoardBackgroundTexturePresetController {
    private let store: BoardBackgroundTexturePresetStore
    public private(set) var snapshot: BoardBackgroundTexturePresetSnapshot
    public private(set) var lastError: BoardBackgroundTexturePresetError?

    public init(store: BoardBackgroundTexturePresetStore = InMemoryBoardBackgroundTexturePresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as BoardBackgroundTexturePresetError {
            self.snapshot = BoardBackgroundTexturePresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = BoardBackgroundTexturePresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectTexture(_ texture: BoardBackgroundTexture) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.texture != texture else {
            return false
        }
        return persist(BoardBackgroundTexturePresetSnapshot(
            texture: texture,
            highContrastSoftening: snapshot.highContrastSoftening,
            matchSystemAppearance: snapshot.matchSystemAppearance
        ))
    }

    @discardableResult
    public func setHighContrastSoftening(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.hasTexture else {
            return false
        }
        guard snapshot.highContrastSoftening != enabled else {
            return false
        }
        return persist(BoardBackgroundTexturePresetSnapshot(
            texture: snapshot.texture,
            highContrastSoftening: enabled,
            matchSystemAppearance: snapshot.matchSystemAppearance
        ))
    }

    @discardableResult
    public func setMatchSystemAppearance(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.hasTexture else {
            return false
        }
        guard snapshot.matchSystemAppearance != enabled else {
            return false
        }
        return persist(BoardBackgroundTexturePresetSnapshot(
            texture: snapshot.texture,
            highContrastSoftening: snapshot.highContrastSoftening,
            matchSystemAppearance: enabled
        ))
    }

    public func reset() {
        store.clear()
        snapshot = BoardBackgroundTexturePresetSnapshot()
        lastError = nil
    }

    private func persist(_ updated: BoardBackgroundTexturePresetSnapshot) -> Bool {
        do {
            try store.save(updated)
            snapshot = updated
            lastError = nil
            return true
        } catch let error as BoardBackgroundTexturePresetError {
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
public enum BoardBackgroundTexturePresetVisualState: Equatable, Sendable {
    case solid
    case textured
    case pronounced
}

@available(macOS 11.0, iOS 14.0, *)
public struct BoardBackgroundTexturePresetCardView: View {
    public let snapshot: BoardBackgroundTexturePresetSnapshot
    public let onSelectTexture: ((BoardBackgroundTexture) -> Void)?
    public let onToggleHighContrastSoftening: (() -> Void)?
    public let onToggleMatchSystemAppearance: (() -> Void)?

    public init(
        snapshot: BoardBackgroundTexturePresetSnapshot,
        onSelectTexture: ((BoardBackgroundTexture) -> Void)? = nil,
        onToggleHighContrastSoftening: (() -> Void)? = nil,
        onToggleMatchSystemAppearance: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectTexture = onSelectTexture
        self.onToggleHighContrastSoftening = onToggleHighContrastSoftening
        self.onToggleMatchSystemAppearance = onToggleMatchSystemAppearance
    }

    public var visualState: BoardBackgroundTexturePresetVisualState {
        switch snapshot.texture {
        case .solid:
            return .solid
        case .subtleNoise, .linen:
            return .textured
        case .brushed:
            return .pronounced
        }
    }

    public var contrastSafeButtonLabel: String {
        guard snapshot.hasTexture else {
            return "Contrast Safe: Disabled"
        }
        return snapshot.highContrastSoftening ? "Contrast Safe: On" : "Contrast Safe: Off"
    }

    public var autoMatchButtonLabel: String {
        guard snapshot.hasTexture else {
            return "Auto Match: Disabled"
        }
        return snapshot.matchSystemAppearance ? "Auto Match: On" : "Auto Match: Off"
    }

    public var accessibilitySummary: String {
        var parts = ["Board background texture: \(snapshot.statusLabel)"]
        guard snapshot.hasTexture else {
            return parts[0]
        }
        if snapshot.highContrastSoftening {
            parts.append("High-contrast softening enabled")
        }
        if snapshot.matchSystemAppearance {
            parts.append("System appearance matching enabled")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Board Texture")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(BoardBackgroundTexture.allCases, id: \.self) { texture in
                    Button(action: { onSelectTexture?(texture) }) {
                        Text(texture.displayName)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 8) {
                Button(action: { onToggleHighContrastSoftening?() }) {
                    Text(contrastSafeButtonLabel)
                        .font(.caption)
                }
                .disabled(!snapshot.hasTexture)
                Button(action: { onToggleMatchSystemAppearance?() }) {
                    Text(autoMatchButtonLabel)
                        .font(.caption)
                }
                .disabled(!snapshot.hasTexture)
            }
        }
        .padding(12)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilitySummary)
    }
}

@available(macOS 11.0, iOS 14.0, *)
public struct BoardBackgroundTexturePresetErrorBannerView: View {
    public let error: BoardBackgroundTexturePresetError
    public let onReset: (() -> Void)?

    public init(error: BoardBackgroundTexturePresetError, onReset: (() -> Void)? = nil) {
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
