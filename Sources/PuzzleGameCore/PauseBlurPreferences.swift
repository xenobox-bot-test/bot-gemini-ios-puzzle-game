import Foundation

public enum PauseBlurBounds {
    public static let minBlurRadiusPoints: Int = 2
    public static let maxBlurRadiusPoints: Int = 30
    public static let defaultBlurRadiusPoints: Int = 12

    public static let minDimOpacityPercent: Int = 10
    public static let maxDimOpacityPercent: Int = 90
    public static let defaultDimOpacityPercent: Int = 45

    public static func isValidBlurRadiusPoints(_ value: Int) -> Bool {
        value >= minBlurRadiusPoints && value <= maxBlurRadiusPoints
    }

    public static func clampBlurRadiusPoints(_ value: Int) -> Int {
        Swift.min(maxBlurRadiusPoints, Swift.max(minBlurRadiusPoints, value))
    }

    public static func isValidDimOpacityPercent(_ value: Int) -> Bool {
        value >= minDimOpacityPercent && value <= maxDimOpacityPercent
    }

    public static func clampDimOpacityPercent(_ value: Int) -> Int {
        Swift.min(maxDimOpacityPercent, Swift.max(minDimOpacityPercent, value))
    }
}

public enum PauseBlurStyle: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case ultraThin
    case regular
    case heavy

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .ultraThin:
            return "Ultra Thin"
        case .regular:
            return "Regular"
        case .heavy:
            return "Heavy"
        }
    }
}

public struct PauseBlurPreferencesSnapshot: Codable, Equatable, Sendable {
    public let isEnabled: Bool
    public let style: PauseBlurStyle
    public let blurRadiusPoints: Int
    public let dimOpacityPercent: Int
    public let hideBoardImmediately: Bool

    public init(
        isEnabled: Bool = true,
        style: PauseBlurStyle = .regular,
        blurRadiusPoints: Int = PauseBlurBounds.defaultBlurRadiusPoints,
        dimOpacityPercent: Int = PauseBlurBounds.defaultDimOpacityPercent,
        hideBoardImmediately: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.blurRadiusPoints = PauseBlurBounds.clampBlurRadiusPoints(blurRadiusPoints)
        self.dimOpacityPercent = PauseBlurBounds.clampDimOpacityPercent(dimOpacityPercent)
        self.hideBoardImmediately = hideBoardImmediately
    }

    public static let `default` = PauseBlurPreferencesSnapshot()

    public func interpolatedRadius(progress: Double) -> Double {
        guard isEnabled, progress.isFinite, progress > 0 else {
            return 0
        }
        let clamped = Swift.min(1.0, progress)
        let target = Double(blurRadiusPoints)
        guard target.isFinite else {
            return 0
        }
        return target * clamped
    }

    public func dimOpacity() -> Double {
        guard isEnabled else {
            return 0
        }
        let raw = Double(dimOpacityPercent) / 100.0
        guard raw.isFinite else {
            return 0
        }
        return Swift.min(1.0, Swift.max(0.0, raw))
    }

    public func validated() -> PauseBlurPreferencesSnapshot {
        PauseBlurPreferencesSnapshot(
            isEnabled: isEnabled,
            style: style,
            blurRadiusPoints: blurRadiusPoints,
            dimOpacityPercent: dimOpacityPercent,
            hideBoardImmediately: hideBoardImmediately
        )
    }

    private enum CodingKeys: String, CodingKey {
        case isEnabled
        case style
        case blurRadiusPoints
        case dimOpacityPercent
        case hideBoardImmediately
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let isEnabled = try container.decode(Bool.self, forKey: .isEnabled)
        let style = try container.decode(PauseBlurStyle.self, forKey: .style)
        let blurRadiusPoints = try container.decode(Int.self, forKey: .blurRadiusPoints)
        let dimOpacityPercent = try container.decode(Int.self, forKey: .dimOpacityPercent)
        let hideBoardImmediately = try container.decode(Bool.self, forKey: .hideBoardImmediately)

        guard PauseBlurBounds.isValidBlurRadiusPoints(blurRadiusPoints) else {
            throw DecodingError.dataCorruptedError(
                forKey: .blurRadiusPoints,
                in: container,
                debugDescription: "blurRadiusPoints out of range"
            )
        }
        guard PauseBlurBounds.isValidDimOpacityPercent(dimOpacityPercent) else {
            throw DecodingError.dataCorruptedError(
                forKey: .dimOpacityPercent,
                in: container,
                debugDescription: "dimOpacityPercent out of range"
            )
        }

