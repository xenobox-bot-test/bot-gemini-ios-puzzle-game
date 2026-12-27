import Foundation

public enum AndesiteToastPosition: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case top
    case center
    case bottom

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .top:
            return "Top"
        case .center:
            return "Center"
        case .bottom:
            return "Bottom"
        }
    }

    public var verticalAnchorFraction: Double {
        switch self {
        case .top:
            return 0.12
        case .center:
            return 0.5
        case .bottom:
            return 0.84
        }
    }
}

public enum AndesiteComboToastBounds {
    public static let minDurationSeconds: Double = 0.5
    public static let maxDurationSeconds: Double = 4.0
    public static let defaultDurationSeconds: Double = 1.5
    public static let maxEffectiveDurationSeconds: Double = 4.5

    public static let minFontScale: Double = 0.8
    public static let maxFontScale: Double = 1.6
    public static let defaultFontScale: Double = 1.0

    public static let defaultToastPosition: AndesiteToastPosition = .top
    public static let defaultShowStreakNumberEnabled: Bool = true

    public static let maxStreakCount: Double = 20.0

    public static func isValidDurationSeconds(_ value: Double) -> Bool {
        value.isFinite && value >= minDurationSeconds && value <= maxDurationSeconds
    }

    public static func clampDurationSeconds(_ value: Double) -> Double {
        guard value.isFinite else { return defaultDurationSeconds }
        let clamped = min(max(value, minDurationSeconds), maxDurationSeconds)
        return clamped == 0.0 ? 0.0 : clamped
    }

    public static func isValidFontScale(_ value: Double) -> Bool {
        value.isFinite && value >= minFontScale && value <= maxFontScale
    }

    public static func clampFontScale(_ value: Double) -> Double {
        guard value.isFinite else { return defaultFontScale }
        let clamped = min(max(value, minFontScale), maxFontScale)
        return clamped == 0.0 ? 0.0 : clamped
    }
}

public struct AndesiteComboToastPreferencesSnapshot: Codable, Equatable, Sendable {
    public var toastPosition: AndesiteToastPosition
    public var durationSeconds: Double
    public var fontScale: Double
    public var showStreakNumberEnabled: Bool

    public static let `default` = AndesiteComboToastPreferencesSnapshot(
        toastPosition: AndesiteComboToastBounds.defaultToastPosition,
        durationSeconds: AndesiteComboToastBounds.defaultDurationSeconds,
        fontScale: AndesiteComboToastBounds.defaultFontScale,
        showStreakNumberEnabled: AndesiteComboToastBounds.defaultShowStreakNumberEnabled
    )

    public init(
        toastPosition: AndesiteToastPosition = AndesiteComboToastBounds.defaultToastPosition,
        durationSeconds: Double = AndesiteComboToastBounds.defaultDurationSeconds,
        fontScale: Double = AndesiteComboToastBounds.defaultFontScale,
        showStreakNumberEnabled: Bool = AndesiteComboToastBounds.defaultShowStreakNumberEnabled
    ) {
        self.toastPosition = toastPosition
        self.durationSeconds = AndesiteComboToastBounds.clampDurationSeconds(durationSeconds)
        self.fontScale = AndesiteComboToastBounds.clampFontScale(fontScale)
        self.showStreakNumberEnabled = showStreakNumberEnabled
    }

    private enum CodingKeys: String, CodingKey {
        case toastPosition
        case durationSeconds
        case fontScale
        case showStreakNumberEnabled
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let decodedPosition = try container.decode(AndesiteToastPosition.self, forKey: .toastPosition)
        let decodedDuration = try container.decode(Double.self, forKey: .durationSeconds)
        let decodedScale = try container.decode(Double.self, forKey: .fontScale)
        let decodedShowStreak = try container.decode(Bool.self, forKey: .showStreakNumberEnabled)

        guard AndesiteComboToastBounds.isValidDurationSeconds(decodedDuration) else {
            throw DecodingError.dataCorruptedError(
                forKey: .durationSeconds,
                in: container,
                debugDescription: "durationSeconds must be finite and within [0.5, 4.0]."
            )
        }
        guard AndesiteComboToastBounds.isValidFontScale(decodedScale) else {
            throw DecodingError.dataCorruptedError(
                forKey: .fontScale,
                in: container,
                debugDescription: "fontScale must be finite and within [0.8, 1.6]."
            )
        }

