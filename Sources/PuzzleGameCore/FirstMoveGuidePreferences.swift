import Foundation

public enum FirstMoveGuideBounds {
    public static let minIdleDelaySeconds: Int = 2
    public static let maxIdleDelaySeconds: Int = 15
    public static let defaultIdleDelaySeconds: Int = 4
    public static let minOpacityPercent: Int = 20
    public static let maxOpacityPercent: Int = 100
    public static let defaultOpacityPercent: Int = 75

    public static func isValidIdleDelaySeconds(_ value: Int) -> Bool {
        value >= minIdleDelaySeconds && value <= maxIdleDelaySeconds
    }

    public static func clampIdleDelaySeconds(_ value: Int) -> Int {
        Swift.min(maxIdleDelaySeconds, Swift.max(minIdleDelaySeconds, value))
    }

    public static func isValidOpacityPercent(_ value: Int) -> Bool {
        value >= minOpacityPercent && value <= maxOpacityPercent
    }

    public static func clampOpacityPercent(_ value: Int) -> Int {
        Swift.min(maxOpacityPercent, Swift.max(minOpacityPercent, value))
    }
}

public enum FirstMoveGuideTrigger: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case off
    case firstGameOnly
    case everyNewRun
    case afterIdle

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .off:
            return "Off"
        case .firstGameOnly:
            return "First Game Only"
        case .everyNewRun:
            return "Every New Run"
        case .afterIdle:
            return "After Idle"
        }
    }
}

public struct FirstMoveGuidePreferencesSnapshot: Codable, Equatable, Sendable {
    public let trigger: FirstMoveGuideTrigger
    public let idleDelaySeconds: Int
    public let opacityPercent: Int
    public let dismissOnFirstValidMove: Bool
    public let showDirectionLabel: Bool

    public init(
        trigger: FirstMoveGuideTrigger = .firstGameOnly,
        idleDelaySeconds: Int = FirstMoveGuideBounds.defaultIdleDelaySeconds,
        opacityPercent: Int = FirstMoveGuideBounds.defaultOpacityPercent,
        dismissOnFirstValidMove: Bool = true,
        showDirectionLabel: Bool = true
    ) {
        self.trigger = trigger
        self.idleDelaySeconds = FirstMoveGuideBounds.clampIdleDelaySeconds(idleDelaySeconds)
        self.opacityPercent = FirstMoveGuideBounds.clampOpacityPercent(opacityPercent)
        self.dismissOnFirstValidMove = dismissOnFirstValidMove
        self.showDirectionLabel = showDirectionLabel
    }

    public static let `default` = FirstMoveGuidePreferencesSnapshot()

    public func shouldShowGuide(completedGames: Int, movesInCurrentRun: Int, idleSeconds: Int) -> Bool {
        if dismissOnFirstValidMove && movesInCurrentRun > 0 && trigger != .afterIdle {
            return false
        }
        switch trigger {
        case .off:
            return false
        case .firstGameOnly:
            return completedGames == 0 && movesInCurrentRun == 0
        case .everyNewRun:
            return movesInCurrentRun == 0
        case .afterIdle:
            return idleSeconds >= idleDelaySeconds
        }
    }

    public func validated() -> FirstMoveGuidePreferencesSnapshot {
        FirstMoveGuidePreferencesSnapshot(
            trigger: trigger,
            idleDelaySeconds: idleDelaySeconds,
            opacityPercent: opacityPercent,
            dismissOnFirstValidMove: dismissOnFirstValidMove,
            showDirectionLabel: showDirectionLabel
        )
    }

    private enum CodingKeys: String, CodingKey {
        case trigger
        case idleDelaySeconds
        case opacityPercent
        case dismissOnFirstValidMove
        case showDirectionLabel
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let trigger = try container.decodeIfPresent(FirstMoveGuideTrigger.self, forKey: .trigger) ?? .firstGameOnly
        let idleDelay = try container.decodeIfPresent(Int.self, forKey: .idleDelaySeconds)
            ?? FirstMoveGuideBounds.defaultIdleDelaySeconds
        let opacity = try container.decodeIfPresent(Int.self, forKey: .opacityPercent)
            ?? FirstMoveGuideBounds.defaultOpacityPercent
        let dismiss = try container.decodeIfPresent(Bool.self, forKey: .dismissOnFirstValidMove) ?? true
        let showLabel = try container.decodeIfPresent(Bool.self, forKey: .showDirectionLabel) ?? true

