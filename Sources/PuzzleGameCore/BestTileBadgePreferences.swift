import Foundation

public enum BestTileBadgeBounds {
    public static let minTileValueToShow: Int = 128
    public static let maxTileValueToShow: Int = 4096
    public static let defaultTileValueToShow: Int = 256

    public static func isValidMinTileValueToShow(_ value: Int) -> Bool {
        value >= minTileValueToShow && value <= maxTileValueToShow
    }

    public static func clampMinTileValueToShow(_ value: Int) -> Int {
        Swift.min(maxTileValueToShow, Swift.max(minTileValueToShow, value))
    }
}

public enum BestTileBadgeStyle: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case hidden
    case compact
    case detailed

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .hidden:
            return "Hidden"
        case .compact:
            return "Compact"
        case .detailed:
            return "Detailed"
        }
    }
}

public struct BestTileBadgePreferencesSnapshot: Codable, Equatable, Sendable {
    public let style: BestTileBadgeStyle
    public let minTileValueToShow: Int
    public let showCrownIcon: Bool
    public let showMoveCountAtPeak: Bool
    public let animateOnNewPeak: Bool

    public init(
        style: BestTileBadgeStyle = .compact,
        minTileValueToShow: Int = BestTileBadgeBounds.defaultTileValueToShow,
        showCrownIcon: Bool = true,
        showMoveCountAtPeak: Bool = false,
        animateOnNewPeak: Bool = true
    ) {
        self.style = style
        self.minTileValueToShow = BestTileBadgeBounds.clampMinTileValueToShow(minTileValueToShow)
        self.showCrownIcon = showCrownIcon
        self.showMoveCountAtPeak = showMoveCountAtPeak
        self.animateOnNewPeak = animateOnNewPeak
    }

    public static let `default` = BestTileBadgePreferencesSnapshot()

    public func shouldShowBadge(highestTile: Int) -> Bool {
        guard style != .hidden else {
            return false
        }
        return highestTile >= minTileValueToShow
    }

    public func validated() -> BestTileBadgePreferencesSnapshot {
        BestTileBadgePreferencesSnapshot(
            style: style,
            minTileValueToShow: minTileValueToShow,
            showCrownIcon: showCrownIcon,
            showMoveCountAtPeak: showMoveCountAtPeak,
            animateOnNewPeak: animateOnNewPeak
        )
    }

    private enum CodingKeys: String, CodingKey {
        case style
        case minTileValueToShow
        case showCrownIcon
        case showMoveCountAtPeak
        case animateOnNewPeak
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let style = try container.decodeIfPresent(BestTileBadgeStyle.self, forKey: .style) ?? .compact
        let minTile = try container.decodeIfPresent(Int.self, forKey: .minTileValueToShow)
            ?? BestTileBadgeBounds.defaultTileValueToShow
        let crown = try container.decodeIfPresent(Bool.self, forKey: .showCrownIcon) ?? true
        let moveCount = try container.decodeIfPresent(Bool.self, forKey: .showMoveCountAtPeak) ?? false
        let animate = try container.decodeIfPresent(Bool.self, forKey: .animateOnNewPeak) ?? true

        guard BestTileBadgeBounds.isValidMinTileValueToShow(minTile) else {
            throw DecodingError.dataCorruptedError(
                forKey: .minTileValueToShow,
                in: container,
                debugDescription: "minTileValueToShow out of bounds"
            )
        }

        self.init(
            style: style,
            minTileValueToShow: minTile,
            showCrownIcon: crown,
            showMoveCountAtPeak: moveCount,
            animateOnNewPeak: animate
        )
    }
}

public enum BestTileBadgePreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed(String)

    public var userMessage: String {
        switch self {
        case .corruptedData:
            return "Saved best tile badge settings could not be read."
        case .saveFailed(let detail):
            return "Could not save best tile badge settings: \(detail)"
        }
    }
}

