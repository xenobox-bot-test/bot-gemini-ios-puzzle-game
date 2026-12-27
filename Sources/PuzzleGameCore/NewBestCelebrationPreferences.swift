import Foundation

public enum NewBestCelebrationBounds {
    public static let minBannerDurationSeconds: Int = 1
    public static let maxBannerDurationSeconds: Int = 8
    public static let defaultBannerDurationSeconds: Int = 3
    public static let minPreviousBestThreshold: Int = 0
    public static let maxPreviousBestThreshold: Int = 100_000
    public static let defaultPreviousBestThreshold: Int = 100

    public static func isValidBannerDurationSeconds(_ value: Int) -> Bool {
        value >= minBannerDurationSeconds && value <= maxBannerDurationSeconds
    }

    public static func clampBannerDurationSeconds(_ value: Int) -> Int {
        Swift.min(maxBannerDurationSeconds, Swift.max(minBannerDurationSeconds, value))
    }

    public static func isValidPreviousBestThreshold(_ value: Int) -> Bool {
        value >= minPreviousBestThreshold && value <= maxPreviousBestThreshold
    }

    public static func clampPreviousBestThreshold(_ value: Int) -> Int {
        Swift.min(maxPreviousBestThreshold, Swift.max(minPreviousBestThreshold, value))
    }
}

public enum NewBestCelebrationTiming: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case off
    case onGameOver
    case liveAndGameOver

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .off:
            return "Off"
        case .onGameOver:
            return "On Game Over"
        case .liveAndGameOver:
            return "Live & Game Over"
        }
    }
}

public enum NewBestCelebrationStyle: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case subtleBanner
    case goldenGlow
    case fullConfetti

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .subtleBanner:
            return "Subtle Banner"
        case .goldenGlow:
            return "Golden Glow"
        case .fullConfetti:
            return "Full Confetti"
        }
    }
}

public struct NewBestCelebrationPreferencesSnapshot: Codable, Equatable, Sendable {
    public let timing: NewBestCelebrationTiming
    public let style: NewBestCelebrationStyle
    public let bannerDurationSeconds: Int
    public let minPreviousBestThreshold: Int
    public let playHapticPulse: Bool
    public let dimBoardDuringCelebration: Bool

    public init(
        timing: NewBestCelebrationTiming = .liveAndGameOver,
        style: NewBestCelebrationStyle = .goldenGlow,
        bannerDurationSeconds: Int = NewBestCelebrationBounds.defaultBannerDurationSeconds,
        minPreviousBestThreshold: Int = NewBestCelebrationBounds.defaultPreviousBestThreshold,
        playHapticPulse: Bool = true,
        dimBoardDuringCelebration: Bool = false
    ) {
        self.timing = timing
        self.style = style
        self.bannerDurationSeconds = NewBestCelebrationBounds.clampBannerDurationSeconds(bannerDurationSeconds)
        self.minPreviousBestThreshold = NewBestCelebrationBounds.clampPreviousBestThreshold(minPreviousBestThreshold)
        self.playHapticPulse = playHapticPulse
        self.dimBoardDuringCelebration = dimBoardDuringCelebration
    }

    public static let `default` = NewBestCelebrationPreferencesSnapshot()

    public func shouldCelebrate(previousBest: Int, currentScore: Int, isGameOver: Bool) -> Bool {
        guard currentScore > previousBest else {
            return false
        }
        guard previousBest >= minPreviousBestThreshold else {
            return false
        }
        switch timing {
        case .off:
            return false
        case .onGameOver:
            return isGameOver
        case .liveAndGameOver:
            return true
        }
    }

    public func validated() -> NewBestCelebrationPreferencesSnapshot {
        NewBestCelebrationPreferencesSnapshot(
            timing: timing,
            style: style,
            bannerDurationSeconds: bannerDurationSeconds,
            minPreviousBestThreshold: minPreviousBestThreshold,
            playHapticPulse: playHapticPulse,
            dimBoardDuringCelebration: dimBoardDuringCelebration
        )
    }