        guard FirstMoveGuideBounds.isValidIdleDelaySeconds(idleDelay) else {
            throw DecodingError.dataCorruptedError(
                forKey: .idleDelaySeconds,
                in: container,
                debugDescription: "idleDelaySeconds out of bounds"
            )
        }
        guard FirstMoveGuideBounds.isValidOpacityPercent(opacity) else {
            throw DecodingError.dataCorruptedError(
                forKey: .opacityPercent,
                in: container,
                debugDescription: "opacityPercent out of bounds"
            )
        }

        self.init(
            trigger: trigger,
            idleDelaySeconds: idleDelay,
            opacityPercent: opacity,
            dismissOnFirstValidMove: dismiss,
            showDirectionLabel: showLabel
        )
    }
}

public enum FirstMoveGuidePreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed(String)

    public var userMessage: String {
        switch self {
        case .corruptedData:
            return "Saved first-move guide settings could not be read."
        case .saveFailed(let detail):
            return "Could not save first-move guide settings: \(detail)"
        }
    }
}

public protocol FirstMoveGuidePreferencesStore: AnyObject {
    func load() -> Result<FirstMoveGuidePreferencesSnapshot?, FirstMoveGuidePreferencesError>
    func save(_ snapshot: FirstMoveGuidePreferencesSnapshot) -> Result<Void, FirstMoveGuidePreferencesError>
    func clear() -> Result<Void, FirstMoveGuidePreferencesError>
}

public final class InMemoryFirstMoveGuidePreferencesStore: FirstMoveGuidePreferencesStore {
    public private(set) var stored: FirstMoveGuidePreferencesSnapshot?
    public private(set) var saveCallCount: Int = 0
    public private(set) var clearCallCount: Int = 0
    public var nextLoadError: FirstMoveGuidePreferencesError?
    public var nextSaveError: FirstMoveGuidePreferencesError?
    public var nextClearError: FirstMoveGuidePreferencesError?

    public init(initial: FirstMoveGuidePreferencesSnapshot? = nil) {
        self.stored = initial
    }

    public func load() -> Result<FirstMoveGuidePreferencesSnapshot?, FirstMoveGuidePreferencesError> {
        if let error = nextLoadError {
            nextLoadError = nil
            return .failure(error)
        }
        return .success(stored?.validated())
    }

    public func save(_ snapshot: FirstMoveGuidePreferencesSnapshot) -> Result<Void, FirstMoveGuidePreferencesError> {
        saveCallCount += 1
        if let error = nextSaveError {
            nextSaveError = nil
            return .failure(error)
        }
        stored = snapshot.validated()
        return .success(())
    }

    public func clear() -> Result<Void, FirstMoveGuidePreferencesError> {
        clearCallCount += 1
        if let error = nextClearError {
            nextClearError = nil
            return .failure(error)
        }
        stored = nil
        return .success(())
    }
}

public final class UserDefaultsFirstMoveGuidePreferencesStore: FirstMoveGuidePreferencesStore {
    public static let defaultStorageKey = "com.puzzlegame.firstMoveGuidePreferences.v1"

    private let defaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        defaults: UserDefaults = .standard,
        storageKey: String = UserDefaultsFirstMoveGuidePreferencesStore.defaultStorageKey
    ) {
        self.defaults = defaults
        self.storageKey = storageKey
    }

    public func load() -> Result<FirstMoveGuidePreferencesSnapshot?, FirstMoveGuidePreferencesError> {
        guard let data = defaults.data(forKey: storageKey) else {
            return .success(nil)
        }
        do {
            let decoded = try decoder.decode(FirstMoveGuidePreferencesSnapshot.self, from: data)
            return .success(decoded.validated())
        } catch {
            return .failure(.corruptedData)
        }
    }

    public func save(_ snapshot: FirstMoveGuidePreferencesSnapshot) -> Result<Void, FirstMoveGuidePreferencesError> {
        do {
            let data = try encoder.encode(snapshot.validated())
            defaults.set(data, forKey: storageKey)
            return .success(())
        } catch {
            return .failure(.saveFailed(error.localizedDescription))
        }
    }

    public func clear() -> Result<Void, FirstMoveGuidePreferencesError> {
        defaults.removeObject(forKey: storageKey)
        return .success(())
    }
}

@MainActor
public final class FirstMoveGuidePreferencesController: ObservableObject {
    @Published public private(set) var snapshot: FirstMoveGuidePreferencesSnapshot
    @Published public private(set) var error: FirstMoveGuidePreferencesError?

    private let store: FirstMoveGuidePreferencesStore

