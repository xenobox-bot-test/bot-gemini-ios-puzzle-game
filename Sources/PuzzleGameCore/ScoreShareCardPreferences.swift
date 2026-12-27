import Foundation

public enum ScoreShareCardTheme: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case minimal
    case dark
    case festive
    case highContrast

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .minimal:
            return "Minimal"
        case .dark:
            return "Dark"
        case .festive:
            return "Festive"
        case .highContrast:
            return "High Contrast"
        }
    }
}

public enum ScoreShareCardField: String, CaseIterable, Codable, Equatable, Sendable {
    case boardSnapshot
    case moveCount
    case duration
    case personalBestBadge
    case watermark
}

public struct ScoreShareCardPreferencesSnapshot: Codable, Equatable, Sendable {
    public let theme: ScoreShareCardTheme
    public let includeBoardSnapshot: Bool
    public let includeMoveCountAndDuration: Bool
    public let includePersonalBestBadge: Bool
    public let includeWatermark: Bool
    public let anonymizePlayerName: Bool

    public init(
        theme: ScoreShareCardTheme = .minimal,
        includeBoardSnapshot: Bool = true,
        includeMoveCountAndDuration: Bool = true,
        includePersonalBestBadge: Bool = true,
        includeWatermark: Bool = true,
        anonymizePlayerName: Bool = false
    ) {
        self.theme = theme
        self.includeBoardSnapshot = includeBoardSnapshot
        self.includeMoveCountAndDuration = includeMoveCountAndDuration
        self.includePersonalBestBadge = includePersonalBestBadge
        self.includeWatermark = includeWatermark
        self.anonymizePlayerName = anonymizePlayerName
    }

    public static let `default` = ScoreShareCardPreferencesSnapshot()

    public func visibleFields(isPersonalBest: Bool = false) -> [ScoreShareCardField] {
        var fields: [ScoreShareCardField] = []
        if includeBoardSnapshot {
            fields.append(.boardSnapshot)
        }
        if includeMoveCountAndDuration {
            fields.append(.moveCount)
            fields.append(.duration)
        }
        if includePersonalBestBadge && isPersonalBest {
            fields.append(.personalBestBadge)
        }
        if includeWatermark {
            fields.append(.watermark)
        }
        return fields
    }

    public func displayPlayerName(for rawName: String) -> String {
        let trimmed = rawName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !anonymizePlayerName else {
            return "Player"
        }
        return trimmed.isEmpty ? "Player" : trimmed
    }
}

public enum ScoreShareCardPreferencesError: Error, Equatable, Sendable {
    case loadFailed(String)
    case saveFailed(String)
    case corruptedData(String)

    public var message: String {
        switch self {
        case .loadFailed(let detail):
            return "Failed to load score share card preferences: \(detail)"
        case .saveFailed(let detail):
            return "Failed to save score share card preferences: \(detail)"
        case .corruptedData(let detail):
            return "Score share card preferences were corrupted: \(detail)"
        }
    }
}

public protocol ScoreShareCardPreferencesStore: AnyObject {
    func load() throws -> ScoreShareCardPreferencesSnapshot?
    func save(_ snapshot: ScoreShareCardPreferencesSnapshot) throws
    func clear() throws
}

public final class InMemoryScoreShareCardPreferencesStore: ScoreShareCardPreferencesStore {
    public private(set) var storedSnapshot: ScoreShareCardPreferencesSnapshot?
    public private(set) var saveCallCount: Int = 0
    public private(set) var clearCallCount: Int = 0
    public var forcedLoadError: ScoreShareCardPreferencesError?
    public var forcedSaveError: ScoreShareCardPreferencesError?

    public init(initialSnapshot: ScoreShareCardPreferencesSnapshot? = nil) {
        self.storedSnapshot = initialSnapshot
    }

    public func load() throws -> ScoreShareCardPreferencesSnapshot? {
        if let forcedLoadError {
            throw forcedLoadError
        }
        return storedSnapshot
    }

    public func save(_ snapshot: ScoreShareCardPreferencesSnapshot) throws {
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

public final class UserDefaultsScoreShareCardPreferencesStore: ScoreShareCardPreferencesStore {
    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = "com.puzzlegame.scoreShareCardPreferences.v1"
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() throws -> ScoreShareCardPreferencesSnapshot? {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return nil
        }
        do {
            return try decoder.decode(ScoreShareCardPreferencesSnapshot.self, from: data)
        } catch {
            throw ScoreShareCardPreferencesError.corruptedData(error.localizedDescription)
        }
    }

    public func save(_ snapshot: ScoreShareCardPreferencesSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: storageKey)
        } catch {
            throw ScoreShareCardPreferencesError.saveFailed(error.localizedDescription)
        }
    }

    public func clear() throws {
        userDefaults.removeObject(forKey: storageKey)
    }
}

