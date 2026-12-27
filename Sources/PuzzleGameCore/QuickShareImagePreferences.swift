import Foundation

public enum QuickShareImageBounds {
    public static let minQualityPercent: Int = 60
    public static let maxQualityPercent: Int = 100
    public static let defaultQualityPercent: Int = 85

    public static func isValidQualityPercent(_ value: Int) -> Bool {
        value >= minQualityPercent && value <= maxQualityPercent
    }

    public static func clampQualityPercent(_ value: Int) -> Int {
        Swift.min(maxQualityPercent, Swift.max(minQualityPercent, value))
    }
}

public enum QuickShareImageTheme: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case minimal
    case classic
    case vibrant

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .minimal:
            return "Minimal"
        case .classic:
            return "Classic"
        case .vibrant:
            return "Vibrant"
        }
    }
}

public struct QuickShareImagePreferencesSnapshot: Codable, Equatable, Sendable {
    public let theme: QuickShareImageTheme
    public let qualityPercent: Int
    public let showDateStamp: Bool
    public let showMoveCount: Bool
    public let showBestTileBadge: Bool

    public init(
        theme: QuickShareImageTheme = .classic,
        qualityPercent: Int = QuickShareImageBounds.defaultQualityPercent,
        showDateStamp: Bool = true,
        showMoveCount: Bool = true,
        showBestTileBadge: Bool = true
    ) {
        self.theme = theme
        self.qualityPercent = QuickShareImageBounds.clampQualityPercent(qualityPercent)
        self.showDateStamp = showDateStamp
        self.showMoveCount = showMoveCount
        self.showBestTileBadge = showBestTileBadge
    }

    public static let `default` = QuickShareImagePreferencesSnapshot()

    public func compressionQuality() -> Double {
        Double(qualityPercent) / 100.0
    }

    public func validated() -> QuickShareImagePreferencesSnapshot {
        QuickShareImagePreferencesSnapshot(
            theme: theme,
            qualityPercent: qualityPercent,
            showDateStamp: showDateStamp,
            showMoveCount: showMoveCount,
            showBestTileBadge: showBestTileBadge
        )
    }

    private enum CodingKeys: String, CodingKey {
        case theme
        case qualityPercent
        case showDateStamp
        case showMoveCount
        case showBestTileBadge
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let theme = try container.decodeIfPresent(QuickShareImageTheme.self, forKey: .theme) ?? .classic
        let quality = try container.decodeIfPresent(Int.self, forKey: .qualityPercent)
            ?? QuickShareImageBounds.defaultQualityPercent
        let dateStamp = try container.decodeIfPresent(Bool.self, forKey: .showDateStamp) ?? true
        let moveCount = try container.decodeIfPresent(Bool.self, forKey: .showMoveCount) ?? true
        let bestTile = try container.decodeIfPresent(Bool.self, forKey: .showBestTileBadge) ?? true

        guard QuickShareImageBounds.isValidQualityPercent(quality) else {
            throw DecodingError.dataCorruptedError(
                forKey: .qualityPercent,
                in: container,
                debugDescription: "qualityPercent out of bounds"
            )
        }

        self.init(
            theme: theme,
            qualityPercent: quality,
            showDateStamp: dateStamp,
            showMoveCount: moveCount,
            showBestTileBadge: bestTile
        )
    }
}

public enum QuickShareImagePreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed(String)

    public var userMessage: String {
        switch self {
        case .corruptedData:
            return "Saved share image settings could not be read."
        case .saveFailed(let detail):
            return "Could not save share image settings: \(detail)"
        }
    }
}

public protocol QuickShareImagePreferencesStore: AnyObject {
    func load() -> Result<QuickShareImagePreferencesSnapshot?, QuickShareImagePreferencesError>
    func save(_ snapshot: QuickShareImagePreferencesSnapshot) -> Result<Void, QuickShareImagePreferencesError>
    func clear() -> Result<Void, QuickShareImagePreferencesError>
}