        self.isEnabled = isEnabled
        self.style = style
        self.blurRadiusPoints = blurRadiusPoints
        self.dimOpacityPercent = dimOpacityPercent
        self.hideBoardImmediately = hideBoardImmediately
    }
}

public enum PauseBlurPreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed(String)

    public var displayMessage: String {
        switch self {
        case .corruptedData:
            return "Saved pause blur preferences are corrupted. Defaults were restored."
        case .saveFailed(let reason):
            return "Could not save pause blur preferences: \(reason)"
        }
    }
}

public protocol PauseBlurPreferencesStore: AnyObject {
    func load() -> Result<PauseBlurPreferencesSnapshot?, PauseBlurPreferencesError>
    func save(_ snapshot: PauseBlurPreferencesSnapshot) -> Result<Void, PauseBlurPreferencesError>
    func clear() -> Result<Void, PauseBlurPreferencesError>
}

public final class InMemoryPauseBlurPreferencesStore: PauseBlurPreferencesStore {
    private var stored: PauseBlurPreferencesSnapshot?
    public var nextLoadError: PauseBlurPreferencesError?
    public var nextSaveError: PauseBlurPreferencesError?
    public var nextClearError: PauseBlurPreferencesError?
    public private(set) var saveCount: Int = 0
    public private(set) var clearCount: Int = 0

    public init(initial: PauseBlurPreferencesSnapshot? = nil) {
        self.stored = initial
    }

    public func load() -> Result<PauseBlurPreferencesSnapshot?, PauseBlurPreferencesError> {
        if let error = nextLoadError {
            nextLoadError = nil
            return .failure(error)
        }
        return .success(stored)
    }

    public func save(_ snapshot: PauseBlurPreferencesSnapshot) -> Result<Void, PauseBlurPreferencesError> {
        if let error = nextSaveError {
            nextSaveError = nil
            return .failure(error)
        }
        stored = snapshot.validated()
        saveCount += 1
        return .success(())
    }

    public func clear() -> Result<Void, PauseBlurPreferencesError> {
        if let error = nextClearError {
            nextClearError = nil
            return .failure(error)
        }
        stored = nil
        clearCount += 1
        return .success(())
    }
}

public final class UserDefaultsPauseBlurPreferencesStore: PauseBlurPreferencesStore {
    public static let defaultStorageKey = "com.puzzlegame.pauseBlurPreferences.v1"

    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = UserDefaultsPauseBlurPreferencesStore.defaultStorageKey
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() -> Result<PauseBlurPreferencesSnapshot?, PauseBlurPreferencesError> {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return .success(nil)
        }
        do {
            let decoded = try decoder.decode(PauseBlurPreferencesSnapshot.self, from: data)
            return .success(decoded)
        } catch {
            return .failure(.corruptedData)
        }
    }

    public func save(_ snapshot: PauseBlurPreferencesSnapshot) -> Result<Void, PauseBlurPreferencesError> {
        do {
            let data = try encoder.encode(snapshot.validated())
            userDefaults.set(data, forKey: storageKey)
            return .success(())
        } catch {
            return .failure(.saveFailed(error.localizedDescription))
        }
    }

    public func clear() -> Result<Void, PauseBlurPreferencesError> {
        userDefaults.removeObject(forKey: storageKey)
        return .success(())
    }
}