    private enum CodingKeys: String, CodingKey {
        case timing
        case style
        case bannerDurationSeconds
        case minPreviousBestThreshold
        case playHapticPulse
        case dimBoardDuringCelebration
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let timing = try container.decodeIfPresent(NewBestCelebrationTiming.self, forKey: .timing) ?? .liveAndGameOver
        let style = try container.decodeIfPresent(NewBestCelebrationStyle.self, forKey: .style) ?? .goldenGlow
        let duration = try container.decodeIfPresent(Int.self, forKey: .bannerDurationSeconds)
            ?? NewBestCelebrationBounds.defaultBannerDurationSeconds
        let threshold = try container.decodeIfPresent(Int.self, forKey: .minPreviousBestThreshold)
            ?? NewBestCelebrationBounds.defaultPreviousBestThreshold
        let haptic = try container.decodeIfPresent(Bool.self, forKey: .playHapticPulse) ?? true
        let dim = try container.decodeIfPresent(Bool.self, forKey: .dimBoardDuringCelebration) ?? false

        guard NewBestCelebrationBounds.isValidBannerDurationSeconds(duration) else {
            throw DecodingError.dataCorruptedError(
                forKey: .bannerDurationSeconds,
                in: container,
                debugDescription: "bannerDurationSeconds out of bounds"
            )
        }
        guard NewBestCelebrationBounds.isValidPreviousBestThreshold(threshold) else {
            throw DecodingError.dataCorruptedError(
                forKey: .minPreviousBestThreshold,
                in: container,
                debugDescription: "minPreviousBestThreshold out of bounds"
            )
        }

        self.init(
            timing: timing,
            style: style,
            bannerDurationSeconds: duration,
            minPreviousBestThreshold: threshold,
            playHapticPulse: haptic,
            dimBoardDuringCelebration: dim
        )
    }
}

public enum NewBestCelebrationPreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed(String)

    public var userMessage: String {
        switch self {
        case .corruptedData:
            return "Saved new best celebration settings could not be read."
        case .saveFailed(let detail):
            return "Could not save new best celebration settings: \(detail)"
        }
    }
}

public protocol NewBestCelebrationPreferencesStore: AnyObject {
    func load() -> Result<NewBestCelebrationPreferencesSnapshot?, NewBestCelebrationPreferencesError>
    func save(_ snapshot: NewBestCelebrationPreferencesSnapshot) -> Result<Void, NewBestCelebrationPreferencesError>
    func clear() -> Result<Void, NewBestCelebrationPreferencesError>
}

public final class InMemoryNewBestCelebrationPreferencesStore: NewBestCelebrationPreferencesStore {
    public private(set) var stored: NewBestCelebrationPreferencesSnapshot?
    public private(set) var saveCallCount: Int = 0
    public private(set) var clearCallCount: Int = 0
    public var nextLoadError: NewBestCelebrationPreferencesError?
    public var nextSaveError: NewBestCelebrationPreferencesError?
    public var nextClearError: NewBestCelebrationPreferencesError?

    public init(initial: NewBestCelebrationPreferencesSnapshot? = nil) {
        self.stored = initial
    }

    public func load() -> Result<NewBestCelebrationPreferencesSnapshot?, NewBestCelebrationPreferencesError> {
        if let error = nextLoadError {
            nextLoadError = nil
            return .failure(error)
        }
        return .success(stored?.validated())
    }

    public func save(_ snapshot: NewBestCelebrationPreferencesSnapshot) -> Result<Void, NewBestCelebrationPreferencesError> {
        saveCallCount += 1
        if let error = nextSaveError {
            nextSaveError = nil
            return .failure(error)
        }
        stored = snapshot.validated()
        return .success(())
    }

