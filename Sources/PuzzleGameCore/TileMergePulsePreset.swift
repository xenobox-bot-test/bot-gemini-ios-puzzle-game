import Foundation

public enum TileMergePulseOption: String, Codable, Equatable, Sendable, CaseIterable {
    case off
    case gentle
    case crisp
    case bold

    public var displayName: String {
        switch self {
        case .off:
            return "Off"
        case .gentle:
            return "Gentle"
        case .crisp:
            return "Crisp"
        case .bold:
            return "Bold"
        }
    }

    public var scaleFactor: Double {
        switch self {
        case .off:
            return 1.0
        case .gentle:
            return 1.06
        case .crisp:
            return 1.12
        case .bold:
            return 1.18
        }
    }
}

public struct TileMergePulsePresetSnapshot: Codable, Equatable, Sendable {
    public let style: TileMergePulseOption
    public let respectReduceMotion: Bool
    public let emphasizeHighValueMerges: Bool

    public init(
        style: TileMergePulseOption = .crisp,
        respectReduceMotion: Bool = true,
        emphasizeHighValueMerges: Bool = true
    ) {
        self.style = style
        self.respectReduceMotion = respectReduceMotion
        self.emphasizeHighValueMerges = emphasizeHighValueMerges
    }

    public var isEnabled: Bool {
        style != .off
    }

    public func effectiveScaleFactor(mergedValue: Int = 4, reduceMotionEnabled: Bool = false) -> Double {
        guard isEnabled else {
            return 1.0
        }
        if respectReduceMotion && reduceMotionEnabled {
            return 1.0
        }
        if emphasizeHighValueMerges && mergedValue >= 256 {
            return style.scaleFactor + 0.04
        }
        return style.scaleFactor
    }

    public var statusLabel: String {
        guard isEnabled else {
            return "Off"
        }
        var suffixes: [String] = []
        if respectReduceMotion {
            suffixes.append("motion-safe")
        }
        if emphasizeHighValueMerges {
            suffixes.append("high-tile")
        }
        if suffixes.isEmpty {
            return style.displayName
        }
        return "\(style.displayName) (\(suffixes.joined(separator: ", ")))"
    }
}

public enum TileMergePulsePresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Saved tile merge pulse preset could not be read. Reset to defaults to continue."
        case .saveFailed:
            return "Could not save tile merge pulse preset changes. Please try again."
        }
    }
}

public protocol TileMergePulsePresetStore {
    func load() throws -> TileMergePulsePresetSnapshot
    func save(_ snapshot: TileMergePulsePresetSnapshot) throws
    func clear()
}

public final class InMemoryTileMergePulsePresetStore: TileMergePulsePresetStore {
    private var snapshot: TileMergePulsePresetSnapshot

    public init(initialSnapshot: TileMergePulsePresetSnapshot = TileMergePulsePresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> TileMergePulsePresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: TileMergePulsePresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = TileMergePulsePresetSnapshot()
    }
}

public final class UserDefaultsTileMergePulsePresetStore: TileMergePulsePresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.tile_merge_pulse_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> TileMergePulsePresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return TileMergePulsePresetSnapshot()
        }
        do {
            return try decoder.decode(TileMergePulsePresetSnapshot.self, from: data)
        } catch {
            throw TileMergePulsePresetError.corruptedData
        }
    }

    public func save(_ snapshot: TileMergePulsePresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw TileMergePulsePresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class TileMergePulsePresetController {
    private let store: TileMergePulsePresetStore
    public private(set) var snapshot: TileMergePulsePresetSnapshot
    public private(set) var lastError: TileMergePulsePresetError?

    public init(store: TileMergePulsePresetStore = InMemoryTileMergePulsePresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as TileMergePulsePresetError {
            self.snapshot = TileMergePulsePresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = TileMergePulsePresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectStyle(_ style: TileMergePulseOption) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.style != style else {
            return false
        }
        let next = TileMergePulsePresetSnapshot(
            style: style,
            respectReduceMotion: snapshot.respectReduceMotion,
            emphasizeHighValueMerges: snapshot.emphasizeHighValueMerges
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
        let next = TileMergePulsePresetSnapshot(
            style: snapshot.style,
            respectReduceMotion: enabled,
            emphasizeHighValueMerges: snapshot.emphasizeHighValueMerges
        )
        return persist(next)
    }

    @discardableResult
    public func setEmphasizeHighValueMerges(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.isEnabled else {
            return false
        }
        guard snapshot.emphasizeHighValueMerges != enabled else {
            return false
        }
        let next = TileMergePulsePresetSnapshot(
            style: snapshot.style,
            respectReduceMotion: snapshot.respectReduceMotion,
            emphasizeHighValueMerges: enabled
        )
        return persist(next)
    }

    public func reset() {
        store.clear()
        snapshot = TileMergePulsePresetSnapshot()
        lastError = nil
    }

    private func persist(_ next: TileMergePulsePresetSnapshot) -> Bool {
        do {
            try store.save(next)
            snapshot = next
            lastError = nil
            return true
        } catch let error as TileMergePulsePresetError {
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

public enum TileMergePulsePresetVisualState: Equatable, Sendable {
    case staticTile
    case subtle
    case energetic
}

@available(macOS 11.0, iOS 14.0, *)
public struct TileMergePulsePresetCardView: View {
    public let snapshot: TileMergePulsePresetSnapshot
    public let onSelectStyle: ((TileMergePulseOption) -> Void)?
    public let onToggleRespectReduceMotion: (() -> Void)?
    public let onToggleEmphasizeHighValueMerges: (() -> Void)?

    public init(
        snapshot: TileMergePulsePresetSnapshot,
        onSelectStyle: ((TileMergePulseOption) -> Void)? = nil,
        onToggleRespectReduceMotion: (() -> Void)? = nil,
        onToggleEmphasizeHighValueMerges: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectStyle = onSelectStyle
        self.onToggleRespectReduceMotion = onToggleRespectReduceMotion
        self.onToggleEmphasizeHighValueMerges = onToggleEmphasizeHighValueMerges
    }

    public var visualState: TileMergePulsePresetVisualState {
        switch snapshot.style {
        case .off:
            return .staticTile
        case .gentle:
            return .subtle
        case .crisp, .bold:
            return .energetic
        }
    }

    public var motionSafeButtonLabel: String {
        guard snapshot.isEnabled else {
            return "Motion-Safe: Disabled"
        }
        return snapshot.respectReduceMotion ? "Motion-Safe: On" : "Motion-Safe: Off"
    }

    public var highValueBoostButtonLabel: String {
        guard snapshot.isEnabled else {
            return "High-Tile Boost: Disabled"
        }
        return snapshot.emphasizeHighValueMerges ? "High-Tile Boost: On" : "High-Tile Boost: Off"
    }

    public var accessibilitySummary: String {
        var parts = ["Tile merge pulse: \(snapshot.statusLabel)"]
        guard snapshot.isEnabled else {
            return parts[0]
        }
        if snapshot.respectReduceMotion {
            parts.append("Reduce Motion respected")
        }
        if snapshot.emphasizeHighValueMerges {
            parts.append("High-value merges emphasized")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Tile Merge Pulse")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(TileMergePulseOption.allCases, id: \.self) { style in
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
                Button(action: { onToggleEmphasizeHighValueMerges?() }) {
                    Text(highValueBoostButtonLabel)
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
public struct TileMergePulsePresetErrorBannerView: View {
    public let error: TileMergePulsePresetError
    public let onReset: (() -> Void)?

    public init(error: TileMergePulsePresetError, onReset: (() -> Void)? = nil) {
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
