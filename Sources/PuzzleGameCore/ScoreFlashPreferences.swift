import Foundation

public enum ScoreFlashBounds {
    public static let minDurationMs: Int = 120
    public static let maxDurationMs: Int = 900
    public static let defaultDurationMs: Int = 320

    public static let minPointsThreshold: Int = 4
    public static let maxPointsThreshold: Int = 4096
    public static let defaultPointsThreshold: Int = 64

    public static func isValidDurationMs(_ value: Int) -> Bool {
        value >= minDurationMs && value <= maxDurationMs
    }

    public static func clampDurationMs(_ value: Int) -> Int {
        Swift.min(maxDurationMs, Swift.max(minDurationMs, value))
    }

    public static func isValidPointsThreshold(_ value: Int) -> Bool {
        value >= minPointsThreshold && value <= maxPointsThreshold
    }

    public static func clampPointsThreshold(_ value: Int) -> Int {
        Swift.min(maxPointsThreshold, Swift.max(minPointsThreshold, value))
    }
}

public enum ScoreFlashStyle: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case pulse
    case shimmer
    case pop

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .pulse:
            return "Subtle Pulse"
        case .shimmer:
            return "Shimmer"
        case .pop:
            return "Scale Pop"
        }
    }
}

public struct ScoreFlashPreferencesSnapshot: Codable, Equatable, Sendable {
    public let isEnabled: Bool
    public let style: ScoreFlashStyle
    public let durationMs: Int
    public let pointsThreshold: Int
    public let showFloatingDelta: Bool

    public init(
        isEnabled: Bool = true,
        style: ScoreFlashStyle = .pulse,
        durationMs: Int = ScoreFlashBounds.defaultDurationMs,
        pointsThreshold: Int = ScoreFlashBounds.defaultPointsThreshold,
        showFloatingDelta: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.style = style
        self.durationMs = ScoreFlashBounds.clampDurationMs(durationMs)
        self.pointsThreshold = ScoreFlashBounds.clampPointsThreshold(pointsThreshold)
        self.showFloatingDelta = showFloatingDelta
    }

    public static let `default` = ScoreFlashPreferencesSnapshot()

    public func shouldFlash(pointsGained: Int) -> Bool {
        guard isEnabled else {
            return false
        }
        return pointsGained >= pointsThreshold
    }

    public func flashOpacity(elapsedMs: Double) -> Double {
        guard isEnabled, elapsedMs.isFinite, elapsedMs >= 0 else {
            return 0
        }
        let duration = Double(durationMs)
        guard duration.isFinite, duration > 0, elapsedMs < duration else {
            return 0
        }
        let progress = elapsedMs / duration
        return Swift.max(0, Swift.min(1.0, 1.0 - progress))
    }

    public func validated() -> ScoreFlashPreferencesSnapshot {
        ScoreFlashPreferencesSnapshot(
            isEnabled: isEnabled,
            style: style,
            durationMs: durationMs,
            pointsThreshold: pointsThreshold,
            showFloatingDelta: showFloatingDelta
        )
    }

    private enum CodingKeys: String, CodingKey {
        case isEnabled
        case style
        case durationMs
        case pointsThreshold
        case showFloatingDelta
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let isEnabled = try container.decode(Bool.self, forKey: .isEnabled)
        let style = try container.decode(ScoreFlashStyle.self, forKey: .style)
        let durationMs = try container.decode(Int.self, forKey: .durationMs)
        let pointsThreshold = try container.decode(Int.self, forKey: .pointsThreshold)
        let showFloatingDelta = try container.decode(Bool.self, forKey: .showFloatingDelta)

        guard ScoreFlashBounds.isValidDurationMs(durationMs) else {
            throw DecodingError.dataCorruptedError(
                forKey: .durationMs,
                in: container,
                debugDescription: "durationMs out of range"
            )
        }
        guard ScoreFlashBounds.isValidPointsThreshold(pointsThreshold) else {
            throw DecodingError.dataCorruptedError(
                forKey: .pointsThreshold,
                in: container,
                debugDescription: "pointsThreshold out of range"
            )
        }

        self.isEnabled = isEnabled
        self.style = style
        self.durationMs = durationMs
        self.pointsThreshold = pointsThreshold
        self.showFloatingDelta = showFloatingDelta
    }
}

public enum ScoreFlashPreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed(String)

    public var displayMessage: String {
        switch self {
        case .corruptedData:
            return "Saved score flash preferences are corrupted. Defaults were restored."
        case .saveFailed(let reason):
            return "Could not save score flash preferences: \(reason)"
        }
    }
}

public protocol ScoreFlashPreferencesStore: AnyObject {
    func load() -> Result<ScoreFlashPreferencesSnapshot?, ScoreFlashPreferencesError>
    func save(_ snapshot: ScoreFlashPreferencesSnapshot) -> Result<Void, ScoreFlashPreferencesError>
    func clear() -> Result<Void, ScoreFlashPreferencesError>
}

public final class InMemoryScoreFlashPreferencesStore: ScoreFlashPreferencesStore {
    private var stored: ScoreFlashPreferencesSnapshot?
    public var nextLoadError: ScoreFlashPreferencesError?
    public var nextSaveError: ScoreFlashPreferencesError?
    public var nextClearError: ScoreFlashPreferencesError?
    public private(set) var saveCount: Int = 0
    public private(set) var clearCount: Int = 0

    public init(initial: ScoreFlashPreferencesSnapshot? = nil) {
        self.stored = initial
    }

    public func load() -> Result<ScoreFlashPreferencesSnapshot?, ScoreFlashPreferencesError> {
        if let error = nextLoadError {
            nextLoadError = nil
            return .failure(error)
        }
        return .success(stored)
    }