    public func clear() -> Result<Void, NewBestCelebrationPreferencesError> {
        clearCallCount += 1
        if let error = nextClearError {
            nextClearError = nil
            return .failure(error)
        }
        stored = nil
        return .success(())
    }
}

public final class UserDefaultsNewBestCelebrationPreferencesStore: NewBestCelebrationPreferencesStore {
    public static let defaultStorageKey = "com.puzzlegame.newBestCelebrationPreferences.v1"

    private let defaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        defaults: UserDefaults = .standard,
        storageKey: String = UserDefaultsNewBestCelebrationPreferencesStore.defaultStorageKey
    ) {
        self.defaults = defaults
        self.storageKey = storageKey
    }

    public func load() -> Result<NewBestCelebrationPreferencesSnapshot?, NewBestCelebrationPreferencesError> {
        guard let data = defaults.data(forKey: storageKey) else {
            return .success(nil)
        }
        do {
            let decoded = try decoder.decode(NewBestCelebrationPreferencesSnapshot.self, from: data)
            return .success(decoded.validated())
        } catch {
            return .failure(.corruptedData)
        }
    }

    public func save(_ snapshot: NewBestCelebrationPreferencesSnapshot) -> Result<Void, NewBestCelebrationPreferencesError> {
        do {
            let data = try encoder.encode(snapshot.validated())
            defaults.set(data, forKey: storageKey)
            return .success(())
        } catch {
            return .failure(.saveFailed(error.localizedDescription))
        }
    }

    public func clear() -> Result<Void, NewBestCelebrationPreferencesError> {
        defaults.removeObject(forKey: storageKey)
        return .success(())
    }
}

