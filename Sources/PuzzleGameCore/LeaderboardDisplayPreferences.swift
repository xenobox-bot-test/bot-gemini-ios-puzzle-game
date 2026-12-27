import Foundation

public enum LeaderboardDisplayBounds {
    public static let minRowsPerPage: Int = 5
    public static let maxRowsPerPage: Int = 50

    public static func isValidRowsPerPage(_ value: Int) -> Bool {
        value >= minRowsPerPage && value <= maxRowsPerPage
    }
}

public enum LeaderboardScope: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case friends
    case regional
    case global

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .friends:
            return "Friends"
        case .regional:
            return "Regional"
        case .global:
            return "Global"
        }
    }
}

public enum LeaderboardPeriod: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case daily
    case weekly
    case allTime

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .daily:
            return "Daily"
        case .weekly:
            return "Weekly"
        case .allTime:
            return "All Time"
        }
    }
}

public struct LeaderboardDisplayPreferencesSnapshot: Codable, Equatable, Sendable {
    public let defaultScope: LeaderboardScope
    public let defaultPeriod: LeaderboardPeriod
    public let highlightOwnRank: Bool
    public let showAnonymousInitials: Bool
    public let rowsPerPage: Int

    public init(
        defaultScope: LeaderboardScope = .friends,
        defaultPeriod: LeaderboardPeriod = .weekly,
        highlightOwnRank: Bool = true,
        showAnonymousInitials: Bool = false,
        rowsPerPage: Int = 20
    ) {
        self.defaultScope = defaultScope
        self.defaultPeriod = defaultPeriod
        self.highlightOwnRank = highlightOwnRank
        self.showAnonymousInitials = showAnonymousInitials
        self.rowsPerPage = Swift.min(
            LeaderboardDisplayBounds.maxRowsPerPage,
            Swift.max(LeaderboardDisplayBounds.minRowsPerPage, rowsPerPage)
        )
    }

    private enum CodingKeys: String, CodingKey {
        case defaultScope
        case defaultPeriod
        case highlightOwnRank
        case showAnonymousInitials
        case rowsPerPage
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let decodedRows = try container.decode(Int.self, forKey: .rowsPerPage)
        guard LeaderboardDisplayBounds.isValidRowsPerPage(decodedRows) else {
            throw DecodingError.dataCorruptedError(
                forKey: .rowsPerPage,
                in: container,
                debugDescription: "rowsPerPage must be between 5 and 50"
            )
        }
        self.defaultScope = try container.decode(LeaderboardScope.self, forKey: .defaultScope)
        self.defaultPeriod = try container.decode(LeaderboardPeriod.self, forKey: .defaultPeriod)
        self.highlightOwnRank = try container.decode(Bool.self, forKey: .highlightOwnRank)
        self.showAnonymousInitials = try container.decode(Bool.self, forKey: .showAnonymousInitials)
        self.rowsPerPage = decodedRows
    }

    public static let `default` = LeaderboardDisplayPreferencesSnapshot()

    public func effectiveVisibleRows(totalEntries: Int) -> Int {
        guard totalEntries > 0 else {
            return 0
        }
        return Swift.min(totalEntries, rowsPerPage)
    }

    public func formattedDisplayName(for name: String) -> String {
        let parts = name
            .split(whereSeparator: { $0.isWhitespace })
            .map(String.init)
        guard !parts.isEmpty else {
            return "Player"
        }
        guard showAnonymousInitials else {
            return parts.joined(separator: " ")
        }
        return parts.compactMap { $0.first.map { "\($0)." } }.joined()
    }
}

public enum LeaderboardDisplayPreferencesError: Error, Equatable, Sendable {
    case loadFailed(String)
    case saveFailed(String)
    case corruptedData(String)

    public var message: String {
        switch self {
        case .loadFailed(let detail):
            return "Failed to load leaderboard preferences: \(detail)"
        case .saveFailed(let detail):
            return "Failed to save leaderboard preferences: \(detail)"
        case .corruptedData(let detail):
            return "Leaderboard preferences were corrupted: \(detail)"
        }
    }
}

public protocol LeaderboardDisplayPreferencesStore: AnyObject {
    func load() throws -> LeaderboardDisplayPreferencesSnapshot?
    func save(_ snapshot: LeaderboardDisplayPreferencesSnapshot) throws
    func clear() throws
}

