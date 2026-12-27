import Foundation

public enum SwipeDeadZoneBounds {
    public static let minThresholdPoints: Int = 12
    public static let maxThresholdPoints: Int = 60
    public static let defaultThresholdPoints: Int = 24

    public static let minDominanceRatioPercent: Int = 110
    public static let maxDominanceRatioPercent: Int = 200
    public static let defaultDominanceRatioPercent: Int = 135

    public static func isValidThresholdPoints(_ value: Int) -> Bool {
        value >= minThresholdPoints && value <= maxThresholdPoints
    }

    public static func clampThresholdPoints(_ value: Int) -> Int {
        Swift.min(maxThresholdPoints, Swift.max(minThresholdPoints, value))
    }

    public static func isValidDominanceRatioPercent(_ value: Int) -> Bool {
        value >= minDominanceRatioPercent && value <= maxDominanceRatioPercent
    }

    public static func clampDominanceRatioPercent(_ value: Int) -> Int {
        Swift.min(maxDominanceRatioPercent, Swift.max(minDominanceRatioPercent, value))
    }
}

public enum SwipeDeadZoneProfile: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case responsive
    case balanced
    case steady

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .responsive:
            return "Responsive"
        case .balanced:
            return "Balanced"
        case .steady:
            return "Steady"
        }
    }

    public var recommendedThresholdPoints: Int {
        switch self {
        case .responsive:
            return 16
        case .balanced:
            return 24
        case .steady:
            return 36
        }
    }

    public var recommendedDominanceRatioPercent: Int {
        switch self {
        case .responsive:
            return 120
        case .balanced:
            return 135
        case .steady:
            return 160
        }
    }
}

public enum SwipeDeadZoneDirection: String, CaseIterable, Codable, Equatable, Sendable {
    case left
    case right
    case up
    case down
}

public struct SwipeDeadZonePreferencesSnapshot: Codable, Equatable, Sendable {
    public let isEnabled: Bool
    public let profile: SwipeDeadZoneProfile
    public let thresholdPoints: Int
    public let dominanceRatioPercent: Int
    public let ignoreDiagonalFlicks: Bool

    public init(
        isEnabled: Bool = true,
        profile: SwipeDeadZoneProfile = .balanced,
        thresholdPoints: Int = SwipeDeadZoneBounds.defaultThresholdPoints,
        dominanceRatioPercent: Int = SwipeDeadZoneBounds.defaultDominanceRatioPercent,
        ignoreDiagonalFlicks: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.profile = profile
        self.thresholdPoints = SwipeDeadZoneBounds.clampThresholdPoints(thresholdPoints)
        self.dominanceRatioPercent = SwipeDeadZoneBounds.clampDominanceRatioPercent(dominanceRatioPercent)
        self.ignoreDiagonalFlicks = ignoreDiagonalFlicks
    }

    public static let `default` = SwipeDeadZonePreferencesSnapshot()

    public func effectiveThresholdPoints() -> Double {
        guard isEnabled else {
            return Double(SwipeDeadZoneBounds.minThresholdPoints)
        }
        return Double(thresholdPoints)
    }

    public func resolveDirection(deltaX: Double, deltaY: Double) -> SwipeDeadZoneDirection? {
        guard deltaX.isFinite, deltaY.isFinite else {
            return nil
        }
        let absX = abs(deltaX)
        let absY = abs(deltaY)
        guard absX.isFinite, absY.isFinite else {
            return nil
        }
        let threshold = effectiveThresholdPoints()
        guard threshold.isFinite, Swift.max(absX, absY) >= threshold else {
            return nil
        }

        let isHorizontal = absX >= absY
        let primary = isHorizontal ? absX : absY
        let secondary = isHorizontal ? absY : absX

        if isEnabled && ignoreDiagonalFlicks && secondary > 0 {
            let ratio = Double(dominanceRatioPercent) / 100.0
            guard ratio.isFinite else {
                return nil
            }
            if secondary > primary / ratio {
                return nil
            }
        } else if secondary == primary {
            return nil
        }

        if isHorizontal {
            return deltaX > 0 ? .right : .left
        }
        return deltaY > 0 ? .down : .up
    }

    public func validated() -> SwipeDeadZonePreferencesSnapshot {
        SwipeDeadZonePreferencesSnapshot(
            isEnabled: isEnabled,
            profile: profile,
            thresholdPoints: thresholdPoints,
            dominanceRatioPercent: dominanceRatioPercent,
            ignoreDiagonalFlicks: ignoreDiagonalFlicks
        )
    }