@MainActor
public final class NewBestCelebrationPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: NewBestCelebrationPreferencesSnapshot
    @Published public private(set) var error: NewBestCelebrationPreferencesError?

    private let store: NewBestCelebrationPreferencesStore

    public init(store: NewBestCelebrationPreferencesStore = InMemoryNewBestCelebrationPreferencesStore()) {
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
    public func setTiming(_ timing: NewBestCelebrationTiming) -> Bool {
        apply(
            NewBestCelebrationPreferencesSnapshot(
                timing: timing,
                style: snapshot.style,
                bannerDurationSeconds: snapshot.bannerDurationSeconds,
                minPreviousBestThreshold: snapshot.minPreviousBestThreshold,
                playHapticPulse: snapshot.playHapticPulse,
                dimBoardDuringCelebration: snapshot.dimBoardDuringCelebration
            )
        )
    }

    @discardableResult
    public func setStyle(_ style: NewBestCelebrationStyle) -> Bool {
        apply(
            NewBestCelebrationPreferencesSnapshot(
                timing: snapshot.timing,
                style: style,
                bannerDurationSeconds: snapshot.bannerDurationSeconds,
                minPreviousBestThreshold: snapshot.minPreviousBestThreshold,
                playHapticPulse: snapshot.playHapticPulse,
                dimBoardDuringCelebration: snapshot.dimBoardDuringCelebration
            )
        )
    }

    @discardableResult
    public func setBannerDurationSeconds(_ seconds: Int) -> Bool {
        apply(
            NewBestCelebrationPreferencesSnapshot(
                timing: snapshot.timing,
                style: snapshot.style,
                bannerDurationSeconds: seconds,
                minPreviousBestThreshold: snapshot.minPreviousBestThreshold,
                playHapticPulse: snapshot.playHapticPulse,
                dimBoardDuringCelebration: snapshot.dimBoardDuringCelebration
            )
        )
    }

    @discardableResult
    public func setMinPreviousBestThreshold(_ threshold: Int) -> Bool {
        apply(
            NewBestCelebrationPreferencesSnapshot(
                timing: snapshot.timing,
                style: snapshot.style,
                bannerDurationSeconds: snapshot.bannerDurationSeconds,
                minPreviousBestThreshold: threshold,
                playHapticPulse: snapshot.playHapticPulse,
                dimBoardDuringCelebration: snapshot.dimBoardDuringCelebration
            )
        )
    }

    @discardableResult
    public func setPlayHapticPulse(_ enabled: Bool) -> Bool {
        apply(
            NewBestCelebrationPreferencesSnapshot(
                timing: snapshot.timing,
                style: snapshot.style,
                bannerDurationSeconds: snapshot.bannerDurationSeconds,
                minPreviousBestThreshold: snapshot.minPreviousBestThreshold,
                playHapticPulse: enabled,
                dimBoardDuringCelebration: snapshot.dimBoardDuringCelebration
            )
        )
    }

    @discardableResult
    public func setDimBoardDuringCelebration(_ enabled: Bool) -> Bool {
        apply(
            NewBestCelebrationPreferencesSnapshot(
                timing: snapshot.timing,
                style: snapshot.style,
                bannerDurationSeconds: snapshot.bannerDurationSeconds,
                minPreviousBestThreshold: snapshot.minPreviousBestThreshold,
                playHapticPulse: snapshot.playHapticPulse,
                dimBoardDuringCelebration: enabled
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

    private func apply(_ candidate: NewBestCelebrationPreferencesSnapshot) -> Bool {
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

public struct NewBestCelebrationPreferencesErrorBannerView: View {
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

public struct NewBestCelebrationPreferencesCardView: View {
    @ObservedObject public var controller: NewBestCelebrationPreferencesController

    public init(controller: NewBestCelebrationPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let error = controller.error {
                NewBestCelebrationPreferencesErrorBannerView(
                    message: error.userMessage,
                    onDismiss: { controller.dismissError() }
                )
            }
            Picker(
                "Timing",
                selection: Binding(
                    get: { controller.snapshot.timing },
                    set: { _ = controller.setTiming($0) }
                )
            ) {
                ForEach(NewBestCelebrationTiming.allCases) { option in
                    Text(option.displayName).tag(option)
                }
            }
            Picker(
                "Style",
                selection: Binding(
                    get: { controller.snapshot.style },
                    set: { _ = controller.setStyle($0) }
                )
            ) {
                ForEach(NewBestCelebrationStyle.allCases) { option in
                    Text(option.displayName).tag(option)
                }
            }
            .disabled(controller.snapshot.timing == .off)
            Stepper(
                "Banner Duration: \(controller.snapshot.bannerDurationSeconds)s",
                value: Binding(
                    get: { controller.snapshot.bannerDurationSeconds },
                    set: { _ = controller.setBannerDurationSeconds($0) }
                ),
                in: NewBestCelebrationBounds.minBannerDurationSeconds...NewBestCelebrationBounds.maxBannerDurationSeconds
            )
            .disabled(controller.snapshot.timing == .off)
            Stepper(
                "Min Previous Best: \(controller.snapshot.minPreviousBestThreshold)",
                value: Binding(
                    get: { controller.snapshot.minPreviousBestThreshold },
                    set: { _ = controller.setMinPreviousBestThreshold($0) }
                ),
                in: NewBestCelebrationBounds.minPreviousBestThreshold...NewBestCelebrationBounds.maxPreviousBestThreshold,
                step: 100
            )
            .disabled(controller.snapshot.timing == .off)
            Toggle(
                "Play Haptic Pulse",
                isOn: Binding(
                    get: { controller.snapshot.playHapticPulse },
                    set: { _ = controller.setPlayHapticPulse($0) }
                )
            )
            .disabled(controller.snapshot.timing == .off)
            Toggle(
                "Dim Board During Celebration",
                isOn: Binding(
                    get: { controller.snapshot.dimBoardDuringCelebration },
                    set: { _ = controller.setDimBoardDuringCelebration($0) }
                )
            )
            .disabled(controller.snapshot.timing == .off)
        }
    }
}
#endif
