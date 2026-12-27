import Foundation

public enum GameOverOverlayBounds {
    public static let minBlurPercent: Int = 0
    public static let maxBlurPercent: Int = 80
    public static let defaultBlurPercent: Int = 35
    public static let minShowDelayMs: Int = 0
    public static let maxShowDelayMs: Int = 1000
    public static let defaultShowDelayMs: Int = 250

    public static func isValidBlurPercent(_ value: Int) -> Bool {
        value >= minBlurPercent && value <= maxBlurPercent
    }

    public static func clampBlurPercent(_ value: Int) -> Int {
        Swift.min(maxBlurPercent, Swift.max(minBlurPercent, value))
    }

    public static func isValidShowDelayMs(_ value: Int) -> Bool {
        value >= minShowDelayMs && value <= maxShowDelayMs
    }

    public static func clampShowDelayMs(_ value: Int) -> Int {
        Swift.min(maxShowDelayMs, Swift.max(minShowDelayMs, value))
    }
}

public enum GameOverOverlayDensity: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case minimal
    case summaryCard
    case detailedStats

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .minimal:
            return "Minimal"
        case .summaryCard:
            return "Summary Card"
        case .detailedStats:
            return "Detailed Stats"
        }
    }
}

public struct GameOverOverlayPreferencesSnapshot: Codable, Equatable, Sendable {
    public let density: GameOverOverlayDensity
    public let blurPercent: Int
    public let showDelayMs: Int
    public let showBoardSnapshot: Bool
    public let showShareButton: Bool

    public init(
        density: GameOverOverlayDensity = .summaryCard,
        blurPercent: Int = GameOverOverlayBounds.defaultBlurPercent,
        showDelayMs: Int = GameOverOverlayBounds.defaultShowDelayMs,
        showBoardSnapshot: Bool = true,
        showShareButton: Bool = true
    ) {
        self.density = density
        self.blurPercent = GameOverOverlayBounds.clampBlurPercent(blurPercent)
        self.showDelayMs = GameOverOverlayBounds.clampShowDelayMs(showDelayMs)
        self.showBoardSnapshot = showBoardSnapshot
        self.showShareButton = showShareButton
    }

    public static let `default` = GameOverOverlayPreferencesSnapshot()

    public func effectiveBlurRadius(maxRadius: Double = 20.0) -> Double {
        guard maxRadius.isFinite, maxRadius > 0 else {
            return 0
        }
        return maxRadius * (Double(blurPercent) / 100.0)
    }

    public func shouldShowExpandedMetrics() -> Bool {
        density == .detailedStats
    }

    public func validated() -> GameOverOverlayPreferencesSnapshot {
        GameOverOverlayPreferencesSnapshot(
            density: density,
            blurPercent: blurPercent,
            showDelayMs: showDelayMs,
            showBoardSnapshot: showBoardSnapshot,
            showShareButton: showShareButton
        )
    }

    private enum CodingKeys: String, CodingKey {
        case density
        case blurPercent
        case showDelayMs
        case showBoardSnapshot
        case showShareButton
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let density = try container.decodeIfPresent(GameOverOverlayDensity.self, forKey: .density) ?? .summaryCard
        let blur = try container.decodeIfPresent(Int.self, forKey: .blurPercent)
            ?? GameOverOverlayBounds.defaultBlurPercent
        let delay = try container.decodeIfPresent(Int.self, forKey: .showDelayMs)
            ?? GameOverOverlayBounds.defaultShowDelayMs
        let boardSnapshot = try container.decodeIfPresent(Bool.self, forKey: .showBoardSnapshot) ?? true
        let shareButton = try container.decodeIfPresent(Bool.self, forKey: .showShareButton) ?? true

        guard GameOverOverlayBounds.isValidBlurPercent(blur) else {
            throw DecodingError.dataCorruptedError(
                forKey: .blurPercent,
                in: container,
                debugDescription: "blurPercent out of bounds"
            )
        }
        guard GameOverOverlayBounds.isValidShowDelayMs(delay) else {
            throw DecodingError.dataCorruptedError(
                forKey: .showDelayMs,
                in: container,
                debugDescription: "showDelayMs out of bounds"
            )
        }

