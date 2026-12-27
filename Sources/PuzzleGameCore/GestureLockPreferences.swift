import Foundation

public enum GestureLockBounds {
    public static let minDiagonalToleranceDegrees: Int = 15
    public static let maxDiagonalToleranceDegrees: Int = 45
    public static let defaultDiagonalToleranceDegrees: Int = 30
    public static let minSwipeHoldMilliseconds: Int = 0
    public static let maxSwipeHoldMilliseconds: Int = 250
    public static let defaultSwipeHoldMilliseconds: Int = 40

    public static func isValidDiagonalToleranceDegrees(_ value: Int) -> Bool {
        value >= minDiagonalToleranceDegrees && value <= maxDiagonalToleranceDegrees
    }

    public static func clampDiagonalToleranceDegrees(_ value: Int) -> Int {
        Swift.min(maxDiagonalToleranceDegrees, Swift.max(minDiagonalToleranceDegrees, value))
    }

    public static func isValidSwipeHoldMilliseconds(_ value: Int) -> Bool {
        value >= minSwipeHoldMilliseconds && value <= maxSwipeHoldMilliseconds
    }

    public static func clampSwipeHoldMilliseconds(_ value: Int) -> Int {
        Swift.min(maxSwipeHoldMilliseconds, Swift.max(minSwipeHoldMilliseconds, value))
    }
}

public struct GestureLockPreferencesSnapshot: Codable, Equatable, Sendable {
    public let edgeGestureProtectionEnabled: Bool
    public let lockOrientationDuringMatch: Bool
    public let diagonalToleranceDegrees: Int
    public let minimumSwipeHoldMilliseconds: Int

    public init(
        edgeGestureProtectionEnabled: Bool = true,
        lockOrientationDuringMatch: Bool = true,
        diagonalToleranceDegrees: Int = GestureLockBounds.defaultDiagonalToleranceDegrees,
        minimumSwipeHoldMilliseconds: Int = GestureLockBounds.defaultSwipeHoldMilliseconds
    ) {
        self.edgeGestureProtectionEnabled = edgeGestureProtectionEnabled
        self.lockOrientationDuringMatch = lockOrientationDuringMatch
        self.diagonalToleranceDegrees = GestureLockBounds.clampDiagonalToleranceDegrees(diagonalToleranceDegrees)
        self.minimumSwipeHoldMilliseconds = GestureLockBounds.clampSwipeHoldMilliseconds(minimumSwipeHoldMilliseconds)
    }

    private enum CodingKeys: String, CodingKey {
        case edgeGestureProtectionEnabled
        case lockOrientationDuringMatch
        case diagonalToleranceDegrees
        case minimumSwipeHoldMilliseconds
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let decodedTolerance = try container.decode(Int.self, forKey: .diagonalToleranceDegrees)
        guard GestureLockBounds.isValidDiagonalToleranceDegrees(decodedTolerance) else {
            throw DecodingError.dataCorruptedError(
                forKey: .diagonalToleranceDegrees,
                in: container,
                debugDescription: "diagonalToleranceDegrees must be between 15 and 45"
            )
        }
        let decodedHold = try container.decode(Int.self, forKey: .minimumSwipeHoldMilliseconds)
        guard GestureLockBounds.isValidSwipeHoldMilliseconds(decodedHold) else {
            throw DecodingError.dataCorruptedError(
                forKey: .minimumSwipeHoldMilliseconds,
                in: container,
                debugDescription: "minimumSwipeHoldMilliseconds must be between 0 and 250"
            )
        }
        self.edgeGestureProtectionEnabled = try container.decode(Bool.self, forKey: .edgeGestureProtectionEnabled)
        self.lockOrientationDuringMatch = try container.decode(Bool.self, forKey: .lockOrientationDuringMatch)
        self.diagonalToleranceDegrees = decodedTolerance
        self.minimumSwipeHoldMilliseconds = decodedHold
    }

    public static let `default` = GestureLockPreferencesSnapshot()

    public func isWithinAxisTolerance(deviationFromAxisDegrees: Double) -> Bool {
        guard deviationFromAxisDegrees.isFinite, deviationFromAxisDegrees >= 0 else {
            return false
        }
        return deviationFromAxisDegrees <= Double(diagonalToleranceDegrees)
    }

