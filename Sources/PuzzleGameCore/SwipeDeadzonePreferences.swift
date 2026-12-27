import Foundation

public enum SwipeDeadzoneBounds {
    public static let minDistancePoints: Int = 8
    public static let maxDistancePoints: Int = 64
    public static let defaultDistancePoints: Int = 24

    public static let minDiagonalToleranceDegrees: Int = 5
    public static let maxDiagonalToleranceDegrees: Int = 40
    public static let defaultDiagonalToleranceDegrees: Int = 20

    public static func isValidDistancePoints(_ value: Int) -> Bool {
        value >= minDistancePoints && value <= maxDistancePoints
    }

    public static func clampDistancePoints(_ value: Int) -> Int {
        Swift.min(maxDistancePoints, Swift.max(minDistancePoints, value))
    }

    public static func isValidDiagonalToleranceDegrees(_ value: Int) -> Bool {
        value >= minDiagonalToleranceDegrees && value <= maxDiagonalToleranceDegrees
    }

    public static func clampDiagonalToleranceDegrees(_ value: Int) -> Int {
        Swift.min(maxDiagonalToleranceDegrees, Swift.max(minDiagonalToleranceDegrees, value))
    }
}

public enum SwipeDeadzoneProfile: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case responsive
    case balanced
    case strict

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .responsive:
            return "Responsive"
        case .balanced:
            return "Balanced"
        case .strict:
            return "Strict"
        }
    }

    public var multiplier: Double {
        switch self {
        case .responsive:
            return 0.8
        case .balanced:
            return 1.0
        case .strict:
            return 1.25
        }
    }
}

public struct SwipeDeadzonePreferencesSnapshot: Codable, Equatable, Sendable {
    public let isEnabled: Bool
    public let profile: SwipeDeadzoneProfile
    public let distancePoints: Int
    public let diagonalToleranceDegrees: Int
    public let ignoreEdgeStarts: Bool

    public init(
        isEnabled: Bool = true,
        profile: SwipeDeadzoneProfile = .balanced,
        distancePoints: Int = SwipeDeadzoneBounds.defaultDistancePoints,
        diagonalToleranceDegrees: Int = SwipeDeadzoneBounds.defaultDiagonalToleranceDegrees,
        ignoreEdgeStarts: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.profile = profile
        self.distancePoints = SwipeDeadzoneBounds.clampDistancePoints(distancePoints)
        self.diagonalToleranceDegrees = SwipeDeadzoneBounds.clampDiagonalToleranceDegrees(diagonalToleranceDegrees)
        self.ignoreEdgeStarts = ignoreEdgeStarts
    }

    public static let `default` = SwipeDeadzonePreferencesSnapshot()

    public func effectiveThreshold() -> Double {
        guard isEnabled else {
            return 0
        }
        let base = Double(distancePoints)
        let factor = profile.multiplier
        guard base.isFinite, factor.isFinite else {
            return Double(SwipeDeadzoneBounds.defaultDistancePoints)
        }
        return base * factor
    }

    public func isAcceptedSwipe(deltaX: Double, deltaY: Double) -> Bool {
        guard deltaX.isFinite, deltaY.isFinite else {
            return false
        }
        let distance = hypot(deltaX, deltaY)
        guard distance.isFinite, distance >= effectiveThreshold() else {
            return false
        }
        if !isEnabled {
            return distance > 0
        }
        let absX = abs(deltaX)
        let absY = abs(deltaY)
        let major = Swift.max(absX, absY)
        let minor = Swift.min(absX, absY)
        guard major > 0 else {
            return false
        }
        let angleDegrees = atan2(minor, major) * 180.0 / .pi
        guard angleDegrees.isFinite else {
            return false
        }
        return angleDegrees <= Double(diagonalToleranceDegrees)
    }

    public func validated() -> SwipeDeadzonePreferencesSnapshot {
        SwipeDeadzonePreferencesSnapshot(
            isEnabled: isEnabled,
            profile: profile,
            distancePoints: distancePoints,
            diagonalToleranceDegrees: diagonalToleranceDegrees,
            ignoreEdgeStarts: ignoreEdgeStarts
        )
    }