        self.toastPosition = decodedPosition
        self.durationSeconds = decodedDuration == 0.0 ? 0.0 : decodedDuration
        self.fontScale = decodedScale == 0.0 ? 0.0 : decodedScale
        self.showStreakNumberEnabled = decodedShowStreak
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(toastPosition, forKey: .toastPosition)
        try container.encode(durationSeconds == 0.0 ? 0.0 : durationSeconds, forKey: .durationSeconds)
        try container.encode(fontScale == 0.0 ? 0.0 : fontScale, forKey: .fontScale)
        try container.encode(showStreakNumberEnabled, forKey: .showStreakNumberEnabled)
    }

    public func effectiveDurationSeconds(streakCount: Double) -> Double {
        let baseDuration = AndesiteComboToastBounds.clampDurationSeconds(durationSeconds)
        let safeStreak: Double
        if streakCount == .infinity {
            safeStreak = AndesiteComboToastBounds.maxStreakCount
        } else if streakCount == -.infinity {
            safeStreak = 0.0
        } else if streakCount.isFinite {
            safeStreak = min(max(streakCount, 0.0), AndesiteComboToastBounds.maxStreakCount)
        } else {
            return baseDuration
        }
        let bonus = (safeStreak / AndesiteComboToastBounds.maxStreakCount) * 0.5
        let total = min(max(baseDuration + bonus, AndesiteComboToastBounds.minDurationSeconds), AndesiteComboToastBounds.maxEffectiveDurationSeconds)
        return total == 0.0 ? 0.0 : total
    }

    public func effectiveFontSizePoints(basePointSize: Double) -> Double {
        guard basePointSize.isFinite, basePointSize > 0.0 else { return 0.0 }
        let safeScale = AndesiteComboToastBounds.clampFontScale(fontScale)
        let result = basePointSize * safeScale
        guard result.isFinite, result > 0.0 else { return 0.0 }
        return result == 0.0 ? 0.0 : result
    }
}

public enum AndesiteComboToastPreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed(String)

    public var message: String {
        switch self {
        case .corruptedData:
            return "Saved combo toast preferences are corrupted."
        case .saveFailed(let reason):
            return "Failed to save combo toast preferences: \(reason)"
        }
    }
}

public protocol AndesiteComboToastPreferencesStore: Sendable {
    func load() -> Result<AndesiteComboToastPreferencesSnapshot, AndesiteComboToastPreferencesError>
    func save(_ snapshot: AndesiteComboToastPreferencesSnapshot) -> Result<Void, AndesiteComboToastPreferencesError>
    func clear() -> Result<Void, AndesiteComboToastPreferencesError>
}

public final class UserDefaultsAndesiteComboToastPreferencesStore: AndesiteComboToastPreferencesStore, @unchecked Sendable {
    public static let defaultStorageKey = "com.puzzlegame.andesiteComboToastPreferences.v1"

    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = UserDefaultsAndesiteComboToastPreferencesStore.defaultStorageKey
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() -> Result<AndesiteComboToastPreferencesSnapshot, AndesiteComboToastPreferencesError> {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return .success(.default)
        }
        do {
            let decoded = try decoder.decode(AndesiteComboToastPreferencesSnapshot.self, from: data)
            return .success(decoded)
        } catch {
            return .failure(.corruptedData)
        }
    }

    public func save(_ snapshot: AndesiteComboToastPreferencesSnapshot) -> Result<Void, AndesiteComboToastPreferencesError> {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: storageKey)
            return .success(())
        } catch {
            return .failure(.saveFailed(error.localizedDescription))
        }
    }

    public func clear() -> Result<Void, AndesiteComboToastPreferencesError> {
        userDefaults.removeObject(forKey: storageKey)
        return .success(())
    }
}

public final class InMemoryAndesiteComboToastPreferencesStore: AndesiteComboToastPreferencesStore, @unchecked Sendable {
    private let lock = NSLock()
    private var snapshot: AndesiteComboToastPreferencesSnapshot?
    private var forcedLoadError: AndesiteComboToastPreferencesError?
    private var forcedSaveError: AndesiteComboToastPreferencesError?

    public init(initialSnapshot: AndesiteComboToastPreferencesSnapshot? = nil) {
        self.snapshot = initialSnapshot
    }

    public func setForcedLoadError(_ error: AndesiteComboToastPreferencesError?) {
        lock.lock()
        defer { lock.unlock() }
        forcedLoadError = error
    }

    public func setForcedSaveError(_ error: AndesiteComboToastPreferencesError?) {
        lock.lock()
        defer { lock.unlock() }
        forcedSaveError = error
    }