public final class InMemoryQuickShareImagePreferencesStore: QuickShareImagePreferencesStore {
    public private(set) var stored: QuickShareImagePreferencesSnapshot?
    public private(set) var saveCallCount: Int = 0
    public private(set) var clearCallCount: Int = 0
    public var nextLoadError: QuickShareImagePreferencesError?
    public var nextSaveError: QuickShareImagePreferencesError?
    public var nextClearError: QuickShareImagePreferencesError?

    public init(initial: QuickShareImagePreferencesSnapshot? = nil) {
        self.stored = initial
    }

    public func load() -> Result<QuickShareImagePreferencesSnapshot?, QuickShareImagePreferencesError> {
        if let error = nextLoadError {
            nextLoadError = nil
            return .failure(error)
        }
        return .success(stored?.validated())
    }

    public func save(_ snapshot: QuickShareImagePreferencesSnapshot) -> Result<Void, QuickShareImagePreferencesError> {
        saveCallCount += 1
        if let error = nextSaveError {
            nextSaveError = nil
            return .failure(error)
        }
        stored = snapshot.validated()
        return .success(())
    }

    public func clear() -> Result<Void, QuickShareImagePreferencesError> {
        clearCallCount += 1
        if let error = nextClearError {
            nextClearError = nil
            return .failure(error)
        }
        stored = nil
        return .success(())
    }
}

public final class UserDefaultsQuickShareImagePreferencesStore: QuickShareImagePreferencesStore {
    public static let defaultStorageKey = "com.puzzlegame.quickShareImagePreferences.v1"

    private let defaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        defaults: UserDefaults = .standard,
        storageKey: String = UserDefaultsQuickShareImagePreferencesStore.defaultStorageKey
    ) {
        self.defaults = defaults
        self.storageKey = storageKey
    }

    public func load() -> Result<QuickShareImagePreferencesSnapshot?, QuickShareImagePreferencesError> {
        guard let data = defaults.data(forKey: storageKey) else {
            return .success(nil)
        }
        do {
            let decoded = try decoder.decode(QuickShareImagePreferencesSnapshot.self, from: data)
            return .success(decoded.validated())
        } catch {
            return .failure(.corruptedData)
        }
    }

    public func save(_ snapshot: QuickShareImagePreferencesSnapshot) -> Result<Void, QuickShareImagePreferencesError> {
        do {
            let data = try encoder.encode(snapshot.validated())
            defaults.set(data, forKey: storageKey)
            return .success(())
        } catch {
            return .failure(.saveFailed(error.localizedDescription))
        }
    }

    public func clear() -> Result<Void, QuickShareImagePreferencesError> {
        defaults.removeObject(forKey: storageKey)
        return .success(())
    }
}

@MainActor
public final class QuickShareImagePreferencesController: ObservableObject {
    @Published public private(set) var snapshot: QuickShareImagePreferencesSnapshot
    @Published public private(set) var error: QuickShareImagePreferencesError?

    private let store: QuickShareImagePreferencesStore

    public init(store: QuickShareImagePreferencesStore = InMemoryQuickShareImagePreferencesStore()) {
        self.store = store
        switch store.load() {
        case .success(let loaded):
            self.snapshot = loaded?.validated() ?? .default
            self.error = nil
        case .failure(let loadError):
            self.snapshot = .default
            self.error = loadError
        }
    }

    @discardableResult
    public func setTheme(_ theme: QuickShareImageTheme) -> Bool {
        apply(
            QuickShareImagePreferencesSnapshot(
                theme: theme,
                qualityPercent: snapshot.qualityPercent,
                showDateStamp: snapshot.showDateStamp,
                showMoveCount: snapshot.showMoveCount,
                showBestTileBadge: snapshot.showBestTileBadge
            )
        )
    }

    @discardableResult
    public func setQualityPercent(_ percent: Int) -> Bool {
        apply(
            QuickShareImagePreferencesSnapshot(
                theme: snapshot.theme,
                qualityPercent: percent,
                showDateStamp: snapshot.showDateStamp,
                showMoveCount: snapshot.showMoveCount,
                showBestTileBadge: snapshot.showBestTileBadge
            )
        )
    }