public protocol BestTileBadgePreferencesStore: AnyObject {
    func load() -> Result<BestTileBadgePreferencesSnapshot?, BestTileBadgePreferencesError>
    func save(_ snapshot: BestTileBadgePreferencesSnapshot) -> Result<Void, BestTileBadgePreferencesError>
    func clear() -> Result<Void, BestTileBadgePreferencesError>
}

public final class InMemoryBestTileBadgePreferencesStore: BestTileBadgePreferencesStore {
    public private(set) var stored: BestTileBadgePreferencesSnapshot?
    public private(set) var saveCallCount: Int = 0
    public private(set) var clearCallCount: Int = 0
    public var nextLoadError: BestTileBadgePreferencesError?
    public var nextSaveError: BestTileBadgePreferencesError?
    public var nextClearError: BestTileBadgePreferencesError?

    public init(initial: BestTileBadgePreferencesSnapshot? = nil) {
        self.stored = initial
    }

    public func load() -> Result<BestTileBadgePreferencesSnapshot?, BestTileBadgePreferencesError> {
        if let error = nextLoadError {
            nextLoadError = nil
            return .failure(error)
        }
        return .success(stored?.validated())
    }

    public func save(_ snapshot: BestTileBadgePreferencesSnapshot) -> Result<Void, BestTileBadgePreferencesError> {
        saveCallCount += 1
        if let error = nextSaveError {
            nextSaveError = nil
            return .failure(error)
        }
        stored = snapshot.validated()
        return .success(())
    }

    public func clear() -> Result<Void, BestTileBadgePreferencesError> {
        clearCallCount += 1
        if let error = nextClearError {
            nextClearError = nil
            return .failure(error)
        }
        stored = nil
        return .success(())
    }
}

public final class UserDefaultsBestTileBadgePreferencesStore: BestTileBadgePreferencesStore {
    public static let defaultStorageKey = "com.puzzlegame.bestTileBadgePreferences.v1"

    private let defaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        defaults: UserDefaults = .standard,
        storageKey: String = UserDefaultsBestTileBadgePreferencesStore.defaultStorageKey
    ) {
        self.defaults = defaults
        self.storageKey = storageKey
    }

    public func load() -> Result<BestTileBadgePreferencesSnapshot?, BestTileBadgePreferencesError> {
        guard let data = defaults.data(forKey: storageKey) else {
            return .success(nil)
        }
        do {
            let decoded = try decoder.decode(BestTileBadgePreferencesSnapshot.self, from: data)
            return .success(decoded.validated())
        } catch {
            return .failure(.corruptedData)
        }
    }

    public func save(_ snapshot: BestTileBadgePreferencesSnapshot) -> Result<Void, BestTileBadgePreferencesError> {
        do {
            let data = try encoder.encode(snapshot.validated())
            defaults.set(data, forKey: storageKey)
            return .success(())
        } catch {
            return .failure(.saveFailed(error.localizedDescription))
        }
    }

    public func clear() -> Result<Void, BestTileBadgePreferencesError> {
        defaults.removeObject(forKey: storageKey)
        return .success(())
    }
}

@MainActor
public final class BestTileBadgePreferencesController: ObservableObject {
    @Published public private(set) var snapshot: BestTileBadgePreferencesSnapshot
    @Published public private(set) var error: BestTileBadgePreferencesError?

    private let store: BestTileBadgePreferencesStore