public final class InMemoryLeaderboardDisplayPreferencesStore: LeaderboardDisplayPreferencesStore {
    public private(set) var storedSnapshot: LeaderboardDisplayPreferencesSnapshot?
    public private(set) var saveCallCount: Int = 0
    public private(set) var clearCallCount: Int = 0
    public var forcedLoadError: LeaderboardDisplayPreferencesError?
    public var forcedSaveError: LeaderboardDisplayPreferencesError?

    public init(initialSnapshot: LeaderboardDisplayPreferencesSnapshot? = nil) {
        self.storedSnapshot = initialSnapshot
    }

    public func load() throws -> LeaderboardDisplayPreferencesSnapshot? {
        if let forcedLoadError {
            throw forcedLoadError
        }
        return storedSnapshot
    }

    public func save(_ snapshot: LeaderboardDisplayPreferencesSnapshot) throws {
        if let forcedSaveError {
            throw forcedSaveError
        }
        saveCallCount += 1
        storedSnapshot = snapshot
    }

    public func clear() throws {
        clearCallCount += 1
        storedSnapshot = nil
    }
}

public final class UserDefaultsLeaderboardDisplayPreferencesStore: LeaderboardDisplayPreferencesStore {
    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = "com.puzzlegame.leaderboardDisplayPreferences.v1"
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() throws -> LeaderboardDisplayPreferencesSnapshot? {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return nil
        }
        do {
            return try decoder.decode(LeaderboardDisplayPreferencesSnapshot.self, from: data)
        } catch {
            throw LeaderboardDisplayPreferencesError.corruptedData(error.localizedDescription)
        }
    }

    public func save(_ snapshot: LeaderboardDisplayPreferencesSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: storageKey)
        } catch {
            throw LeaderboardDisplayPreferencesError.saveFailed(error.localizedDescription)
        }
    }

    public func clear() throws {
        userDefaults.removeObject(forKey: storageKey)
    }
}

@MainActor
public final class LeaderboardDisplayPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: LeaderboardDisplayPreferencesSnapshot
    @Published public private(set) var error: LeaderboardDisplayPreferencesError?

    private let store: LeaderboardDisplayPreferencesStore

    public init(store: LeaderboardDisplayPreferencesStore) {
        self.store = store
        do {
            if let loaded = try store.load() {
                self.snapshot = loaded
                self.error = nil
            } else {
                self.snapshot = .default
                self.error = nil
            }
        } catch let prefError as LeaderboardDisplayPreferencesError {
            self.snapshot = .default
            self.error = prefError
        } catch {
            self.snapshot = .default
            self.error = .loadFailed(error.localizedDescription)
        }
    }

    @discardableResult
    public func setDefaultScope(_ scope: LeaderboardScope) -> Bool {
        apply(
            LeaderboardDisplayPreferencesSnapshot(
                defaultScope: scope,
                defaultPeriod: snapshot.defaultPeriod,
                highlightOwnRank: snapshot.highlightOwnRank,
                showAnonymousInitials: snapshot.showAnonymousInitials,
                rowsPerPage: snapshot.rowsPerPage
            )
        )
    }

    @discardableResult
    public func setDefaultPeriod(_ period: LeaderboardPeriod) -> Bool {
        apply(
            LeaderboardDisplayPreferencesSnapshot(
                defaultScope: snapshot.defaultScope,
                defaultPeriod: period,
                highlightOwnRank: snapshot.highlightOwnRank,
                showAnonymousInitials: snapshot.showAnonymousInitials,
                rowsPerPage: snapshot.rowsPerPage
            )
        )
    }

    @discardableResult
    public func setHighlightOwnRank(_ highlight: Bool) -> Bool {
        apply(
            LeaderboardDisplayPreferencesSnapshot(
                defaultScope: snapshot.defaultScope,
                defaultPeriod: snapshot.defaultPeriod,
                highlightOwnRank: highlight,
                showAnonymousInitials: snapshot.showAnonymousInitials,
                rowsPerPage: snapshot.rowsPerPage
            )
        )
    }

    @discardableResult
    public func setShowAnonymousInitials(_ showInitials: Bool) -> Bool {
        apply(
            LeaderboardDisplayPreferencesSnapshot(
                defaultScope: snapshot.defaultScope,
                defaultPeriod: snapshot.defaultPeriod,
                highlightOwnRank: snapshot.highlightOwnRank,
                showAnonymousInitials: showInitials,
                rowsPerPage: snapshot.rowsPerPage
            )
        )
    }

    @discardableResult
    public func setRowsPerPage(_ rows: Int) -> Bool {
        apply(
            LeaderboardDisplayPreferencesSnapshot(
                defaultScope: snapshot.defaultScope,
                defaultPeriod: snapshot.defaultPeriod,
                highlightOwnRank: snapshot.highlightOwnRank,
                showAnonymousInitials: snapshot.showAnonymousInitials,
                rowsPerPage: rows
            )
        )
    }

    @discardableResult
    public func reset() -> Bool {
        do {
            try store.clear()
            snapshot = .default
            error = nil
            return true
        } catch let prefError as LeaderboardDisplayPreferencesError {
            error = prefError
            return false
        } catch {
            self.error = .saveFailed(error.localizedDescription)
            return false
        }
    }

    public func clearError() {
        error = nil
    }

    private func apply(_ candidate: LeaderboardDisplayPreferencesSnapshot) -> Bool {
        if candidate == snapshot {
            return true
        }
        do {
            try store.save(candidate)
            snapshot = candidate
            error = nil
            return true
        } catch let prefError as LeaderboardDisplayPreferencesError {
            error = prefError
            return false
        } catch {
            self.error = .saveFailed(error.localizedDescription)
            return false
        }
    }
}

