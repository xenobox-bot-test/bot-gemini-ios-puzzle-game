import Foundation

public enum TileSwipeTrailOption: String, Codable, Equatable, Sendable, CaseIterable {
    case off
    case subtle
    case streak
    case comet

    public var displayName: String {
        switch self {
        case .off:
            return "Off"
        case .subtle:
            return "Subtle"
        case .streak:
            return "Streak"
        case .comet:
            return "Comet"
        }
    }

    public var durationMilliseconds: Int {
        switch self {
        case .off:
            return 0
        case .subtle:
            return 90
        case .streak:
            return 140
        case .comet:
            return 210
        }
    }
}

public struct TileSwipeTrailPresetSnapshot: Codable, Equatable, Sendable {
    public let style: TileSwipeTrailOption
    public let respectReduceMotion: Bool
    public let fadeOnMerge: Bool

    public init(
        style: TileSwipeTrailOption = .subtle,
        respectReduceMotion: Bool = true,
        fadeOnMerge: Bool = true
    ) {
        self.style = style
        self.respectReduceMotion = respectReduceMotion
        self.fadeOnMerge = fadeOnMerge
    }

    public var isEnabled: Bool {
        style != .off
    }

    public func effectiveDurationMilliseconds(reduceMotionEnabled: Bool = false) -> Int {
        guard isEnabled else {
            return 0
        }
        if respectReduceMotion && reduceMotionEnabled {
            return 0
        }
        return style.durationMilliseconds
    }

    public var statusLabel: String {
        guard isEnabled else {
            return "Off"
        }
        var suffixes: [String] = []
        if respectReduceMotion {
            suffixes.append("motion-safe")
        }
        if fadeOnMerge {
            suffixes.append("fade")
        }
        if suffixes.isEmpty {
            return style.displayName
        }
        return "\(style.displayName) (\(suffixes.joined(separator: ", ")))"
    }
}

public enum TileSwipeTrailPresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Saved tile swipe trail preset could not be read. Reset to defaults to continue."
        case .saveFailed:
            return "Could not save tile swipe trail preset changes. Please try again."
        }
    }
}

public protocol TileSwipeTrailPresetStore {
    func load() throws -> TileSwipeTrailPresetSnapshot
    func save(_ snapshot: TileSwipeTrailPresetSnapshot) throws
    func clear()
}

public final class InMemoryTileSwipeTrailPresetStore: TileSwipeTrailPresetStore {
    private var snapshot: TileSwipeTrailPresetSnapshot

    public init(initialSnapshot: TileSwipeTrailPresetSnapshot = TileSwipeTrailPresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> TileSwipeTrailPresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: TileSwipeTrailPresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = TileSwipeTrailPresetSnapshot()
    }
}

public final class UserDefaultsTileSwipeTrailPresetStore: TileSwipeTrailPresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.tile_swipe_trail_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> TileSwipeTrailPresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return TileSwipeTrailPresetSnapshot()
        }
        do {
            return try decoder.decode(TileSwipeTrailPresetSnapshot.self, from: data)
        } catch {
            throw TileSwipeTrailPresetError.corruptedData
        }
    }

    public func save(_ snapshot: TileSwipeTrailPresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw TileSwipeTrailPresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class TileSwipeTrailPresetController {
    private let store: TileSwipeTrailPresetStore
    public private(set) var snapshot: TileSwipeTrailPresetSnapshot
    public private(set) var lastError: TileSwipeTrailPresetError?

    public init(store: TileSwipeTrailPresetStore = InMemoryTileSwipeTrailPresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as TileSwipeTrailPresetError {
            self.snapshot = TileSwipeTrailPresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = TileSwipeTrailPresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectStyle(_ style: TileSwipeTrailOption) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.style != style else {
            return false
        }
        let next = TileSwipeTrailPresetSnapshot(
            style: style,
            respectReduceMotion: snapshot.respectReduceMotion,
            fadeOnMerge: snapshot.fadeOnMerge
        )
        return persist(next)
    }

    @discardableResult
    public func setRespectReduceMotion(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.respectReduceMotion != enabled else {
            return false
        }
        let next = TileSwipeTrailPresetSnapshot(
            style: snapshot.style,
            respectReduceMotion: enabled,
            fadeOnMerge: snapshot.fadeOnMerge
        )
        return persist(next)
    }

    @discardableResult
    public func setFadeOnMerge(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.fadeOnMerge != enabled else {
            return false
        }
        let next = TileSwipeTrailPresetSnapshot(
            style: snapshot.style,
            respectReduceMotion: snapshot.respectReduceMotion,
            fadeOnMerge: enabled
        )
        return persist(next)
    }

    public func reset() {
        store.clear()
        snapshot = TileSwipeTrailPresetSnapshot()
        lastError = nil
    }

    private func persist(_ next: TileSwipeTrailPresetSnapshot) -> Bool {
        do {
            try store.save(next)
            snapshot = next
            lastError = nil
            return true
        } catch let error as TileSwipeTrailPresetError {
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

public enum TileSwipeTrailPresetVisualState: Equatable, Sendable {
    case none
    case soft
    case dramatic
}

@available(macOS 11.0, iOS 14.0, *)
public struct TileSwipeTrailPresetCardView: View {
    public let snapshot: TileSwipeTrailPresetSnapshot
    public let onSelectStyle: ((TileSwipeTrailOption) -> Void)?
    public let onToggleRespectReduceMotion: (() -> Void)?
    public let onToggleFadeOnMerge: (() -> Void)?

    public init(
        snapshot: TileSwipeTrailPresetSnapshot,
        onSelectStyle: ((TileSwipeTrailOption) -> Void)? = nil,
        onToggleRespectReduceMotion: (() -> Void)? = nil,
        onToggleFadeOnMerge: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectStyle = onSelectStyle
        self.onToggleRespectReduceMotion = onToggleRespectReduceMotion
        self.onToggleFadeOnMerge = onToggleFadeOnMerge
    }

    public var visualState: TileSwipeTrailPresetVisualState {
        switch snapshot.style {
        case .off:
            return .none
        case .subtle:
            return .soft
        case .streak, .comet:
            return .dramatic
        }
    }

    public var motionSafeButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Motion-Safe: Disabled"
        }
        return snapshot.respectReduceMotion ? "Motion-Safe: On" : "Motion-Safe: Off"
    }

    public var fadeOnMergeButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Fade On Merge: Disabled"
        }
        return snapshot.fadeOnMerge ? "Fade On Merge: On" : "Fade On Merge: Off"
    }

    public var accessibilitySummary: String {
        var parts = ["Tile swipe trail: \(snapshot.statusLabel)"]
        guard snapshot.isEnabled else {
            return parts[0]
        }
        if snapshot.respectReduceMotion {
            parts.append("Reduce Motion respected")
        }
        if snapshot.fadeOnMerge {
            parts.append("Fade on merge enabled")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Tile Swipe Trail")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(TileSwipeTrailOption.allCases, id: \.self) { style in
                    Button(action: { onSelectStyle?(style) }) {
                        Text(style.displayName)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 8) {
                Button(action: { onToggleRespectReduceMotion?() }) {
                    Text(motionSafeButtonLabel)
                        .font(.caption)
                }
                .disabled(!snapshot.isEnabled)
                Button(action: { onToggleFadeOnMerge?() }) {
                    Text(fadeOnMergeButtonLabel)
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
public struct TileSwipeTrailPresetErrorBannerView: View {
    public let error: TileSwipeTrailPresetError
    public let onReset: (() -> Void)?

    public init(error: TileSwipeTrailPresetError, onReset: (() -> Void)? = nil) {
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