    public func shouldAcceptSwipe(deviationFromAxisDegrees: Double, holdMilliseconds: Int) -> Bool {
        guard holdMilliseconds >= minimumSwipeHoldMilliseconds else {
            return false
        }
        return isWithinAxisTolerance(deviationFromAxisDegrees: deviationFromAxisDegrees)
    }
}

public enum GestureLockPreferencesError: Error, Equatable, Sendable {
    case loadFailed(String)
    case saveFailed(String)
    case corruptedData(String)

    public var message: String {
        switch self {
        case .loadFailed(let detail):
            return "Failed to load gesture lock preferences: \(detail)"
        case .saveFailed(let detail):
            return "Failed to save gesture lock preferences: \(detail)"
        case .corruptedData(let detail):
            return "Gesture lock preferences were corrupted: \(detail)"
        }
    }
}

public protocol GestureLockPreferencesStore: AnyObject {
    func load() throws -> GestureLockPreferencesSnapshot?
    func save(_ snapshot: GestureLockPreferencesSnapshot) throws
    func clear() throws
}

public final class InMemoryGestureLockPreferencesStore: GestureLockPreferencesStore {
    public private(set) var storedSnapshot: GestureLockPreferencesSnapshot?
    public private(set) var saveCallCount: Int = 0
    public private(set) var clearCallCount: Int = 0
    public var forcedLoadError: GestureLockPreferencesError?
    public var forcedSaveError: GestureLockPreferencesError?

    public init(initialSnapshot: GestureLockPreferencesSnapshot? = nil) {
        self.storedSnapshot = initialSnapshot
    }

    public func load() throws -> GestureLockPreferencesSnapshot? {
        if let forcedLoadError {
            throw forcedLoadError
        }
        return storedSnapshot
    }

    public func save(_ snapshot: GestureLockPreferencesSnapshot) throws {
        if let forcedSaveError {
            throw forcedSaveError
        }
        saveCallCount += 1
        storedSnapshot = snapshot
    }

    public func clear() throws {
        clearCallCount += 1
        storedSnapshot = nil
    }
}

public final class UserDefaultsGestureLockPreferencesStore: GestureLockPreferencesStore {
    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = "com.puzzlegame.gestureLockPreferences.v1"
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() throws -> GestureLockPreferencesSnapshot? {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return nil
        }
        do {
            return try decoder.decode(GestureLockPreferencesSnapshot.self, from: data)
        } catch {
            throw GestureLockPreferencesError.corruptedData(error.localizedDescription)
        }
    }

    public func save(_ snapshot: GestureLockPreferencesSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: storageKey)
        } catch {
            throw GestureLockPreferencesError.saveFailed(error.localizedDescription)
        }
    }

    public func clear() throws {
        userDefaults.removeObject(forKey: storageKey)
    }
}