    public init(store: FirstMoveGuidePreferencesStore = InMemoryFirstMoveGuidePreferencesStore()) {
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
    public func setTrigger(_ trigger: FirstMoveGuideTrigger) -> Bool {
        apply(
            FirstMoveGuidePreferencesSnapshot(
                trigger: trigger,
                idleDelaySeconds: snapshot.idleDelaySeconds,
                opacityPercent: snapshot.opacityPercent,
                dismissOnFirstValidMove: snapshot.dismissOnFirstValidMove,
                showDirectionLabel: snapshot.showDirectionLabel
            )
        )
    }

    @discardableResult
    public func setIdleDelaySeconds(_ seconds: Int) -> Bool {
        apply(
            FirstMoveGuidePreferencesSnapshot(
                trigger: snapshot.trigger,
                idleDelaySeconds: seconds,
                opacityPercent: snapshot.opacityPercent,
                dismissOnFirstValidMove: snapshot.dismissOnFirstValidMove,
                showDirectionLabel: snapshot.showDirectionLabel
            )
        )
    }

    @discardableResult
    public func setOpacityPercent(_ percent: Int) -> Bool {
        apply(
            FirstMoveGuidePreferencesSnapshot(
                trigger: snapshot.trigger,
                idleDelaySeconds: snapshot.idleDelaySeconds,
                opacityPercent: percent,
                dismissOnFirstValidMove: snapshot.dismissOnFirstValidMove,
                showDirectionLabel: snapshot.showDirectionLabel
            )
        )
    }

    @discardableResult
    public func setDismissOnFirstValidMove(_ enabled: Bool) -> Bool {
        apply(
            FirstMoveGuidePreferencesSnapshot(
                trigger: snapshot.trigger,
                idleDelaySeconds: snapshot.idleDelaySeconds,
                opacityPercent: snapshot.opacityPercent,
                dismissOnFirstValidMove: enabled,
                showDirectionLabel: snapshot.showDirectionLabel
            )
        )
    }

    @discardableResult
    public func setShowDirectionLabel(_ enabled: Bool) -> Bool {
        apply(
            FirstMoveGuidePreferencesSnapshot(
                trigger: snapshot.trigger,
                idleDelaySeconds: snapshot.idleDelaySeconds,
                opacityPercent: snapshot.opacityPercent,
                dismissOnFirstValidMove: snapshot.dismissOnFirstValidMove,
                showDirectionLabel: enabled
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

    private func apply(_ candidate: FirstMoveGuidePreferencesSnapshot) -> Bool {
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

public struct FirstMoveGuidePreferencesErrorBannerView: View {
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

public struct FirstMoveGuidePreferencesCardView: View {
    @ObservedObject public var controller: FirstMoveGuidePreferencesController

    public init(controller: FirstMoveGuidePreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let error = controller.error {
                FirstMoveGuidePreferencesErrorBannerView(
                    message: error.userMessage,
                    onDismiss: { controller.dismissError() }
                )
            }
            Picker(
                "Guide Trigger",
                selection: Binding(
                    get: { controller.snapshot.trigger },
                    set: { _ = controller.setTrigger($0) }
                )
            ) {
                ForEach(FirstMoveGuideTrigger.allCases) { option in
                    Text(option.displayName).tag(option)
                }
            }
            Stepper(
                "Idle Delay: \(controller.snapshot.idleDelaySeconds)s",
                value: Binding(
                    get: { controller.snapshot.idleDelaySeconds },
                    set: { _ = controller.setIdleDelaySeconds($0) }
                ),
                in: FirstMoveGuideBounds.minIdleDelaySeconds...FirstMoveGuideBounds.maxIdleDelaySeconds
            )
            .disabled(controller.snapshot.trigger != .afterIdle)
            Stepper(
                "Opacity: \(controller.snapshot.opacityPercent)%",
                value: Binding(
                    get: { controller.snapshot.opacityPercent },
                    set: { _ = controller.setOpacityPercent($0) }
                ),
                in: FirstMoveGuideBounds.minOpacityPercent...FirstMoveGuideBounds.maxOpacityPercent,
                step: 5
            )
            .disabled(controller.snapshot.trigger == .off)
            Toggle(
                "Dismiss on First Valid Move",
                isOn: Binding(
                    get: { controller.snapshot.dismissOnFirstValidMove },
                    set: { _ = controller.setDismissOnFirstValidMove($0) }
                )
            )
            .disabled(controller.snapshot.trigger == .off)
            Toggle(
                "Show Direction Label",
                isOn: Binding(
                    get: { controller.snapshot.showDirectionLabel },
                    set: { _ = controller.setShowDirectionLabel($0) }
                )
            )
            .disabled(controller.snapshot.trigger == .off)
        }
    }
}
#endif
