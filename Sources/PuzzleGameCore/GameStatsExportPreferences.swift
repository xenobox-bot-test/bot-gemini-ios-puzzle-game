import Foundation

public enum StatsExportFormat: String, Codable, CaseIterable, Equatable, Hashable, Sendable, Identifiable {
    case json
    case csv
    case markdown

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .json:
            return "JSON"
        case .csv:
            return "CSV"
        case .markdown:
            return "Markdown"
        }
    }

    public var fileExtension: String {
        switch self {
        case .json:
            return "json"
        case .csv:
            return "csv"
        case .markdown:
            return "md"
        }
    }
}

public enum StatsExportDateRange: String, Codable, CaseIterable, Equatable, Hashable, Sendable, Identifiable {
    case last7Days
    case last30Days
    case last90Days
    case allTime

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .last7Days:
            return "7 Days"
        case .last30Days:
            return "30 Days"
        case .last90Days:
            return "90 Days"
        case .allTime:
            return "All Time"
        }
    }

    public var dayCount: Int? {
        switch self {
        case .last7Days:
            return 7
        case .last30Days:
            return 30
        case .last90Days:
            return 90
        case .allTime:
            return nil
        }
    }
}

public enum StatsExportSection: String, Codable, CaseIterable, Equatable, Hashable, Sendable, Identifiable {
    case summary
    case dailyStreak
    case highScores
    case achievements

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .summary:
            return "Summary"
        case .dailyStreak:
            return "Daily Streak"
        case .highScores:
            return "High Scores"
        case .achievements:
            return "Achievements"
        }
    }
}

public struct GameStatsExportPreferencesSnapshot: Codable, Equatable, Sendable {
    public let format: StatsExportFormat
    public let dateRange: StatsExportDateRange
    public let includedSections: Set<StatsExportSection>
    public let anonymizePlayerName: Bool
    public let includeMoveTimestamps: Bool

    public init(
        format: StatsExportFormat = .json,
        dateRange: StatsExportDateRange = .last30Days,
        includedSections: Set<StatsExportSection> = Set(StatsExportSection.allCases),
        anonymizePlayerName: Bool = false,
        includeMoveTimestamps: Bool = false
    ) {
        self.format = format
        self.dateRange = dateRange
        self.includedSections = includedSections
        self.anonymizePlayerName = anonymizePlayerName
        self.includeMoveTimestamps = includeMoveTimestamps
    }

    public var isValid: Bool {
        !includedSections.isEmpty
    }

    public func suggestedFilename(prefix: String = "puzzle-stats", dayKey: String) -> String {
        let sanitizedPrefix = prefix
            .lowercased()
            .filter { $0.isLetter || $0.isNumber || $0 == "-" || $0 == "_" }
        let safePrefix = sanitizedPrefix.isEmpty ? "puzzle-stats" : sanitizedPrefix
        let sanitizedDay = dayKey.filter { $0.isNumber || $0 == "-" }
        let suffix = sanitizedDay.isEmpty ? dateRange.rawValue : "\(dateRange.rawValue)-\(sanitizedDay)"
        return "\(safePrefix)-\(suffix).\(format.fileExtension)"
    }
}

public enum GameStatsExportPreferencesError: Error, Equatable, Sendable {
    case emptySectionSelection
    case corruptedData
    case persistenceFailure

    public var message: String {
        switch self {
        case .emptySectionSelection:
            return "Select at least one section to export."
        case .corruptedData:
            return "Saved export preferences are corrupted. Reset to restore editing."
        case .persistenceFailure:
            return "Unable to save export preferences."
        }
    }
}

public protocol GameStatsExportPreferencesStore {
    func load() throws -> GameStatsExportPreferencesSnapshot?
    func save(_ snapshot: GameStatsExportPreferencesSnapshot) throws
    func clear() throws
}

public final class InMemoryGameStatsExportPreferencesStore: GameStatsExportPreferencesStore {
    private var stored: GameStatsExportPreferencesSnapshot?
    public var shouldFailLoad: Bool = false
    public var shouldFailSave: Bool = false
    public var shouldFailClear: Bool = false
    public private(set) var saveCallCount: Int = 0