    @discardableResult
    public func setShowDateStamp(_ enabled: Bool) -> Bool {
        apply(
            QuickShareImagePreferencesSnapshot(
                theme: snapshot.theme,
                qualityPercent: snapshot.qualityPercent,
                showDateStamp: enabled,
                showMoveCount: snapshot.showMoveCount,
                showBestTileBadge: snapshot.showBestTileBadge
            )
        )
    }

    @discardableResult
    public func setShowMoveCount(_ enabled: Bool) -> Bool {
        apply(
            QuickShareImagePreferencesSnapshot(
                theme: snapshot.theme,
                qualityPercent: snapshot.qualityPercent,
                showDateStamp: snapshot.showDateStamp,
                showMoveCount: enabled,
                showBestTileBadge: snapshot.showBestTileBadge
            )
        )
    }

    @discardableResult
    public func setShowBestTileBadge(_ enabled: Bool) -> Bool {
        apply(
            QuickShareImagePreferencesSnapshot(
                theme: snapshot.theme,
                qualityPercent: snapshot.qualityPercent,
                showDateStamp: snapshot.showDateStamp,
                showMoveCount: snapshot.showMoveCount,
                showBestTileBadge: enabled
            )
        )
    }

    @discardableResult
    public func reset() -> Bool {
        switch store.clear() {
        case .success:
            snapshot = .default
            error = nil
            return true
        case .failure(let clearError):
            error = clearError
            return false
        }
    }

    public func dismissError() {
        error = nil
    }

    private func apply(_ candidate: QuickShareImagePreferencesSnapshot) -> Bool {
        let validated = candidate.validated()
        if validated == snapshot {
            error = nil
            return true
        }
        switch store.save(validated) {
        case .success:
            snapshot = validated
            error = nil
            return true
        case .failure(let saveError):
            error = saveError
            return false
        }
    }
}

#if canImport(SwiftUI)
import SwiftUI

public struct QuickShareImagePreferencesErrorBannerView: View {
    public let message: String
    public let onDismiss: () -> Void

    public init(message: String, onDismiss: @escaping () -> Void) {
        self.message = message
        self.onDismiss = onDismiss
    }

    public var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundColor(.orange)
            Text(message)
                .font(.footnote)
                .foregroundColor(.primary)
            Spacer()
            Button("Dismiss", action: onDismiss)
                .font(.footnote)
        }
        .padding(12)
        .background(Color.orange.opacity(0.12))
        .cornerRadius(10)
    }
}

public struct QuickShareImagePreferencesCardView: View {
    @ObservedObject public var controller: QuickShareImagePreferencesController

    public init(controller: QuickShareImagePreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let error = controller.error {
                QuickShareImagePreferencesErrorBannerView(
                    message: error.userMessage,
                    onDismiss: { controller.dismissError() }
                )
            }
            Picker(
                "Share Card Theme",
                selection: Binding(
                    get: { controller.snapshot.theme },
                    set: { _ = controller.setTheme($0) }
                )
            ) {
                ForEach(QuickShareImageTheme.allCases) { option in
                    Text(option.displayName).tag(option)
                }
            }
            Stepper(
                "Image Quality: \(controller.snapshot.qualityPercent)%",
                value: Binding(
                    get: { controller.snapshot.qualityPercent },
                    set: { _ = controller.setQualityPercent($0) }
                ),
                in: QuickShareImageBounds.minQualityPercent...QuickShareImageBounds.maxQualityPercent,
                step: 5
            )
            Toggle(
                "Show Date Stamp",
                isOn: Binding(
                    get: { controller.snapshot.showDateStamp },
                    set: { _ = controller.setShowDateStamp($0) }
                )
            )
            Toggle(
                "Show Move Count",
                isOn: Binding(
                    get: { controller.snapshot.showMoveCount },
                    set: { _ = controller.setShowMoveCount($0) }
                )
            )
            Toggle(
                "Show Best Tile Badge",
                isOn: Binding(
                    get: { controller.snapshot.showBestTileBadge },
                    set: { _ = controller.setShowBestTileBadge($0) }
                )
            )
        }
    }
}
#endif