    public init(store: BestTileBadgePreferencesStore = InMemoryBestTileBadgePreferencesStore()) {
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
    public func setStyle(_ style: BestTileBadgeStyle) -> Bool {
        apply(
            BestTileBadgePreferencesSnapshot(
                style: style,
                minTileValueToShow: snapshot.minTileValueToShow,
                showCrownIcon: snapshot.showCrownIcon,
                showMoveCountAtPeak: snapshot.showMoveCountAtPeak,
                animateOnNewPeak: snapshot.animateOnNewPeak
            )
        )
    }

    @discardableResult
    public func setMinTileValueToShow(_ value: Int) -> Bool {
        apply(
            BestTileBadgePreferencesSnapshot(
                style: snapshot.style,
                minTileValueToShow: value,
                showCrownIcon: snapshot.showCrownIcon,
                showMoveCountAtPeak: snapshot.showMoveCountAtPeak,
                animateOnNewPeak: snapshot.animateOnNewPeak
            )
        )
    }

    @discardableResult
    public func setShowCrownIcon(_ enabled: Bool) -> Bool {
        apply(
            BestTileBadgePreferencesSnapshot(
                style: snapshot.style,
                minTileValueToShow: snapshot.minTileValueToShow,
                showCrownIcon: enabled,
                showMoveCountAtPeak: snapshot.showMoveCountAtPeak,
                animateOnNewPeak: snapshot.animateOnNewPeak
            )
        )
    }

    @discardableResult
    public func setShowMoveCountAtPeak(_ enabled: Bool) -> Bool {
        apply(
            BestTileBadgePreferencesSnapshot(
                style: snapshot.style,
                minTileValueToShow: snapshot.minTileValueToShow,
                showCrownIcon: snapshot.showCrownIcon,
                showMoveCountAtPeak: enabled,
                animateOnNewPeak: snapshot.animateOnNewPeak
            )
        )
    }

    @discardableResult
    public func setAnimateOnNewPeak(_ enabled: Bool) -> Bool {
        apply(
            BestTileBadgePreferencesSnapshot(
                style: snapshot.style,
                minTileValueToShow: snapshot.minTileValueToShow,
                showCrownIcon: snapshot.showCrownIcon,
                showMoveCountAtPeak: snapshot.showMoveCountAtPeak,
                animateOnNewPeak: enabled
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

    private func apply(_ candidate: BestTileBadgePreferencesSnapshot) -> Bool {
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

public struct BestTileBadgePreferencesErrorBannerView: View {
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

public struct BestTileBadgePreferencesCardView: View {
    @ObservedObject public var controller: BestTileBadgePreferencesController

    public init(controller: BestTileBadgePreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let error = controller.error {
                BestTileBadgePreferencesErrorBannerView(
                    message: error.userMessage,
                    onDismiss: { controller.dismissError() }
                )
            }
            Picker(
                "Best Tile Badge Style",
                selection: Binding(
                    get: { controller.snapshot.style },
                    set: { _ = controller.setStyle($0) }
                )
            ) {
                ForEach(BestTileBadgeStyle.allCases) { option in
                    Text(option.displayName).tag(option)
                }
            }
            Stepper(
                "Show From Tile: \(controller.snapshot.minTileValueToShow)",
                value: Binding(
                    get: { controller.snapshot.minTileValueToShow },
                    set: { _ = controller.setMinTileValueToShow($0) }
                ),
                in: BestTileBadgeBounds.minTileValueToShow...BestTileBadgeBounds.maxTileValueToShow,
                step: 128
            )
            .disabled(controller.snapshot.style == .hidden)
            Toggle(
                "Show Crown Icon",
                isOn: Binding(
                    get: { controller.snapshot.showCrownIcon },
                    set: { _ = controller.setShowCrownIcon($0) }
                )
            )
            .disabled(controller.snapshot.style == .hidden)
            Toggle(
                "Show Move Count at Peak",
                isOn: Binding(
                    get: { controller.snapshot.showMoveCountAtPeak },
                    set: { _ = controller.setShowMoveCountAtPeak($0) }
                )
            )
            .disabled(controller.snapshot.style != .detailed)
            Toggle(
                "Animate on New Peak",
                isOn: Binding(
                    get: { controller.snapshot.animateOnNewPeak },
                    set: { _ = controller.setAnimateOnNewPeak($0) }
                )
            )
            .disabled(controller.snapshot.style == .hidden)
        }
    }
}
#endif