    public init(initial: GameStatsExportPreferencesSnapshot? = nil) {
        self.stored = initial
    }

    public func load() throws -> GameStatsExportPreferencesSnapshot? {
        if shouldFailLoad {
            throw GameStatsExportPreferencesError.corruptedData
        }
        return stored
    }

    public func save(_ snapshot: GameStatsExportPreferencesSnapshot) throws {
        if shouldFailSave {
            throw GameStatsExportPreferencesError.persistenceFailure
        }
        guard snapshot.isValid else {
            throw GameStatsExportPreferencesError.corruptedData
        }
        stored = snapshot
        saveCallCount += 1
    }

    public func clear() throws {
        if shouldFailClear {
            throw GameStatsExportPreferencesError.persistenceFailure
        }
        stored = nil
    }
}

public final class UserDefaultsGameStatsExportPreferencesStore: GameStatsExportPreferencesStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle.gameStatsExportPreferences.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> GameStatsExportPreferencesSnapshot? {
        guard let data = userDefaults.data(forKey: key) else {
            return nil
        }
        guard let decoded = try? decoder.decode(GameStatsExportPreferencesSnapshot.self, from: data),
              decoded.isValid else {
            throw GameStatsExportPreferencesError.corruptedData
        }
        return decoded
    }

    public func save(_ snapshot: GameStatsExportPreferencesSnapshot) throws {
        guard snapshot.isValid else {
            throw GameStatsExportPreferencesError.corruptedData
        }
        guard let data = try? encoder.encode(snapshot) else {
            throw GameStatsExportPreferencesError.persistenceFailure
        }
        userDefaults.set(data, forKey: key)
    }

    public func clear() throws {
        userDefaults.removeObject(forKey: key)
    }
}

@MainActor
public final class GameStatsExportPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: GameStatsExportPreferencesSnapshot
    @Published public private(set) var lastError: GameStatsExportPreferencesError?

    private let store: GameStatsExportPreferencesStore

    public init(store: GameStatsExportPreferencesStore = InMemoryGameStatsExportPreferencesStore()) {
        self.store = store
        do {
            if let loaded = try store.load() {
                self.snapshot = loaded
                self.lastError = nil
            } else {
                self.snapshot = GameStatsExportPreferencesSnapshot()
                self.lastError = nil
            }
        } catch let error as GameStatsExportPreferencesError {
            self.snapshot = GameStatsExportPreferencesSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = GameStatsExportPreferencesSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func setFormat(_ format: StatsExportFormat) -> Bool {
        guard ensureEditable() else { return false }
        let candidate = GameStatsExportPreferencesSnapshot(
            format: format,
            dateRange: snapshot.dateRange,
            includedSections: snapshot.includedSections,
            anonymizePlayerName: snapshot.anonymizePlayerName,
            includeMoveTimestamps: snapshot.includeMoveTimestamps
        )
        return persist(candidate)
    }

    @discardableResult
    public func setDateRange(_ dateRange: StatsExportDateRange) -> Bool {
        guard ensureEditable() else { return false }
        let candidate = GameStatsExportPreferencesSnapshot(
            format: snapshot.format,
            dateRange: dateRange,
            includedSections: snapshot.includedSections,
            anonymizePlayerName: snapshot.anonymizePlayerName,
            includeMoveTimestamps: snapshot.includeMoveTimestamps
        )
        return persist(candidate)
    }

    @discardableResult
    public func setSection(_ section: StatsExportSection, included: Bool) -> Bool {
        guard ensureEditable() else { return false }
        var updated = snapshot.includedSections
        if included {
            updated.insert(section)
        } else {
            updated.remove(section)
        }
        guard !updated.isEmpty else {
            lastError = .emptySectionSelection
            return false
        }
        let candidate = GameStatsExportPreferencesSnapshot(
            format: snapshot.format,
            dateRange: snapshot.dateRange,
            includedSections: updated,
            anonymizePlayerName: snapshot.anonymizePlayerName,
            includeMoveTimestamps: snapshot.includeMoveTimestamps
        )
        return persist(candidate)
    }

    @discardableResult
    public func setPrivacyOptions(
        anonymizePlayerName: Bool? = nil,
        includeMoveTimestamps: Bool? = nil
    ) -> Bool {
        guard ensureEditable() else { return false }
        let candidate = GameStatsExportPreferencesSnapshot(
            format: snapshot.format,
            dateRange: snapshot.dateRange,
            includedSections: snapshot.includedSections,
            anonymizePlayerName: anonymizePlayerName ?? snapshot.anonymizePlayerName,
            includeMoveTimestamps: includeMoveTimestamps ?? snapshot.includeMoveTimestamps
        )
        return persist(candidate)
    }

    public func suggestedFilename(prefix: String = "puzzle-stats", dayKey: String) -> String {
        snapshot.suggestedFilename(prefix: prefix, dayKey: dayKey)
    }

    @discardableResult
    public func reset() -> Bool {
        do {
            try store.clear()
            snapshot = GameStatsExportPreferencesSnapshot()
            lastError = nil
            return true
        } catch let error as GameStatsExportPreferencesError {
            lastError = error
            return false
        } catch {
            lastError = .persistenceFailure
            return false
        }
    }

    private func ensureEditable() -> Bool {
        if lastError == .corruptedData {
            return false
        }
        return true
    }

    private func persist(_ candidate: GameStatsExportPreferencesSnapshot) -> Bool {
        guard candidate != snapshot else {
            lastError = nil
            return true
        }
        do {
            try store.save(candidate)
            snapshot = candidate
            lastError = nil
            return true
        } catch let error as GameStatsExportPreferencesError {
            lastError = error
            return false
        } catch {
            lastError = .persistenceFailure
            return false
        }
    }
}

#if canImport(SwiftUI)
import SwiftUI

public struct GameStatsExportPreferencesErrorBannerView: View {
    public let error: GameStatsExportPreferencesError
    public let onReset: () -> Void

    public init(error: GameStatsExportPreferencesError, onReset: @escaping () -> Void) {
        self.error = error
        self.onReset = onReset
    }

    public var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundColor(.orange)
            Text(error.message)
                .font(.footnote)
                .foregroundColor(.primary)
            Spacer()
            if error == .corruptedData {
                Button("Reset", action: onReset)
                    .font(.footnote.weight(.semibold))
            }
        }
        .padding(10)
        .background(Color.orange.opacity(0.12))
        .cornerRadius(8)
    }
}