    public func save(_ snapshot: ScoreFlashPreferencesSnapshot) -> Result<Void, ScoreFlashPreferencesError> {
        if let error = nextSaveError {
            nextSaveError = nil
            return .failure(error)
        }
        stored = snapshot.validated()
        saveCount += 1
        return .success(())
    }

    public func clear() -> Result<Void, ScoreFlashPreferencesError> {
        if let error = nextClearError {
            nextClearError = nil
            return .failure(error)
        }
        stored = nil
        clearCount += 1
        return .success(())
    }
}

public final class UserDefaultsScoreFlashPreferencesStore: ScoreFlashPreferencesStore {
    public static let defaultStorageKey = "com.puzzlegame.scoreFlashPreferences.v1"

    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = UserDefaultsScoreFlashPreferencesStore.defaultStorageKey
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() -> Result<ScoreFlashPreferencesSnapshot?, ScoreFlashPreferencesError> {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return .success(nil)
        }
        do {
            let decoded = try decoder.decode(ScoreFlashPreferencesSnapshot.self, from: data)
            return .success(decoded)
        } catch {
            return .failure(.corruptedData)
        }
    }

    public func save(_ snapshot: ScoreFlashPreferencesSnapshot) -> Result<Void, ScoreFlashPreferencesError> {
        do {
            let data = try encoder.encode(snapshot.validated())
            userDefaults.set(data, forKey: storageKey)
            return .success(())
        } catch {
            return .failure(.saveFailed(error.localizedDescription))
        }
    }

    public func clear() -> Result<Void, ScoreFlashPreferencesError> {
        userDefaults.removeObject(forKey: storageKey)
        return .success(())
    }
}

@MainActor
public final class ScoreFlashPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: ScoreFlashPreferencesSnapshot
    @Published public private(set) var error: ScoreFlashPreferencesError?

    private let store: ScoreFlashPreferencesStore

    public init(store: ScoreFlashPreferencesStore = UserDefaultsScoreFlashPreferencesStore()) {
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
        apply(ScoreFlashPreferencesSnapshot(
            isEnabled: value,
            style: snapshot.style,
            durationMs: snapshot.durationMs,
            pointsThreshold: snapshot.pointsThreshold,
            showFloatingDelta: snapshot.showFloatingDelta
        ))
    }

    @discardableResult
    public func setStyle(_ value: ScoreFlashStyle) -> Bool {
        apply(ScoreFlashPreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            style: value,
            durationMs: snapshot.durationMs,
            pointsThreshold: snapshot.pointsThreshold,
            showFloatingDelta: snapshot.showFloatingDelta
        ))
    }

    @discardableResult
    public func setDurationMs(_ value: Int) -> Bool {
        apply(ScoreFlashPreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            style: snapshot.style,
            durationMs: value,
            pointsThreshold: snapshot.pointsThreshold,
            showFloatingDelta: snapshot.showFloatingDelta
        ))
    }

    @discardableResult
    public func setPointsThreshold(_ value: Int) -> Bool {
        apply(ScoreFlashPreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            style: snapshot.style,
            durationMs: snapshot.durationMs,
            pointsThreshold: value,
            showFloatingDelta: snapshot.showFloatingDelta
        ))
    }

    @discardableResult
    public func setShowFloatingDelta(_ value: Bool) -> Bool {
        apply(ScoreFlashPreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            style: snapshot.style,
            durationMs: snapshot.durationMs,
            pointsThreshold: snapshot.pointsThreshold,
            showFloatingDelta: value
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

    private func apply(_ candidate: ScoreFlashPreferencesSnapshot) -> Bool {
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

public struct ScoreFlashPreferencesErrorBannerView: View {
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

public struct ScoreFlashPreferencesCardView: View {
    @ObservedObject private var controller: ScoreFlashPreferencesController

    public init(controller: ScoreFlashPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Score Flash")
                .font(.headline)

            if let error = controller.error {
                ScoreFlashPreferencesErrorBannerView(
                    message: error.displayMessage,
                    onDismiss: { controller.dismissError() }
                )
            }

            Toggle(
                "Enable Score Flash",
                isOn: Binding(
                    get: { controller.snapshot.isEnabled },
                    set: { controller.setEnabled($0) }
                )
            )

            Picker(
                "Flash Style",
                selection: Binding(
                    get: { controller.snapshot.style },
                    set: { controller.setStyle($0) }
                )
            ) {
                ForEach(ScoreFlashStyle.allCases) { style in
                    Text(style.displayName).tag(style)
                }
            }
            .disabled(!controller.snapshot.isEnabled)

            Stepper(
                value: Binding(
                    get: { controller.snapshot.durationMs },
                    set: { controller.setDurationMs($0) }
                ),
                in: ScoreFlashBounds.minDurationMs...ScoreFlashBounds.maxDurationMs,
                step: 40
            ) {
                Text("Flash Duration: \(controller.snapshot.durationMs) ms")
            }
            .disabled(!controller.snapshot.isEnabled)

            Stepper(
                value: Binding(
                    get: { controller.snapshot.pointsThreshold },
                    set: { controller.setPointsThreshold($0) }
                ),
                in: ScoreFlashBounds.minPointsThreshold...ScoreFlashBounds.maxPointsThreshold,
                step: 4
            ) {
                Text("Minimum Points: \(controller.snapshot.pointsThreshold)")
            }
            .disabled(!controller.snapshot.isEnabled)

            Toggle(
                "Show Floating Score Delta",
                isOn: Binding(
                    get: { controller.snapshot.showFloatingDelta },
                    set: { controller.setShowFloatingDelta($0) }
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