    private enum CodingKeys: String, CodingKey {
        case isEnabled
        case profile
        case thresholdPoints
        case dominanceRatioPercent
        case ignoreDiagonalFlicks
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let isEnabled = try container.decode(Bool.self, forKey: .isEnabled)
        let profile = try container.decode(SwipeDeadZoneProfile.self, forKey: .profile)
        let thresholdPoints = try container.decode(Int.self, forKey: .thresholdPoints)
        let dominanceRatioPercent = try container.decode(Int.self, forKey: .dominanceRatioPercent)
        let ignoreDiagonalFlicks = try container.decode(Bool.self, forKey: .ignoreDiagonalFlicks)

        guard SwipeDeadZoneBounds.isValidThresholdPoints(thresholdPoints) else {
            throw DecodingError.dataCorruptedError(
                forKey: .thresholdPoints,
                in: container,
                debugDescription: "thresholdPoints out of range"
            )
        }
        guard SwipeDeadZoneBounds.isValidDominanceRatioPercent(dominanceRatioPercent) else {
            throw DecodingError.dataCorruptedError(
                forKey: .dominanceRatioPercent,
                in: container,
                debugDescription: "dominanceRatioPercent out of range"
            )
        }

        self.isEnabled = isEnabled
        self.profile = profile
        self.thresholdPoints = thresholdPoints
        self.dominanceRatioPercent = dominanceRatioPercent
        self.ignoreDiagonalFlicks = ignoreDiagonalFlicks
    }
}

public enum SwipeDeadZonePreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed(String)

    public var displayMessage: String {
        switch self {
        case .corruptedData:
            return "Saved swipe dead zone preferences are corrupted. Defaults were restored."
        case .saveFailed(let reason):
            return "Could not save swipe dead zone preferences: \(reason)"
        }
    }
}

public protocol SwipeDeadZonePreferencesStore: AnyObject {
    func load() -> Result<SwipeDeadZonePreferencesSnapshot?, SwipeDeadZonePreferencesError>
    func save(_ snapshot: SwipeDeadZonePreferencesSnapshot) -> Result<Void, SwipeDeadZonePreferencesError>
    func clear() -> Result<Void, SwipeDeadZonePreferencesError>
}

public final class InMemorySwipeDeadZonePreferencesStore: SwipeDeadZonePreferencesStore {
    private var stored: SwipeDeadZonePreferencesSnapshot?
    public var nextLoadError: SwipeDeadZonePreferencesError?
    public var nextSaveError: SwipeDeadZonePreferencesError?
    public var nextClearError: SwipeDeadZonePreferencesError?
    public private(set) var saveCount: Int = 0
    public private(set) var clearCount: Int = 0

    public init(initial: SwipeDeadZonePreferencesSnapshot? = nil) {
        self.stored = initial
    }

    public func load() -> Result<SwipeDeadZonePreferencesSnapshot?, SwipeDeadZonePreferencesError> {
        if let error = nextLoadError {
            nextLoadError = nil
            return .failure(error)
        }
        return .success(stored)
    }

    public func save(_ snapshot: SwipeDeadZonePreferencesSnapshot) -> Result<Void, SwipeDeadZonePreferencesError> {
        if let error = nextSaveError {
            nextSaveError = nil
            return .failure(error)
        }
        stored = snapshot.validated()
        saveCount += 1
        return .success(())
    }

    public func clear() -> Result<Void, SwipeDeadZonePreferencesError> {
        if let error = nextClearError {
            nextClearError = nil
            return .failure(error)
        }
        stored = nil
        clearCount += 1
        return .success(())
    }
}

public final class UserDefaultsSwipeDeadZonePreferencesStore: SwipeDeadZonePreferencesStore {
    public static let defaultStorageKey = "com.puzzlegame.swipeDeadZonePreferences.v1"

    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = UserDefaultsSwipeDeadZonePreferencesStore.defaultStorageKey
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() -> Result<SwipeDeadZonePreferencesSnapshot?, SwipeDeadZonePreferencesError> {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return .success(nil)
        }
        do {
            let decoded = try decoder.decode(SwipeDeadZonePreferencesSnapshot.self, from: data)
            return .success(decoded)
        } catch {
            return .failure(.corruptedData)
        }
    }

    public func save(_ snapshot: SwipeDeadZonePreferencesSnapshot) -> Result<Void, SwipeDeadZonePreferencesError> {
        do {
            let data = try encoder.encode(snapshot.validated())
            userDefaults.set(data, forKey: storageKey)
            return .success(())
        } catch {
            return .failure(.saveFailed(error.localizedDescription))
        }
    }

    public func clear() -> Result<Void, SwipeDeadZonePreferencesError> {
        userDefaults.removeObject(forKey: storageKey)
        return .success(())
    }
}