    public func load() -> Result<AndesiteComboToastPreferencesSnapshot, AndesiteComboToastPreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        if let error = forcedLoadError {
            return .failure(error)
        }
        return .success(snapshot ?? .default)
    }

    public func save(_ snapshot: AndesiteComboToastPreferencesSnapshot) -> Result<Void, AndesiteComboToastPreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        if let error = forcedSaveError {
            return .failure(error)
        }
        self.snapshot = snapshot
        return .success(())
    }

    public func clear() -> Result<Void, AndesiteComboToastPreferencesError> {
        lock.lock()
        defer { lock.unlock() }
        if let error = forcedSaveError {
            return .failure(error)
        }
        snapshot = nil
        return .success(())
    }
}

#if canImport(Combine) && canImport(SwiftUI)
import Combine
import SwiftUI

@MainActor
public final class AndesiteComboToastPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: AndesiteComboToastPreferencesSnapshot
    @Published public private(set) var error: AndesiteComboToastPreferencesError?

    private let store: AndesiteComboToastPreferencesStore

    public init(store: AndesiteComboToastPreferencesStore = UserDefaultsAndesiteComboToastPreferencesStore()) {
        self.store = store
        switch store.load() {
        case .success(let loaded):
            self.snapshot = loaded
            self.error = nil
        case .failure(let loadError):
            self.snapshot = .default
            self.error = loadError
        }
    }

    public func setToastPosition(_ position: AndesiteToastPosition) {
        var next = snapshot
        next.toastPosition = position
        persist(next)
    }

    public func setDurationSeconds(_ seconds: Double) {
        var next = snapshot
        next.durationSeconds = AndesiteComboToastBounds.clampDurationSeconds(seconds)
        persist(next)
    }

    public func setFontScale(_ scale: Double) {
        var next = snapshot
        next.fontScale = AndesiteComboToastBounds.clampFontScale(scale)
        persist(next)
    }

    public func setShowStreakNumberEnabled(_ enabled: Bool) {
        var next = snapshot
        next.showStreakNumberEnabled = enabled
        persist(next)
    }

    public func reset() {
        switch store.clear() {
        case .success:
            snapshot = .default
            error = nil
        case .failure(let clearError):
            error = clearError
        }
    }

    public func dismissError() {
        error = nil
    }

    private func persist(_ next: AndesiteComboToastPreferencesSnapshot) {
        switch store.save(next) {
        case .success:
            snapshot = next
            error = nil
        case .failure(let saveError):
            error = saveError
        }
    }
}

public struct AndesiteComboToastErrorBannerView: View {
    public let error: AndesiteComboToastPreferencesError
    public let onDismiss: () -> Void

    public init(error: AndesiteComboToastPreferencesError, onDismiss: @escaping () -> Void) {
        self.error = error
        self.onDismiss = onDismiss
    }

    public var body: some View {
        HStack {
            Text(error.message)
                .font(.footnote)
                .foregroundColor(.red)
            Spacer()
            Button("Dismiss", action: onDismiss)
                .font(.footnote)
        }
        .padding(8)
        .background(Color.red.opacity(0.1))
        .cornerRadius(8)
    }
}

public struct AndesiteComboToastPreferencesCardView: View {
    @ObservedObject public var controller: AndesiteComboToastPreferencesController

    public init(controller: AndesiteComboToastPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Combo Toast")
                .font(.headline)

            if let error = controller.error {
                AndesiteComboToastErrorBannerView(error: error) {
                    controller.dismissError()
                }
            }

            Picker(
                "Position",
                selection: Binding(
                    get: { controller.snapshot.toastPosition },
                    set: { controller.setToastPosition($0) }
                )
            ) {
                ForEach(AndesiteToastPosition.allCases) { position in
                    Text(position.displayName).tag(position)
                }
            }
            .pickerStyle(.segmented)

            VStack(alignment: .leading, spacing: 4) {
                Text(String(format: "Duration: %.1fs", controller.snapshot.durationSeconds))
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.durationSeconds },
                        set: { controller.setDurationSeconds($0) }
                    ),
                    in: AndesiteComboToastBounds.minDurationSeconds...AndesiteComboToastBounds.maxDurationSeconds
                )
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("Font scale: \(Int((controller.snapshot.fontScale * 100.0).rounded()))%")
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.fontScale },
                        set: { controller.setFontScale($0) }
                    ),
                    in: AndesiteComboToastBounds.minFontScale...AndesiteComboToastBounds.maxFontScale
                )
            }

            Toggle(
                "Show streak number",
                isOn: Binding(
                    get: { controller.snapshot.showStreakNumberEnabled },
                    set: { controller.setShowStreakNumberEnabled($0) }
                )
            )

            Button("Reset to Default") {
                controller.reset()
            }
            .font(.subheadline)
        }
        .padding()
        .background(Color.secondary.opacity(0.08))
        .cornerRadius(12)
    }
}
#endif