public struct GameStatsExportPreferencesCardView: View {
    @ObservedObject public var controller: GameStatsExportPreferencesController

    public init(controller: GameStatsExportPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Stats Export Preferences")
                .font(.headline)

            if let error = controller.lastError {
                GameStatsExportPreferencesErrorBannerView(error: error) {
                    controller.reset()
                }
            }

            Picker(
                "Format",
                selection: Binding(
                    get: { controller.snapshot.format },
                    set: { controller.setFormat($0) }
                )
            ) {
                ForEach(StatsExportFormat.allCases) { format in
                    Text(format.displayName).tag(format)
                }
            }
            .pickerStyle(.segmented)

            Picker(
                "Date Range",
                selection: Binding(
                    get: { controller.snapshot.dateRange },
                    set: { controller.setDateRange($0) }
                )
            ) {
                ForEach(StatsExportDateRange.allCases) { range in
                    Text(range.displayName).tag(range)
                }
            }

            ForEach(StatsExportSection.allCases) { section in
                Toggle(
                    section.displayName,
                    isOn: Binding(
                        get: { controller.snapshot.includedSections.contains(section) },
                        set: { controller.setSection(section, included: $0) }
                    )
                )
            }

            Toggle(
                "Anonymize Player Name",
                isOn: Binding(
                    get: { controller.snapshot.anonymizePlayerName },
                    set: { controller.setPrivacyOptions(anonymizePlayerName: $0) }
                )
            )

            Toggle(
                "Include Move Timestamps",
                isOn: Binding(
                    get: { controller.snapshot.includeMoveTimestamps },
                    set: { controller.setPrivacyOptions(includeMoveTimestamps: $0) }
                )
            )
        }
        .padding()
        .background(Color.secondary.opacity(0.08))
        .cornerRadius(12)
    }
}
#endif