    private enum CodingKeys: String, CodingKey {
        case isEnabled
        case profile
        case distancePoints
        case diagonalToleranceDegrees
        case ignoreEdgeStarts
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let isEnabled = try container.decode(Bool.self, forKey: .isEnabled)
        let profile = try container.decode(SwipeDeadzoneProfile.self, forKey: .profile)
        let distancePoints = try container.decode(Int.self, forKey: .distancePoints)
        let diagonalToleranceDegrees = try container.decode(Int.self, forKey: .diagonalToleranceDegrees)
        let ignoreEdgeStarts = try container.decode(Bool.self, forKey: .ignoreEdgeStarts)

        guard SwipeDeadzoneBounds.isValidDistancePoints(distancePoints) else {
            throw DecodingError.dataCorruptedError(
                forKey: .distancePoints,
                in: container,
                debugDescription: "distancePoints out of range"
            )
        }
        guard SwipeDeadzoneBounds.isValidDiagonalToleranceDegrees(diagonalToleranceDegrees) else {
            throw DecodingError.dataCorruptedError(
                forKey: .diagonalToleranceDegrees,
                in: container,
                debugDescription: "diagonalToleranceDegrees out of range"
            )
        }

        self.isEnabled = isEnabled
        self.profile = profile
        self.distancePoints = distancePoints
        self.diagonalToleranceDegrees = diagonalToleranceDegrees
        self.ignoreEdgeStarts = ignoreEdgeStarts
    }
}

public enum SwipeDeadzonePreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed(String)

    public var displayMessage: String {
        switch self {
        case .corruptedData:
            return "Saved swipe deadzone preferences are corrupted. Defaults were restored."
        case .saveFailed(let reason):
            return "Could not save swipe deadzone preferences: \(reason)"
        }
    }
}

public protocol SwipeDeadzonePreferencesStore: AnyObject {
    func load() -> Result<SwipeDeadzonePreferencesSnapshot?, SwipeDeadzonePreferencesError>
    func save(_ snapshot: SwipeDeadzonePreferencesSnapshot) -> Result<Void, SwipeDeadzonePreferencesError>
    func clear() -> Result<Void, SwipeDeadzonePreferencesError>
}

public final class InMemorySwipeDeadzonePreferencesStore: SwipeDeadzonePreferencesStore {
    private var stored: SwipeDeadzonePreferencesSnapshot?
    public var nextLoadError: SwipeDeadzonePreferencesError?
    public var nextSaveError: SwipeDeadzonePreferencesError?
    public var nextClearError: SwipeDeadzonePreferencesError?
    public private(set) var saveCount: Int = 0
    public private(set) var clearCount: Int = 0

    public init(initial: SwipeDeadzonePreferencesSnapshot? = nil) {
        self.stored = initial
    }

    public func load() -> Result<SwipeDeadzonePreferencesSnapshot?, SwipeDeadzonePreferencesError> {
        if let error = nextLoadError {
            nextLoadError = nil
            return .failure(error)
        }
        return .success(stored)
    }

    public func save(_ snapshot: SwipeDeadzonePreferencesSnapshot) -> Result<Void, SwipeDeadzonePreferencesError> {
        if let error = nextSaveError {
            nextSaveError = nil
            return .failure(error)
        }
        stored = snapshot.validated()
        saveCount += 1
        return .success(())
    }

    public func clear() -> Result<Void, SwipeDeadzonePreferencesError> {
        if let error = nextClearError {
            nextClearError = nil
            return .failure(error)
        }
        stored = nil
        clearCount += 1
        return .success(())
    }
}

public final class UserDefaultsSwipeDeadzonePreferencesStore: SwipeDeadzonePreferencesStore {
    public static let defaultStorageKey = "com.puzzlegame.swipeDeadzonePreferences.v1"

    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = UserDefaultsSwipeDeadzonePreferencesStore.defaultStorageKey
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() -> Result<SwipeDeadzonePreferencesSnapshot?, SwipeDeadzonePreferencesError> {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return .success(nil)
        }
        do {
            let decoded = try decoder.decode(SwipeDeadzonePreferencesSnapshot.self, from: data)
            return .success(decoded)
        } catch {
            return .failure(.corruptedData)
        }
    }

    public func save(_ snapshot: SwipeDeadzonePreferencesSnapshot) -> Result<Void, SwipeDeadzonePreferencesError> {
        do {
            let data = try encoder.encode(snapshot.validated())
            userDefaults.set(data, forKey: storageKey)
            return .success(())
        } catch {
            return .failure(.saveFailed(error.localizedDescription))
        }
    }

    public func clear() -> Result<Void, SwipeDeadzonePreferencesError> {
        userDefaults.removeObject(forKey: storageKey)
        return .success(())
    }
}

