import Foundation

public enum PauseOverlayBackdrop: String, Codable, Equatable, Sendable, CaseIterable {
    case dimmed
    case frosted
    case solid

    public var displayName: String {
        switch self {
        case .dimmed:
            return "Dimmed"
        case .frosted:
            return "Frosted"
        case .solid:
            return "Solid"
        }
    }

    public var backdropOpacity: Double {
        switch self {
        case .dimmed:
            return 0.55
        case .frosted:
            return 0.75
        case .solid:
            return 1.0
        }
    }
}

public struct PauseOverlayStyleSnapshot: Codable, Equatable, Sendable {
    public let backdrop: PauseOverlayBackdrop
    public let hideBoardTiles: Bool
    public let showSessionSummary: Bool

    public init(
        backdrop: PauseOverlayBackdrop = .frosted,
        hideBoardTiles: Bool = true,
        showSessionSummary: Bool = true
    ) {
        self.backdrop = backdrop
        self.hideBoardTiles = hideBoardTiles
        self.showSessionSummary = showSessionSummary
    }

    public var statusLabel: String {
        var flags: [String] = []
        if hideBoardTiles {
            flags.append("tiles hidden")
        }
        if showSessionSummary {
            flags.append("summary")
        }
        guard !flags.isEmpty else {
            return backdrop.displayName
        }
        return "\(backdrop.displayName) (\(flags.joined(separator: ", ")))"
    }
}

public enum PauseOverlayStyleError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Pause overlay style settings could not be loaded."
        case .saveFailed:
            return "Pause overlay style settings could not be saved."
        }
    }
}

public protocol PauseOverlayStyleStore {
    func load() throws -> PauseOverlayStyleSnapshot
    func save(_ snapshot: PauseOverlayStyleSnapshot) throws
    func clear()
}

public final class InMemoryPauseOverlayStyleStore: PauseOverlayStyleStore {
    private var snapshot: PauseOverlayStyleSnapshot

    public init(initialSnapshot: PauseOverlayStyleSnapshot = PauseOverlayStyleSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> PauseOverlayStyleSnapshot {
        snapshot
    }

    public func save(_ snapshot: PauseOverlayStyleSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = PauseOverlayStyleSnapshot()
    }
}

public final class UserDefaultsPauseOverlayStyleStore: PauseOverlayStyleStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.pause_overlay_style.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> PauseOverlayStyleSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return PauseOverlayStyleSnapshot()
        }
        do {
            return try decoder.decode(PauseOverlayStyleSnapshot.self, from: data)
        } catch {
            throw PauseOverlayStyleError.corruptedData
        }
    }

    public func save(_ snapshot: PauseOverlayStyleSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw PauseOverlayStyleError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class PauseOverlayStyleController {
    private let store: PauseOverlayStyleStore
    public private(set) var snapshot: PauseOverlayStyleSnapshot
    public private(set) var lastError: PauseOverlayStyleError?

    public init(store: PauseOverlayStyleStore = InMemoryPauseOverlayStyleStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as PauseOverlayStyleError {
            self.snapshot = PauseOverlayStyleSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = PauseOverlayStyleSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectBackdrop(_ backdrop: PauseOverlayBackdrop) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.backdrop != backdrop else {
            return false
        }
        return persist(PauseOverlayStyleSnapshot(
            backdrop: backdrop,
            hideBoardTiles: snapshot.hideBoardTiles,
            showSessionSummary: snapshot.showSessionSummary
        ))
    }

    @discardableResult
    public func setHideBoardTiles(_ hide: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.hideBoardTiles != hide else {
            return false
        }
        return persist(PauseOverlayStyleSnapshot(
            backdrop: snapshot.backdrop,
            hideBoardTiles: hide,
            showSessionSummary: snapshot.showSessionSummary
        ))
    }

    @discardableResult
    public func setShowSessionSummary(_ show: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.showSessionSummary != show else {
            return false
        }
        return persist(PauseOverlayStyleSnapshot(
            backdrop: snapshot.backdrop,
            hideBoardTiles: snapshot.hideBoardTiles,
            showSessionSummary: show
        ))
    }

    public func reset() {
        store.clear()
        snapshot = PauseOverlayStyleSnapshot()
        lastError = nil
    }

    private func persist(_ updated: PauseOverlayStyleSnapshot) -> Bool {
        do {
            try store.save(updated)
            snapshot = updated
            lastError = nil
            return true
        } catch let error as PauseOverlayStyleError {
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
public enum PauseOverlayStyleVisualState: Equatable, Sendable {
    case translucent
    case frosted
    case opaque
}

@available(macOS 11.0, iOS 14.0, *)
public struct PauseOverlayStyleCardView: View {
    public let snapshot: PauseOverlayStyleSnapshot
    public let onSelectBackdrop: ((PauseOverlayBackdrop) -> Void)?
    public let onToggleHideBoardTiles: (() -> Void)?
    public let onToggleShowSessionSummary: (() -> Void)?

    public init(
        snapshot: PauseOverlayStyleSnapshot,
        onSelectBackdrop: ((PauseOverlayBackdrop) -> Void)? = nil,
        onToggleHideBoardTiles: (() -> Void)? = nil,
        onToggleShowSessionSummary: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectBackdrop = onSelectBackdrop
        self.onToggleHideBoardTiles = onToggleHideBoardTiles
        self.onToggleShowSessionSummary = onToggleShowSessionSummary
    }

    public var visualState: PauseOverlayStyleVisualState {
        switch snapshot.backdrop {
        case .dimmed:
            return .translucent
        case .frosted:
            return .frosted
        case .solid:
            return .opaque
        }
    }

    public var accessibilitySummary: String {
        var parts = ["Pause overlay style: \(snapshot.statusLabel)"]
        if snapshot.hideBoardTiles {
            parts.append("Board tiles hidden while paused")
        }
        if snapshot.showSessionSummary {
            parts.append("Session summary shown")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Pause Overlay")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(PauseOverlayBackdrop.allCases, id: \.self) { backdrop in
                    Button(action: { onSelectBackdrop?(backdrop) }) {
                        Text(backdrop.displayName)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 8) {
                Button(action: { onToggleHideBoardTiles?() }) {
                    Text(snapshot.hideBoardTiles ? "Hide Tiles: On" : "Hide Tiles: Off")
                        .font(.caption)
                }
                Button(action: { onToggleShowSessionSummary?() }) {
                    Text(snapshot.showSessionSummary ? "Summary: On" : "Summary: Off")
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
public struct PauseOverlayStyleErrorBannerView: View {
    public let error: PauseOverlayStyleError
    public let onReset: (() -> Void)?

    public init(error: PauseOverlayStyleError, onReset: (() -> Void)? = nil) {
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