@MainActor
public final class PauseBlurPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: PauseBlurPreferencesSnapshot
    @Published public private(set) var error: PauseBlurPreferencesError?

    private let store: PauseBlurPreferencesStore

    public init(store: PauseBlurPreferencesStore = UserDefaultsPauseBlurPreferencesStore()) {
        self.store = store
        switch store.load() {
        case .success(let loaded):
            self.snapshot = loaded ?? .default
            self.error = nil
        case .failure(let loadError):
            self.snapshot = .default
            self.error = loadError
        }
    }

    @discardableResult
    public func setEnabled(_ value: Bool) -> Bool {
        apply(PauseBlurPreferencesSnapshot(
            isEnabled: value,
            style: snapshot.style,
            blurRadiusPoints: snapshot.blurRadiusPoints,
            dimOpacityPercent: snapshot.dimOpacityPercent,
            hideBoardImmediately: snapshot.hideBoardImmediately
        ))
    }

    @discardableResult
    public func setStyle(_ value: PauseBlurStyle) -> Bool {
        apply(PauseBlurPreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            style: value,
            blurRadiusPoints: snapshot.blurRadiusPoints,
            dimOpacityPercent: snapshot.dimOpacityPercent,
            hideBoardImmediately: snapshot.hideBoardImmediately
        ))
    }

    @discardableResult
    public func setBlurRadiusPoints(_ value: Int) -> Bool {
        apply(PauseBlurPreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            style: snapshot.style,
            blurRadiusPoints: value,
            dimOpacityPercent: snapshot.dimOpacityPercent,
            hideBoardImmediately: snapshot.hideBoardImmediately
        ))
    }

    @discardableResult
    public func setDimOpacityPercent(_ value: Int) -> Bool {
        apply(PauseBlurPreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            style: snapshot.style,
            blurRadiusPoints: snapshot.blurRadiusPoints,
            dimOpacityPercent: value,
            hideBoardImmediately: snapshot.hideBoardImmediately
        ))
    }

    @discardableResult
    public func setHideBoardImmediately(_ value: Bool) -> Bool {
        apply(PauseBlurPreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            style: snapshot.style,
            blurRadiusPoints: snapshot.blurRadiusPoints,
            dimOpacityPercent: snapshot.dimOpacityPercent,
            hideBoardImmediately: value
        ))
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

    private func apply(_ candidate: PauseBlurPreferencesSnapshot) -> Bool {
        if candidate == snapshot {
            return true
        }
        switch store.save(candidate) {
        case .success:
            snapshot = candidate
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

public struct PauseBlurPreferencesErrorBannerView: View {
    public let message: String
    public let onDismiss: () -> Void

    public init(message: String, onDismiss: @escaping () -> Void) {
        self.message = message
        self.onDismiss = onDismiss
    }

    public var body: some View {
        HStack(spacing: 12) {
            Text(message)
                .font(.footnote)
                .foregroundColor(.primary)
            Spacer()
            Button("Dismiss", action: onDismiss)
                .font(.footnote.weight(.semibold))
        }
        .padding(12)
        .background(Color.red.opacity(0.12))
        .cornerRadius(10)
    }
}

public struct PauseBlurPreferencesCardView: View {
    @ObservedObject private var controller: PauseBlurPreferencesController

    public init(controller: PauseBlurPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Pause Screen Blur")
                .font(.headline)

            if let error = controller.error {
                PauseBlurPreferencesErrorBannerView(
                    message: error.displayMessage,
                    onDismiss: { controller.dismissError() }
                )
            }

            Toggle(
                "Blur Board When Paused",
                isOn: Binding(
                    get: { controller.snapshot.isEnabled },
                    set: { controller.setEnabled($0) }
                )
            )

            Picker(
                "Blur Style",
                selection: Binding(
                    get: { controller.snapshot.style },
                    set: { controller.setStyle($0) }
                )
            ) {
                ForEach(PauseBlurStyle.allCases) { style in
                    Text(style.displayName).tag(style)
                }
            }
            .disabled(!controller.snapshot.isEnabled)

            Stepper(
                value: Binding(
                    get: { controller.snapshot.blurRadiusPoints },
                    set: { controller.setBlurRadiusPoints($0) }
                ),
                in: PauseBlurBounds.minBlurRadiusPoints...PauseBlurBounds.maxBlurRadiusPoints,
                step: 2
            ) {
                Text("Blur Radius: \(controller.snapshot.blurRadiusPoints) pt")
            }
            .disabled(!controller.snapshot.isEnabled)

            Stepper(
                value: Binding(
                    get: { controller.snapshot.dimOpacityPercent },
                    set: { controller.setDimOpacityPercent($0) }
                ),
                in: PauseBlurBounds.minDimOpacityPercent...PauseBlurBounds.maxDimOpacityPercent,
                step: 5
            ) {
                Text("Dim Opacity: \(controller.snapshot.dimOpacityPercent)%")
            }
            .disabled(!controller.snapshot.isEnabled)

            Toggle(
                "Hide Board Immediately",
                isOn: Binding(
                    get: { controller.snapshot.hideBoardImmediately },
                    set: { controller.setHideBoardImmediately($0) }
                )
            )
            .disabled(!controller.snapshot.isEnabled)

            HStack {
                Spacer()
                Button("Reset Defaults") {
                    controller.reset()
                }
                .font(.subheadline)
            }
        }
        .padding(16)
        .background(Color.secondary.opacity(0.08))
        .cornerRadius(14)
    }
}
#endif
