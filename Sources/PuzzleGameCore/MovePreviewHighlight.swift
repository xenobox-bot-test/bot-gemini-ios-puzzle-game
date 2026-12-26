import Foundation

public enum MovePreviewIntensity: String, Codable, Equatable, Sendable, CaseIterable {
    case off
    case subtle
    case bright

    public var displayName: String {
        switch self {
        case .off:
            return "Off"
        case .subtle:
            return "Subtle"
        case .bright:
            return "Bright"
        }
    }

    public var highlightOpacity: Double {
        switch self {
        case .off:
            return 0.0
        case .subtle:
            return 0.25
        case .bright:
            return 0.65
        }
    }
}

public struct MovePreviewHighlightSnapshot: Codable, Equatable, Sendable {
    public let intensity: MovePreviewIntensity
    public let highlightMergeTargets: Bool
    public let highlightEmptyDestinations: Bool

    public init(
        intensity: MovePreviewIntensity = .subtle,
        highlightMergeTargets: Bool = true,
        highlightEmptyDestinations: Bool = false
    ) {
        self.intensity = intensity
        self.highlightMergeTargets = highlightMergeTargets
        self.highlightEmptyDestinations = highlightEmptyDestinations
    }

    public var isActive: Bool {
        intensity != .off && (highlightMergeTargets || highlightEmptyDestinations)
    }

    public var statusLabel: String {
        guard intensity != .off else {
            return "Off"
        }
        var targets: [String] = []
        if highlightMergeTargets {
            targets.append("merges")
        }
        if highlightEmptyDestinations {
            targets.append("slots")
        }
        guard !targets.isEmpty else {
            return "\(intensity.displayName) (none)"
        }
        return "\(intensity.displayName) (\(targets.joined(separator: ", ")))"
    }
}

public enum MovePreviewHighlightError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Move preview highlight settings could not be loaded."
        case .saveFailed:
            return "Move preview highlight settings could not be saved."
        }
    }
}

public protocol MovePreviewHighlightStore {
    func load() throws -> MovePreviewHighlightSnapshot
    func save(_ snapshot: MovePreviewHighlightSnapshot) throws
    func clear()
}

public final class InMemoryMovePreviewHighlightStore: MovePreviewHighlightStore {
    private var snapshot: MovePreviewHighlightSnapshot

    public init(initialSnapshot: MovePreviewHighlightSnapshot = MovePreviewHighlightSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> MovePreviewHighlightSnapshot {
        snapshot
    }

    public func save(_ snapshot: MovePreviewHighlightSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = MovePreviewHighlightSnapshot()
    }
}

public final class UserDefaultsMovePreviewHighlightStore: MovePreviewHighlightStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.move_preview_highlight.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> MovePreviewHighlightSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return MovePreviewHighlightSnapshot()
        }
        do {
            return try decoder.decode(MovePreviewHighlightSnapshot.self, from: data)
        } catch {
            throw MovePreviewHighlightError.corruptedData
        }
    }

    public func save(_ snapshot: MovePreviewHighlightSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw MovePreviewHighlightError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class MovePreviewHighlightController {
    private let store: MovePreviewHighlightStore
    public private(set) var snapshot: MovePreviewHighlightSnapshot
    public private(set) var lastError: MovePreviewHighlightError?

    public init(store: MovePreviewHighlightStore = InMemoryMovePreviewHighlightStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as MovePreviewHighlightError {
            self.snapshot = MovePreviewHighlightSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = MovePreviewHighlightSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectIntensity(_ intensity: MovePreviewIntensity) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.intensity != intensity else {
            return false
        }
        return persist(MovePreviewHighlightSnapshot(
            intensity: intensity,
            highlightMergeTargets: snapshot.highlightMergeTargets,
            highlightEmptyDestinations: snapshot.highlightEmptyDestinations
        ))
    }

    @discardableResult
    public func setHighlightMergeTargets(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.highlightMergeTargets != enabled else {
            return false
        }
        return persist(MovePreviewHighlightSnapshot(
            intensity: snapshot.intensity,
            highlightMergeTargets: enabled,
            highlightEmptyDestinations: snapshot.highlightEmptyDestinations
        ))
    }

    @discardableResult
    public func setHighlightEmptyDestinations(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.highlightEmptyDestinations != enabled else {
            return false
        }
        return persist(MovePreviewHighlightSnapshot(
            intensity: snapshot.intensity,
            highlightMergeTargets: snapshot.highlightMergeTargets,
            highlightEmptyDestinations: enabled
        ))
    }

    public func reset() {
        store.clear()
        snapshot = MovePreviewHighlightSnapshot()
        lastError = nil
    }

    private func persist(_ updated: MovePreviewHighlightSnapshot) -> Bool {
        do {
            try store.save(updated)
            snapshot = updated
            lastError = nil
            return true
        } catch let error as MovePreviewHighlightError {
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
public enum MovePreviewHighlightVisualState: Equatable, Sendable {
    case inactive
    case subtle
    case bright
}

@available(macOS 11.0, iOS 14.0, *)
public struct MovePreviewHighlightCardView: View {
    public let snapshot: MovePreviewHighlightSnapshot
    public let onSelectIntensity: ((MovePreviewIntensity) -> Void)?
    public let onToggleMergeTargets: (() -> Void)?
    public let onToggleEmptyDestinations: (() -> Void)?

    public init(
        snapshot: MovePreviewHighlightSnapshot,
        onSelectIntensity: ((MovePreviewIntensity) -> Void)? = nil,
        onToggleMergeTargets: (() -> Void)? = nil,
        onToggleEmptyDestinations: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectIntensity = onSelectIntensity
        self.onToggleMergeTargets = onToggleMergeTargets
        self.onToggleEmptyDestinations = onToggleEmptyDestinations
    }

    public var visualState: MovePreviewHighlightVisualState {
        guard snapshot.isActive else {
            return .inactive
        }
        return snapshot.intensity == .bright ? .bright : .subtle
    }

    public var accessibilitySummary: String {
        var parts = ["Move preview highlight: \(snapshot.statusLabel)"]
        guard snapshot.intensity != .off else {
            return parts[0]
        }
        if snapshot.highlightMergeTargets {
            parts.append("Merge targets highlighted")
        }
        if snapshot.highlightEmptyDestinations {
            parts.append("Empty destinations highlighted")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Move Preview Highlight")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(MovePreviewIntensity.allCases, id: \.self) { intensity in
                    Button(action: { onSelectIntensity?(intensity) }) {
                        Text(intensity.displayName)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 8) {
                Button(action: { onToggleMergeTargets?() }) {
                    Text(snapshot.highlightMergeTargets ? "Merges: On" : "Merges: Off")
                        .font(.caption)
                }
                Button(action: { onToggleEmptyDestinations?() }) {
                    Text(snapshot.highlightEmptyDestinations ? "Slots: On" : "Slots: Off")
                        .font(.caption)
                }
            }
        }
        .padding(12)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilitySummary)
    }
}

@available(macOS 11.0, iOS 14.0, *)
public struct MovePreviewHighlightErrorBannerView: View {
    public let error: MovePreviewHighlightError
    public let onReset: (() -> Void)?

    public init(error: MovePreviewHighlightError, onReset: (() -> Void)? = nil) {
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