        self.init(
            density: density,
            blurPercent: blur,
            showDelayMs: delay,
            showBoardSnapshot: boardSnapshot,
            showShareButton: shareButton
        )
    }
}

public enum GameOverOverlayPreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed(String)

    public var userMessage: String {
        switch self {
        case .corruptedData:
            return "Saved game over overlay settings could not be read."
        case .saveFailed(let detail):
            return "Could not save game over overlay settings: \(detail)"
        }
    }
}

public protocol GameOverOverlayPreferencesStore: AnyObject {
    func load() -> Result<GameOverOverlayPreferencesSnapshot?, GameOverOverlayPreferencesError>
    func save(_ snapshot: GameOverOverlayPreferencesSnapshot) -> Result<Void, GameOverOverlayPreferencesError>
    func clear() -> Result<Void, GameOverOverlayPreferencesError>
}

public final class InMemoryGameOverOverlayPreferencesStore: GameOverOverlayPreferencesStore {
    public private(set) var stored: GameOverOverlayPreferencesSnapshot?
    public private(set) var saveCallCount: Int = 0
    public private(set) var clearCallCount: Int = 0
    public var nextLoadError: GameOverOverlayPreferencesError?
    public var nextSaveError: GameOverOverlayPreferencesError?
    public var nextClearError: GameOverOverlayPreferencesError?

    public init(initial: GameOverOverlayPreferencesSnapshot? = nil) {
        self.stored = initial
    }

    public func load() -> Result<GameOverOverlayPreferencesSnapshot?, GameOverOverlayPreferencesError> {
        if let error = nextLoadError {
            nextLoadError = nil
            return .failure(error)
        }
        return .success(stored?.validated())
    }

    public func save(_ snapshot: GameOverOverlayPreferencesSnapshot) -> Result<Void, GameOverOverlayPreferencesError> {
        saveCallCount += 1
        if let error = nextSaveError {
            nextSaveError = nil
            return .failure(error)
        }
        stored = snapshot.validated()
        return .success(())
    }

    public func clear() -> Result<Void, GameOverOverlayPreferencesError> {
        clearCallCount += 1
        if let error = nextClearError {
            nextClearError = nil
            return .failure(error)
        }
        stored = nil
        return .success(())
    }
}

public final class UserDefaultsGameOverOverlayPreferencesStore: GameOverOverlayPreferencesStore {
    public static let defaultStorageKey = "com.puzzlegame.gameOverOverlayPreferences.v1"

    private let defaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        defaults: UserDefaults = .standard,
        storageKey: String = UserDefaultsGameOverOverlayPreferencesStore.defaultStorageKey
    ) {
        self.defaults = defaults
        self.storageKey = storageKey
    }

    public func load() -> Result<GameOverOverlayPreferencesSnapshot?, GameOverOverlayPreferencesError> {
        guard let data = defaults.data(forKey: storageKey) else {
            return .success(nil)
        }
        do {
            let decoded = try decoder.decode(GameOverOverlayPreferencesSnapshot.self, from: data)
            return .success(decoded.validated())
        } catch {
            return .failure(.corruptedData)
        }
    }

    public func save(_ snapshot: GameOverOverlayPreferencesSnapshot) -> Result<Void, GameOverOverlayPreferencesError> {
        do {
            let data = try encoder.encode(snapshot.validated())
            defaults.set(data, forKey: storageKey)
            return .success(())
        } catch {
            return .failure(.saveFailed(error.localizedDescription))
        }
    }

    public func clear() -> Result<Void, GameOverOverlayPreferencesError> {
        defaults.removeObject(forKey: storageKey)
        return .success(())
    }
}

