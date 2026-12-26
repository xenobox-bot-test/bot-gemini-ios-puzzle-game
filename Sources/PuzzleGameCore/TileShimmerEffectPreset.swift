import Foundation

public enum TileShimmerEffectOption: String, Codable, Equatable, Sendable, CaseIterable {
    case off
    case subtle
    case diagonal
    case radiant

    public var displayName: String {
        switch self {
        case .off:
            return "Off"
        case .subtle:
            return "Subtle"
        case .diagonal:
            return "Diagonal"
        case .radiant:
            return "Radiant"
        }
    }

    public var minimumTileValue: Int {
        switch self {
        case .off:
            return Int.max
        case .subtle:
            return 64
        case .diagonal:
            return 128
        case .radiant:
            return 256
        }
    }
}

public struct TileShimmerEffectPresetSnapshot: Codable, Equatable, Sendable {
    public let style: TileShimmerEffectOption
    public let pauseForReduceMotion: Bool
    public let highlightMergedOnly: Bool

    public init(
        style: TileShimmerEffectOption = .subtle,
        pauseForReduceMotion: Bool = true,
        highlightMergedOnly: Bool = false
    ) {
        self.style = style
        self.pauseForReduceMotion = pauseForReduceMotion
        self.highlightMergedOnly = highlightMergedOnly
    }

    public var isEnabled: Bool {
        style != .off
    }

    public func shouldShimmer(
        forTileValue tileValue: Int,
        isNewlyMerged: Bool = false,
        reduceMotionEnabled: Bool = false
    ) -> Bool {
        guard isEnabled, tileValue >= style.minimumTileValue else {
            return false
        }
        if pauseForReduceMotion && reduceMotionEnabled {
            return false
        }
        if highlightMergedOnly && !isNewlyMerged {
            return false
        }
        return true
    }

    public var statusLabel: String {
        guard isEnabled else {
            return "Off"
        }
        var flags: [String] = []
        if pauseForReduceMotion {
            flags.append("motion-safe")
        }
        if highlightMergedOnly {
            flags.append("merged-only")
        }
        guard !flags.isEmpty else {
            return style.displayName
        }
        return "\(style.displayName) (\(flags.joined(separator: ", ")))"
    }
}

public enum TileShimmerEffectPresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Tile shimmer effect settings could not be loaded."
        case .saveFailed:
            return "Tile shimmer effect settings could not be saved."
        }
    }
}

public protocol TileShimmerEffectPresetStore {
    func load() throws -> TileShimmerEffectPresetSnapshot
    func save(_ snapshot: TileShimmerEffectPresetSnapshot) throws
    func clear()
}

public final class InMemoryTileShimmerEffectPresetStore: TileShimmerEffectPresetStore {
    private var snapshot: TileShimmerEffectPresetSnapshot

    public init(initialSnapshot: TileShimmerEffectPresetSnapshot = TileShimmerEffectPresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> TileShimmerEffectPresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: TileShimmerEffectPresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = TileShimmerEffectPresetSnapshot()
    }
}