@MainActor
public final class SwipeDeadZonePreferencesController: ObservableObject {
    @Published public private(set) var snapshot: SwipeDeadZonePreferencesSnapshot
    @Published public private(set) var error: SwipeDeadZonePreferencesError?

    private let store: SwipeDeadZonePreferencesStore

    public init(store: SwipeDeadZonePreferencesStore = UserDefaultsSwipeDeadZonePreferencesStore()) {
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
        apply(SwipeDeadZonePreferencesSnapshot(
            isEnabled: value,
            profile: snapshot.profile,
            thresholdPoints: snapshot.thresholdPoints,
            dominanceRatioPercent: snapshot.dominanceRatioPercent,
            ignoreDiagonalFlicks: snapshot.ignoreDiagonalFlicks
        ))
    }

    @discardableResult
    public func setProfile(_ value: SwipeDeadZoneProfile) -> Bool {
        apply(SwipeDeadZonePreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            profile: value,
            thresholdPoints: value.recommendedThresholdPoints,
            dominanceRatioPercent: value.recommendedDominanceRatioPercent,
            ignoreDiagonalFlicks: snapshot.ignoreDiagonalFlicks
        ))
    }

    @discardableResult
    public func setThresholdPoints(_ value: Int) -> Bool {
        apply(SwipeDeadZonePreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            profile: snapshot.profile,
            thresholdPoints: value,
            dominanceRatioPercent: snapshot.dominanceRatioPercent,
            ignoreDiagonalFlicks: snapshot.ignoreDiagonalFlicks
        ))
    }

    @discardableResult
    public func setDominanceRatioPercent(_ value: Int) -> Bool {
        apply(SwipeDeadZonePreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            profile: snapshot.profile,
            thresholdPoints: snapshot.thresholdPoints,
            dominanceRatioPercent: value,
            ignoreDiagonalFlicks: snapshot.ignoreDiagonalFlicks
        ))
    }

    @discardableResult
    public func setIgnoreDiagonalFlicks(_ value: Bool) -> Bool {
        apply(SwipeDeadZonePreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            profile: snapshot.profile,
            thresholdPoints: snapshot.thresholdPoints,
            dominanceRatioPercent: snapshot.dominanceRatioPercent,
            ignoreDiagonalFlicks: value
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

    private func apply(_ candidate: SwipeDeadZonePreferencesSnapshot) -> Bool {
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

public struct SwipeDeadZonePreferencesErrorBannerView: View {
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

public struct SwipeDeadZonePreferencesCardView: View {
    @ObservedObject private var controller: SwipeDeadZonePreferencesController

    public init(controller: SwipeDeadZonePreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Swipe Dead Zone")
                .font(.headline)

            if let error = controller.error {
                SwipeDeadZonePreferencesErrorBannerView(
                    message: error.displayMessage,
                    onDismiss: { controller.dismissError() }
                )
            }

            Toggle(
                "Enable Dead Zone Guard",
                isOn: Binding(
                    get: { controller.snapshot.isEnabled },
                    set: { controller.setEnabled($0) }
                )
            )

            Picker(
                "Sensitivity Profile",
                selection: Binding(
                    get: { controller.snapshot.profile },
                    set: { controller.setProfile($0) }
                )
            ) {
                ForEach(SwipeDeadZoneProfile.allCases) { profile in
                    Text(profile.displayName).tag(profile)
                }
            }
            .disabled(!controller.snapshot.isEnabled)

            Stepper(
                value: Binding(
                    get: { controller.snapshot.thresholdPoints },
                    set: { controller.setThresholdPoints($0) }
                ),
                in: SwipeDeadZoneBounds.minThresholdPoints...SwipeDeadZoneBounds.maxThresholdPoints,
                step: 2
            ) {
                Text("Minimum Distance: \(controller.snapshot.thresholdPoints) pt")
            }
            .disabled(!controller.snapshot.isEnabled)

            Stepper(
                value: Binding(
                    get: { controller.snapshot.dominanceRatioPercent },
                    set: { controller.setDominanceRatioPercent($0) }
                ),
                in: SwipeDeadZoneBounds.minDominanceRatioPercent...SwipeDeadZoneBounds.maxDominanceRatioPercent,
                step: 5
            ) {
                Text("Axis Dominance: \(controller.snapshot.dominanceRatioPercent)%")
            }
            .disabled(!controller.snapshot.isEnabled || !controller.snapshot.ignoreDiagonalFlicks)

            Toggle(
                "Ignore Diagonal Flicks",
                isOn: Binding(
                    get: { controller.snapshot.ignoreDiagonalFlicks },
                    set: { controller.setIgnoreDiagonalFlicks($0) }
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