@MainActor
public final class GestureLockPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: GestureLockPreferencesSnapshot
    @Published public private(set) var error: GestureLockPreferencesError?

    private let store: GestureLockPreferencesStore

    public init(store: GestureLockPreferencesStore) {
        self.store = store
        do {
            if let loaded = try store.load() {
                self.snapshot = loaded
                self.error = nil
            } else {
                self.snapshot = .default
                self.error = nil
            }
        } catch let prefError as GestureLockPreferencesError {
            self.snapshot = .default
            self.error = prefError
        } catch {
            self.snapshot = .default
            self.error = .loadFailed(error.localizedDescription)
        }
    }

    @discardableResult
    public func setEdgeGestureProtectionEnabled(_ enabled: Bool) -> Bool {
        apply(
            GestureLockPreferencesSnapshot(
                edgeGestureProtectionEnabled: enabled,
                lockOrientationDuringMatch: snapshot.lockOrientationDuringMatch,
                diagonalToleranceDegrees: snapshot.diagonalToleranceDegrees,
                minimumSwipeHoldMilliseconds: snapshot.minimumSwipeHoldMilliseconds
            )
        )
    }

    @discardableResult
    public func setLockOrientationDuringMatch(_ locked: Bool) -> Bool {
        apply(
            GestureLockPreferencesSnapshot(
                edgeGestureProtectionEnabled: snapshot.edgeGestureProtectionEnabled,
                lockOrientationDuringMatch: locked,
                diagonalToleranceDegrees: snapshot.diagonalToleranceDegrees,
                minimumSwipeHoldMilliseconds: snapshot.minimumSwipeHoldMilliseconds
            )
        )
    }

    @discardableResult
    public func setDiagonalToleranceDegrees(_ degrees: Int) -> Bool {
        apply(
            GestureLockPreferencesSnapshot(
                edgeGestureProtectionEnabled: snapshot.edgeGestureProtectionEnabled,
                lockOrientationDuringMatch: snapshot.lockOrientationDuringMatch,
                diagonalToleranceDegrees: degrees,
                minimumSwipeHoldMilliseconds: snapshot.minimumSwipeHoldMilliseconds
            )
        )
    }

    @discardableResult
    public func setMinimumSwipeHoldMilliseconds(_ milliseconds: Int) -> Bool {
        apply(
            GestureLockPreferencesSnapshot(
                edgeGestureProtectionEnabled: snapshot.edgeGestureProtectionEnabled,
                lockOrientationDuringMatch: snapshot.lockOrientationDuringMatch,
                diagonalToleranceDegrees: snapshot.diagonalToleranceDegrees,
                minimumSwipeHoldMilliseconds: milliseconds
            )
        )
    }

    @discardableResult
    public func reset() -> Bool {
        do {
            try store.clear()
            snapshot = .default
            error = nil
            return true
        } catch let prefError as GestureLockPreferencesError {
            error = prefError
            return false
        } catch {
            self.error = .saveFailed(error.localizedDescription)
            return false
        }
    }

    public func clearError() {
        error = nil
    }

    private func apply(_ candidate: GestureLockPreferencesSnapshot) -> Bool {
        if candidate == snapshot {
            return true
        }
        do {
            try store.save(candidate)
            snapshot = candidate
            error = nil
            return true
        } catch let prefError as GestureLockPreferencesError {
            error = prefError
            return false
        } catch {
            self.error = .saveFailed(error.localizedDescription)
            return false
        }
    }
}

#if canImport(SwiftUI)
import SwiftUI

public struct GestureLockPreferencesErrorBannerView: View {
    public let error: GestureLockPreferencesError
    public let onReset: () -> Void

    public init(error: GestureLockPreferencesError, onReset: @escaping () -> Void) {
        self.error = error
        self.onReset = onReset
    }

    public var body: some View {
        HStack(alignment: .center, spacing: 12) {
            Text(error.message)
                .font(.footnote)
                .foregroundColor(.red)
            Spacer()
            Button("Reset", action: onReset)
                .font(.footnote.weight(.semibold))
        }
        .padding(10)
        .background(Color.red.opacity(0.08))
        .cornerRadius(8)
    }
}

public struct GestureLockPreferencesCardView: View {
    @ObservedObject private var controller: GestureLockPreferencesController

    public init(controller: GestureLockPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let error = controller.error {
                GestureLockPreferencesErrorBannerView(error: error) {
                    _ = controller.reset()
                }
            }
            Toggle(
                "Protect Screen Edges During Play",
                isOn: Binding(
                    get: { controller.snapshot.edgeGestureProtectionEnabled },
                    set: { _ = controller.setEdgeGestureProtectionEnabled($0) }
                )
            )
            Toggle(
                "Lock Orientation During Match",
                isOn: Binding(
                    get: { controller.snapshot.lockOrientationDuringMatch },
                    set: { _ = controller.setLockOrientationDuringMatch($0) }
                )
            )
            Stepper(
                "Diagonal Tolerance: \(controller.snapshot.diagonalToleranceDegrees) deg",
                value: Binding(
                    get: { controller.snapshot.diagonalToleranceDegrees },
                    set: { _ = controller.setDiagonalToleranceDegrees($0) }
                ),
                in: GestureLockBounds.minDiagonalToleranceDegrees...GestureLockBounds.maxDiagonalToleranceDegrees,
                step: 5
            )
            Stepper(
                "Minimum Swipe Hold: \(controller.snapshot.minimumSwipeHoldMilliseconds) ms",
                value: Binding(
                    get: { controller.snapshot.minimumSwipeHoldMilliseconds },
                    set: { _ = controller.setMinimumSwipeHoldMilliseconds($0) }
                ),
                in: GestureLockBounds.minSwipeHoldMilliseconds...GestureLockBounds.maxSwipeHoldMilliseconds,
                step: 10
            )
        }
    }
}
#endif