@MainActor
public final class GameOverOverlayPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: GameOverOverlayPreferencesSnapshot
    @Published public private(set) var error: GameOverOverlayPreferencesError?

    private let store: GameOverOverlayPreferencesStore

    public init(store: GameOverOverlayPreferencesStore = InMemoryGameOverOverlayPreferencesStore()) {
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
    public func setDensity(_ density: GameOverOverlayDensity) -> Bool {
        apply(
            GameOverOverlayPreferencesSnapshot(
                density: density,
                blurPercent: snapshot.blurPercent,
                showDelayMs: snapshot.showDelayMs,
                showBoardSnapshot: snapshot.showBoardSnapshot,
                showShareButton: snapshot.showShareButton
            )
        )
    }

    @discardableResult
    public func setBlurPercent(_ percent: Int) -> Bool {
        apply(
            GameOverOverlayPreferencesSnapshot(
                density: snapshot.density,
                blurPercent: percent,
                showDelayMs: snapshot.showDelayMs,
                showBoardSnapshot: snapshot.showBoardSnapshot,
                showShareButton: snapshot.showShareButton
            )
        )
    }

    @discardableResult
    public func setShowDelayMs(_ ms: Int) -> Bool {
        apply(
            GameOverOverlayPreferencesSnapshot(
                density: snapshot.density,
                blurPercent: snapshot.blurPercent,
                showDelayMs: ms,
                showBoardSnapshot: snapshot.showBoardSnapshot,
                showShareButton: snapshot.showShareButton
            )
        )
    }

    @discardableResult
    public func setShowBoardSnapshot(_ enabled: Bool) -> Bool {
        apply(
            GameOverOverlayPreferencesSnapshot(
                density: snapshot.density,
                blurPercent: snapshot.blurPercent,
                showDelayMs: snapshot.showDelayMs,
                showBoardSnapshot: enabled,
                showShareButton: snapshot.showShareButton
            )
        )
    }

    @discardableResult
    public func setShowShareButton(_ enabled: Bool) -> Bool {
        apply(
            GameOverOverlayPreferencesSnapshot(
                density: snapshot.density,
                blurPercent: snapshot.blurPercent,
                showDelayMs: snapshot.showDelayMs,
                showBoardSnapshot: snapshot.showBoardSnapshot,
                showShareButton: enabled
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

    private func apply(_ candidate: GameOverOverlayPreferencesSnapshot) -> Bool {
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

public struct GameOverOverlayPreferencesErrorBannerView: View {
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

public struct GameOverOverlayPreferencesCardView: View {
    @ObservedObject public var controller: GameOverOverlayPreferencesController

    public init(controller: GameOverOverlayPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let error = controller.error {
                GameOverOverlayPreferencesErrorBannerView(
                    message: error.userMessage,
                    onDismiss: { controller.dismissError() }
                )
            }
            Picker(
                "Overlay Density",
                selection: Binding(
                    get: { controller.snapshot.density },
                    set: { _ = controller.setDensity($0) }
                )
            ) {
                ForEach(GameOverOverlayDensity.allCases) { option in
                    Text(option.displayName).tag(option)
                }
            }
            Stepper(
                "Background Blur: \(controller.snapshot.blurPercent)%",
                value: Binding(
                    get: { controller.snapshot.blurPercent },
                    set: { _ = controller.setBlurPercent($0) }
                ),
                in: GameOverOverlayBounds.minBlurPercent...GameOverOverlayBounds.maxBlurPercent,
                step: 5
            )
            Stepper(
                "Show Delay: \(controller.snapshot.showDelayMs)ms",
                value: Binding(
                    get: { controller.snapshot.showDelayMs },
                    set: { _ = controller.setShowDelayMs($0) }
                ),
                in: GameOverOverlayBounds.minShowDelayMs...GameOverOverlayBounds.maxShowDelayMs,
                step: 50
            )
            Toggle(
                "Show Board Snapshot",
                isOn: Binding(
                    get: { controller.snapshot.showBoardSnapshot },
                    set: { _ = controller.setShowBoardSnapshot($0) }
                )
            )
            Toggle(
                "Show Share Button",
                isOn: Binding(
                    get: { controller.snapshot.showShareButton },
                    set: { _ = controller.setShowShareButton($0) }
                )
            )
        }
    }
}
#endif