@MainActor
public final class SwipeDeadzonePreferencesController: ObservableObject {
    @Published public private(set) var snapshot: SwipeDeadzonePreferencesSnapshot
    @Published public private(set) var error: SwipeDeadzonePreferencesError?

    private let store: SwipeDeadzonePreferencesStore

    public init(store: SwipeDeadzonePreferencesStore = UserDefaultsSwipeDeadzonePreferencesStore()) {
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
        apply(SwipeDeadzonePreferencesSnapshot(
            isEnabled: value,
            profile: snapshot.profile,
            distancePoints: snapshot.distancePoints,
            diagonalToleranceDegrees: snapshot.diagonalToleranceDegrees,
            ignoreEdgeStarts: snapshot.ignoreEdgeStarts
        ))
    }

    @discardableResult
    public func setProfile(_ value: SwipeDeadzoneProfile) -> Bool {
        apply(SwipeDeadzonePreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            profile: value,
            distancePoints: snapshot.distancePoints,
            diagonalToleranceDegrees: snapshot.diagonalToleranceDegrees,
            ignoreEdgeStarts: snapshot.ignoreEdgeStarts
        ))
    }

    @discardableResult
    public func setDistancePoints(_ value: Int) -> Bool {
        apply(SwipeDeadzonePreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            profile: snapshot.profile,
            distancePoints: value,
            diagonalToleranceDegrees: snapshot.diagonalToleranceDegrees,
            ignoreEdgeStarts: snapshot.ignoreEdgeStarts
        ))
    }

    @discardableResult
    public func setDiagonalToleranceDegrees(_ value: Int) -> Bool {
        apply(SwipeDeadzonePreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            profile: snapshot.profile,
            distancePoints: snapshot.distancePoints,
            diagonalToleranceDegrees: value,
            ignoreEdgeStarts: snapshot.ignoreEdgeStarts
        ))
    }

    @discardableResult
    public func setIgnoreEdgeStarts(_ value: Bool) -> Bool {
        apply(SwipeDeadzonePreferencesSnapshot(
            isEnabled: snapshot.isEnabled,
            profile: snapshot.profile,
            distancePoints: snapshot.distancePoints,
            diagonalToleranceDegrees: snapshot.diagonalToleranceDegrees,
            ignoreEdgeStarts: value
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

    private func apply(_ candidate: SwipeDeadzonePreferencesSnapshot) -> Bool {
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

public struct SwipeDeadzonePreferencesErrorBannerView: View {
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

public struct SwipeDeadzonePreferencesCardView: View {
    @ObservedObject private var controller: SwipeDeadzonePreferencesController

    public init(controller: SwipeDeadzonePreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Swipe Deadzone")
                .font(.headline)

            if let error = controller.error {
                SwipeDeadzonePreferencesErrorBannerView(
                    message: error.displayMessage,
                    onDismiss: { controller.dismissError() }
                )
            }

            Toggle(
                "Enable Deadzone Filter",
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
                ForEach(SwipeDeadzoneProfile.allCases) { profile in
                    Text(profile.displayName).tag(profile)
                }
            }
            .disabled(!controller.snapshot.isEnabled)

            Stepper(
                value: Binding(
                    get: { controller.snapshot.distancePoints },
                    set: { controller.setDistancePoints($0) }
                ),
                in: SwipeDeadzoneBounds.minDistancePoints...SwipeDeadzoneBounds.maxDistancePoints,
                step: 4
            ) {
                Text("Distance: \(controller.snapshot.distancePoints) pt")
            }
            .disabled(!controller.snapshot.isEnabled)

            Stepper(
                value: Binding(
                    get: { controller.snapshot.diagonalToleranceDegrees },
                    set: { controller.setDiagonalToleranceDegrees($0) }
                ),
                in: SwipeDeadzoneBounds.minDiagonalToleranceDegrees...SwipeDeadzoneBounds.maxDiagonalToleranceDegrees,
                step: 5
            ) {
                Text("Angle Tolerance: \(controller.snapshot.diagonalToleranceDegrees) deg")
            }
            .disabled(!controller.snapshot.isEnabled)

            Toggle(
                "Ignore Screen-Edge Starts",
                isOn: Binding(
                    get: { controller.snapshot.ignoreEdgeStarts },
                    set: { controller.setIgnoreEdgeStarts($0) }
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