@MainActor
public final class ScoreShareCardPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: ScoreShareCardPreferencesSnapshot
    @Published public private(set) var error: ScoreShareCardPreferencesError?

    private let store: ScoreShareCardPreferencesStore

    public init(store: ScoreShareCardPreferencesStore) {
        self.store = store
        do {
            if let loaded = try store.load() {
                self.snapshot = loaded
                self.error = nil
            } else {
                self.snapshot = .default
                self.error = nil
            }
        } catch let prefError as ScoreShareCardPreferencesError {
            self.snapshot = .default
            self.error = prefError
        } catch {
            self.snapshot = .default
            self.error = .loadFailed(error.localizedDescription)
        }
    }

    @discardableResult
    public func setTheme(_ theme: ScoreShareCardTheme) -> Bool {
        apply(
            ScoreShareCardPreferencesSnapshot(
                theme: theme,
                includeBoardSnapshot: snapshot.includeBoardSnapshot,
                includeMoveCountAndDuration: snapshot.includeMoveCountAndDuration,
                includePersonalBestBadge: snapshot.includePersonalBestBadge,
                includeWatermark: snapshot.includeWatermark,
                anonymizePlayerName: snapshot.anonymizePlayerName
            )
        )
    }

    @discardableResult
    public func setIncludeBoardSnapshot(_ include: Bool) -> Bool {
        apply(
            ScoreShareCardPreferencesSnapshot(
                theme: snapshot.theme,
                includeBoardSnapshot: include,
                includeMoveCountAndDuration: snapshot.includeMoveCountAndDuration,
                includePersonalBestBadge: snapshot.includePersonalBestBadge,
                includeWatermark: snapshot.includeWatermark,
                anonymizePlayerName: snapshot.anonymizePlayerName
            )
        )
    }

    @discardableResult
    public func setIncludeMoveCountAndDuration(_ include: Bool) -> Bool {
        apply(
            ScoreShareCardPreferencesSnapshot(
                theme: snapshot.theme,
                includeBoardSnapshot: snapshot.includeBoardSnapshot,
                includeMoveCountAndDuration: include,
                includePersonalBestBadge: snapshot.includePersonalBestBadge,
                includeWatermark: snapshot.includeWatermark,
                anonymizePlayerName: snapshot.anonymizePlayerName
            )
        )
    }

    @discardableResult
    public func setIncludePersonalBestBadge(_ include: Bool) -> Bool {
        apply(
            ScoreShareCardPreferencesSnapshot(
                theme: snapshot.theme,
                includeBoardSnapshot: snapshot.includeBoardSnapshot,
                includeMoveCountAndDuration: snapshot.includeMoveCountAndDuration,
                includePersonalBestBadge: include,
                includeWatermark: snapshot.includeWatermark,
                anonymizePlayerName: snapshot.anonymizePlayerName
            )
        )
    }

    @discardableResult
    public func setIncludeWatermark(_ include: Bool) -> Bool {
        apply(
            ScoreShareCardPreferencesSnapshot(
                theme: snapshot.theme,
                includeBoardSnapshot: snapshot.includeBoardSnapshot,
                includeMoveCountAndDuration: snapshot.includeMoveCountAndDuration,
                includePersonalBestBadge: snapshot.includePersonalBestBadge,
                includeWatermark: include,
                anonymizePlayerName: snapshot.anonymizePlayerName
            )
        )
    }

    @discardableResult
    public func setAnonymizePlayerName(_ anonymize: Bool) -> Bool {
        apply(
            ScoreShareCardPreferencesSnapshot(
                theme: snapshot.theme,
                includeBoardSnapshot: snapshot.includeBoardSnapshot,
                includeMoveCountAndDuration: snapshot.includeMoveCountAndDuration,
                includePersonalBestBadge: snapshot.includePersonalBestBadge,
                includeWatermark: snapshot.includeWatermark,
                anonymizePlayerName: anonymize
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
        } catch let prefError as ScoreShareCardPreferencesError {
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

    private func apply(_ candidate: ScoreShareCardPreferencesSnapshot) -> Bool {
        if candidate == snapshot {
            return true
        }
        do {
            try store.save(candidate)
            snapshot = candidate
            error = nil
            return true
        } catch let prefError as ScoreShareCardPreferencesError {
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

public struct ScoreShareCardPreferencesErrorBannerView: View {
    public let error: ScoreShareCardPreferencesError
    public let onReset: () -> Void

    public init(error: ScoreShareCardPreferencesError, onReset: @escaping () -> Void) {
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

public struct ScoreShareCardPreferencesCardView: View {
    @ObservedObject private var controller: ScoreShareCardPreferencesController

    public init(controller: ScoreShareCardPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let error = controller.error {
                ScoreShareCardPreferencesErrorBannerView(error: error) {
                    _ = controller.reset()
                }
            }
            Picker(
                "Share Card Theme",
                selection: Binding(
                    get: { controller.snapshot.theme },
                    set: { _ = controller.setTheme($0) }
                )
            ) {
                ForEach(ScoreShareCardTheme.allCases) { theme in
                    Text(theme.displayName).tag(theme)
                }
            }
            Toggle(
                "Include Board Snapshot",
                isOn: Binding(
                    get: { controller.snapshot.includeBoardSnapshot },
                    set: { _ = controller.setIncludeBoardSnapshot($0) }
                )
            )
            Toggle(
                "Include Moves & Duration",
                isOn: Binding(
                    get: { controller.snapshot.includeMoveCountAndDuration },
                    set: { _ = controller.setIncludeMoveCountAndDuration($0) }
                )
            )
            Toggle(
                "Include Personal Best Badge",
                isOn: Binding(
                    get: { controller.snapshot.includePersonalBestBadge },
                    set: { _ = controller.setIncludePersonalBestBadge($0) }
                )
            )
            Toggle(
                "Include Game Watermark",
                isOn: Binding(
                    get: { controller.snapshot.includeWatermark },
                    set: { _ = controller.setIncludeWatermark($0) }
                )
            )
            Toggle(
                "Anonymize Player Name",
                isOn: Binding(
                    get: { controller.snapshot.anonymizePlayerName },
                    set: { _ = controller.setAnonymizePlayerName($0) }
                )
            )
        }
    }
}
#endif