public final class UserDefaultsTileShimmerEffectPresetStore: TileShimmerEffectPresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.tile_shimmer_effect_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> TileShimmerEffectPresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return TileShimmerEffectPresetSnapshot()
        }
        do {
            return try decoder.decode(TileShimmerEffectPresetSnapshot.self, from: data)
        } catch {
            throw TileShimmerEffectPresetError.corruptedData
        }
    }

    public func save(_ snapshot: TileShimmerEffectPresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw TileShimmerEffectPresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class TileShimmerEffectPresetController {
    private let store: TileShimmerEffectPresetStore
    public private(set) var snapshot: TileShimmerEffectPresetSnapshot
    public private(set) var lastError: TileShimmerEffectPresetError?

    public init(store: TileShimmerEffectPresetStore = InMemoryTileShimmerEffectPresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as TileShimmerEffectPresetError {
            self.snapshot = TileShimmerEffectPresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = TileShimmerEffectPresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectStyle(_ style: TileShimmerEffectOption) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.style != style else {
            return false
        }
        return persist(TileShimmerEffectPresetSnapshot(
            style: style,
            pauseForReduceMotion: snapshot.pauseForReduceMotion,
            highlightMergedOnly: snapshot.highlightMergedOnly
        ))
    }

    @discardableResult
    public func setPauseForReduceMotion(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.pauseForReduceMotion != enabled else {
            return false
        }
        return persist(TileShimmerEffectPresetSnapshot(
            style: snapshot.style,
            pauseForReduceMotion: enabled,
            highlightMergedOnly: snapshot.highlightMergedOnly
        ))
    }

    @discardableResult
    public func setHighlightMergedOnly(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.highlightMergedOnly != enabled else {
            return false
        }
        return persist(TileShimmerEffectPresetSnapshot(
            style: snapshot.style,
            pauseForReduceMotion: snapshot.pauseForReduceMotion,
            highlightMergedOnly: enabled
        ))
    }

    public func reset() {
        store.clear()
        snapshot = TileShimmerEffectPresetSnapshot()
        lastError = nil
    }

    private func persist(_ updated: TileShimmerEffectPresetSnapshot) -> Bool {
        do {
            try store.save(updated)
            snapshot = updated
            lastError = nil
            return true
        } catch let error as TileShimmerEffectPresetError {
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
public enum TileShimmerEffectPresetVisualState: Equatable, Sendable {
    case hidden
    case soft
    case vivid
}

@available(macOS 11.0, iOS 14.0, *)
public struct TileShimmerEffectPresetCardView: View {
    public let snapshot: TileShimmerEffectPresetSnapshot
    public let onSelectStyle: ((TileShimmerEffectOption) -> Void)?
    public let onTogglePauseForReduceMotion: (() -> Void)?
    public let onToggleHighlightMergedOnly: (() -> Void)?

    public init(
        snapshot: TileShimmerEffectPresetSnapshot,
        onSelectStyle: ((TileShimmerEffectOption) -> Void)? = nil,
        onTogglePauseForReduceMotion: (() -> Void)? = nil,
        onToggleHighlightMergedOnly: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectStyle = onSelectStyle
        self.onTogglePauseForReduceMotion = onTogglePauseForReduceMotion
        self.onToggleHighlightMergedOnly = onToggleHighlightMergedOnly
    }

    public var visualState: TileShimmerEffectPresetVisualState {
        switch snapshot.style {
        case .off:
            return .hidden
        case .subtle:
            return .soft
        case .diagonal, .radiant:
            return .vivid
        }
    }

    public var motionSafeButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Motion-Safe: Disabled"
        }
        return snapshot.pauseForReduceMotion ? "Motion-Safe: On" : "Motion-Safe: Off"
    }

    public var mergedOnlyButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Merged Only: Disabled"
        }
        return snapshot.highlightMergedOnly ? "Merged Only: On" : "Merged Only: Off"
    }

    public var accessibilitySummary: String {
        var parts = ["Tile shimmer effect: \(snapshot.statusLabel)"]
        guard snapshot.isEnabled else {
            return parts[0]
        }
        if snapshot.pauseForReduceMotion {
            parts.append("Reduce Motion respected")
        }
        if snapshot.highlightMergedOnly {
            parts.append("Merged tiles only")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Tile Shimmer Effect")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(TileShimmerEffectOption.allCases, id: \.self) { style in
                    Button(action: { onSelectStyle?(style) }) {
                        Text(style.displayName)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 8) {
                Button(action: { onTogglePauseForReduceMotion?() }) {
                    Text(motionSafeButtonLabel)
                        .font(.caption)
                }
                .disabled(!snapshot.isEnabled)
                Button(action: { onToggleHighlightMergedOnly?() }) {
                    Text(mergedOnlyButtonLabel)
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
public struct TileShimmerEffectPresetErrorBannerView: View {
    public let error: TileShimmerEffectPresetError
    public let onReset: (() -> Void)?

    public init(error: TileShimmerEffectPresetError, onReset: (() -> Void)? = nil) {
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