#if canImport(SwiftUI)
import SwiftUI

public struct LeaderboardDisplayPreferencesErrorBannerView: View {
    public let error: LeaderboardDisplayPreferencesError
    public let onReset: () -> Void

    public init(error: LeaderboardDisplayPreferencesError, onReset: @escaping () -> Void) {
        self.error = error
        self.onReset = onReset
    }

    public var body: some View {
        HStack(alignment: .center, spacing: 12) {
            Text(error.message)
                .font(.footnote)
                .foregroundColor(.red)
            Spacer()
            Button("Reset", action: onReset)
                .font(.footnote.weight(.semibold))
        }
        .padding(10)
        .background(Color.red.opacity(0.08))
        .cornerRadius(8)
    }
}

public struct LeaderboardDisplayPreferencesCardView: View {
    @ObservedObject private var controller: LeaderboardDisplayPreferencesController

    public init(controller: LeaderboardDisplayPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let error = controller.error {
                LeaderboardDisplayPreferencesErrorBannerView(error: error) {
                    _ = controller.reset()
                }
            }
            Picker(
                "Default Scope",
                selection: Binding(
                    get: { controller.snapshot.defaultScope },
                    set: { _ = controller.setDefaultScope($0) }
                )
            ) {
                ForEach(LeaderboardScope.allCases) { scope in
                    Text(scope.displayName).tag(scope)
                }
            }
            Picker(
                "Default Period",
                selection: Binding(
                    get: { controller.snapshot.defaultPeriod },
                    set: { _ = controller.setDefaultPeriod($0) }
                )
            ) {
                ForEach(LeaderboardPeriod.allCases) { period in
                    Text(period.displayName).tag(period)
                }
            }
            Stepper(
                "Rows Per Page: \(controller.snapshot.rowsPerPage)",
                value: Binding(
                    get: { controller.snapshot.rowsPerPage },
                    set: { _ = controller.setRowsPerPage($0) }
                ),
                in: LeaderboardDisplayBounds.minRowsPerPage...LeaderboardDisplayBounds.maxRowsPerPage,
                step: 5
            )
            Toggle(
                "Highlight Own Rank",
                isOn: Binding(
                    get: { controller.snapshot.highlightOwnRank },
                    set: { _ = controller.setHighlightOwnRank($0) }
                )
            )
            Toggle(
                "Show Anonymous Initials",
                isOn: Binding(
                    get: { controller.snapshot.showAnonymousInitials },
                    set: { _ = controller.setShowAnonymousInitials($0) }
                )
            )
        }
    }
}
#endif
