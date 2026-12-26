import Foundation

public enum MoveHistoryLayoutMode: String, Codable, Equatable, Sendable, CaseIterable {
    case compact
    case standard
    case detailed

    public var displayName: String {
        switch self {
        case .compact:
            return "Compact"
        case .standard:
            return "Standard"
        case .detailed:
            return "Detailed"
        }
    }

    public var rowHeightPoints: Double {
        switch self {
        case .compact:
            return 24.0
        case .standard:
            return 34.0
        case .detailed:
            return 48.0
        }
    }
}

public struct MoveHistoryDensitySnapshot: Codable, Equatable, Sendable {
    public static let allowedMaxVisibleEntries: [Int] = [5, 10, 20, 50]
    public static let defaultMaxVisibleEntries: Int = 10

    public let layoutMode: MoveHistoryLayoutMode
    public let maxVisibleEntries: Int
    public let showDirectionArrows: Bool

    public init(
        layoutMode: MoveHistoryLayoutMode = .standard,
        maxVisibleEntries: Int = defaultMaxVisibleEntries,
        showDirectionArrows: Bool = true
    ) {
        self.layoutMode = layoutMode
        if Self.allowedMaxVisibleEntries.contains(maxVisibleEntries) {
            self.maxVisibleEntries = maxVisibleEntries
        } else {
            self.maxVisibleEntries = Self.defaultMaxVisibleEntries
        }
        self.showDirectionArrows = showDirectionArrows
    }

    public var statusLabel: String {
        let arrowSuffix = showDirectionArrows ? ", arrows" : ""
        return "\(layoutMode.displayName) (\(maxVisibleEntries) rows\(arrowSuffix))"
    }
}

public enum MoveHistoryDensityError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Move history density settings could not be loaded."
        case .saveFailed:
            return "Move history density settings could not be saved."
        }
    }
}

public protocol MoveHistoryDensityStore {
    func load() throws -> MoveHistoryDensitySnapshot
    func save(_ snapshot: MoveHistoryDensitySnapshot) throws
    func clear()
}

public final class InMemoryMoveHistoryDensityStore: MoveHistoryDensityStore {
    private var snapshot: MoveHistoryDensitySnapshot

    public init(initialSnapshot: MoveHistoryDensitySnapshot = MoveHistoryDensitySnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> MoveHistoryDensitySnapshot {
        snapshot
    }

    public func save(_ snapshot: MoveHistoryDensitySnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = MoveHistoryDensitySnapshot()
    }
}

public final class UserDefaultsMoveHistoryDensityStore: MoveHistoryDensityStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.move_history_density.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> MoveHistoryDensitySnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return MoveHistoryDensitySnapshot()
        }
        let decoded: MoveHistoryDensitySnapshot
        do {
            decoded = try decoder.decode(MoveHistoryDensitySnapshot.self, from: data)
        } catch {
            throw MoveHistoryDensityError.corruptedData
        }
        guard let rawObject = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let rawMax = rawObject["maxVisibleEntries"] as? Int,
              MoveHistoryDensitySnapshot.allowedMaxVisibleEntries.contains(rawMax) else {
            throw MoveHistoryDensityError.corruptedData
        }
        return decoded
    }

    public func save(_ snapshot: MoveHistoryDensitySnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw MoveHistoryDensityError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class MoveHistoryDensityController {
    private let store: MoveHistoryDensityStore
    public private(set) var snapshot: MoveHistoryDensitySnapshot
    public private(set) var lastError: MoveHistoryDensityError?

    public init(store: MoveHistoryDensityStore = InMemoryMoveHistoryDensityStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as MoveHistoryDensityError {
            self.snapshot = MoveHistoryDensitySnapshot()
            self.lastError = error
        } catch {
            self.snapshot = MoveHistoryDensitySnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectLayoutMode(_ mode: MoveHistoryLayoutMode) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.layoutMode != mode else {
            return false
        }
        return persist(MoveHistoryDensitySnapshot(
            layoutMode: mode,
            maxVisibleEntries: snapshot.maxVisibleEntries,
            showDirectionArrows: snapshot.showDirectionArrows
        ))
    }

    @discardableResult
    public func selectMaxVisibleEntries(_ count: Int) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard MoveHistoryDensitySnapshot.allowedMaxVisibleEntries.contains(count) else {
            return false
        }
        guard snapshot.maxVisibleEntries != count else {
            return false
        }
        return persist(MoveHistoryDensitySnapshot(
            layoutMode: snapshot.layoutMode,
            maxVisibleEntries: count,
            showDirectionArrows: snapshot.showDirectionArrows
        ))
    }

    @discardableResult
    public func setShowDirectionArrows(_ show: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.showDirectionArrows != show else {
            return false
        }
        return persist(MoveHistoryDensitySnapshot(
            layoutMode: snapshot.layoutMode,
            maxVisibleEntries: snapshot.maxVisibleEntries,
            showDirectionArrows: show
        ))
    }

    public func reset() {
        store.clear()
        snapshot = MoveHistoryDensitySnapshot()
        lastError = nil
    }

    private func persist(_ updated: MoveHistoryDensitySnapshot) -> Bool {
        do {
            try store.save(updated)
            snapshot = updated
            lastError = nil
            return true
        } catch let error as MoveHistoryDensityError {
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
public enum MoveHistoryDensityVisualState: Equatable, Sendable {
    case compact
    case standard
    case detailed
}

@available(macOS 11.0, iOS 14.0, *)
public struct MoveHistoryDensityCardView: View {
    public let snapshot: MoveHistoryDensitySnapshot
    public let onSelectLayoutMode: ((MoveHistoryLayoutMode) -> Void)?
    public let onSelectMaxEntries: ((Int) -> Void)?
    public let onToggleDirectionArrows: (() -> Void)?

    public init(
        snapshot: MoveHistoryDensitySnapshot,
        onSelectLayoutMode: ((MoveHistoryLayoutMode) -> Void)? = nil,
        onSelectMaxEntries: ((Int) -> Void)? = nil,
        onToggleDirectionArrows: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectLayoutMode = onSelectLayoutMode
        self.onSelectMaxEntries = onSelectMaxEntries
        self.onToggleDirectionArrows = onToggleDirectionArrows
    }

    public var visualState: MoveHistoryDensityVisualState {
        switch snapshot.layoutMode {
        case .compact:
            return .compact
        case .standard:
            return .standard
        case .detailed:
            return .detailed
        }
    }

    public var accessibilitySummary: String {
        var parts = ["Move history density: \(snapshot.statusLabel)"]
        if snapshot.showDirectionArrows {
            parts.append("Direction arrows shown")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Move History Density")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(MoveHistoryLayoutMode.allCases, id: \.self) { mode in
                    Button(action: { onSelectLayoutMode?(mode) }) {
                        Text(mode.displayName)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                    }
                }
            }

            HStack(spacing: 6) {
                ForEach(MoveHistoryDensitySnapshot.allowedMaxVisibleEntries, id: \.self) { count in
                    Button(action: { onSelectMaxEntries?(count) }) {
                        Text("\(count)")
                            .font(.caption2)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 3)
                    }
                }
            }

            Button(action: { onToggleDirectionArrows?() }) {
                Text(snapshot.showDirectionArrows ? "Arrows: On" : "Arrows: Off")
                    .font(.caption)
            }
        }
        .padding(12)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilitySummary)
    }
}

@available(macOS 11.0, iOS 14.0, *)
public struct MoveHistoryDensityErrorBannerView: View {
    public let error: MoveHistoryDensityError
    public let onReset: (() -> Void)?

    public init(error: MoveHistoryDensityError, onReset: (() -> Void)? = nil) {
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
