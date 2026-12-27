import Foundation

public enum OneHandedReachBounds {
    public static let minVerticalShiftFraction: Double = 0.0
    public static let maxVerticalShiftFraction: Double = 0.25
    public static let minBoardScale: Double = 0.75
    public static let maxBoardScale: Double = 1.0

    public static func isValidVerticalShift(_ value: Double) -> Bool {
        value.isFinite && value >= minVerticalShiftFraction && value <= maxVerticalShiftFraction
    }

    public static func isValidBoardScale(_ value: Double) -> Bool {
        value.isFinite && value >= minBoardScale && value <= maxBoardScale
    }
}

public enum PreferredPlayHand: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case auto
    case left
    case right

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .auto:
            return "Automatic"
        case .left:
            return "Left Hand"
        case .right:
            return "Right Hand"
        }
    }
}

public struct OneHandedReachPreferencesSnapshot: Codable, Equatable, Sendable {
    public let enabled: Bool
    public let preferredHand: PreferredPlayHand
    public let boardScale: Double
    public let verticalShiftFraction: Double
    public let compactHUD: Bool

    public init(
        enabled: Bool = false,
        preferredHand: PreferredPlayHand = .auto,
        boardScale: Double = 0.9,
        verticalShiftFraction: Double = 0.1,
        compactHUD: Bool = true
    ) {
        self.enabled = enabled
        self.preferredHand = preferredHand
        self.boardScale = Self.clamp(
            boardScale,
            min: OneHandedReachBounds.minBoardScale,
            max: OneHandedReachBounds.maxBoardScale,
            fallback: 0.9
        )
        self.verticalShiftFraction = Self.clamp(
            verticalShiftFraction,
            min: OneHandedReachBounds.minVerticalShiftFraction,
            max: OneHandedReachBounds.maxVerticalShiftFraction,
            fallback: 0.1
        )
        self.compactHUD = compactHUD
    }

    private static func clamp(_ value: Double, min lower: Double, max upper: Double, fallback: Double) -> Double {
        guard value.isFinite else {
            return fallback
        }
        return Swift.min(upper, Swift.max(lower, value))
    }

    private enum CodingKeys: String, CodingKey {
        case enabled
        case preferredHand
        case boardScale
        case verticalShiftFraction
        case compactHUD
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let decodedScale = try container.decode(Double.self, forKey: .boardScale)
        guard OneHandedReachBounds.isValidBoardScale(decodedScale) else {
            throw DecodingError.dataCorruptedError(
                forKey: .boardScale,
                in: container,
                debugDescription: "boardScale must be between 0.75 and 1.0"
            )
        }
        let decodedShift = try container.decode(Double.self, forKey: .verticalShiftFraction)
        guard OneHandedReachBounds.isValidVerticalShift(decodedShift) else {
            throw DecodingError.dataCorruptedError(
                forKey: .verticalShiftFraction,
                in: container,
                debugDescription: "verticalShiftFraction must be between 0.0 and 0.25"
            )
        }
        self.enabled = try container.decode(Bool.self, forKey: .enabled)
        self.preferredHand = try container.decode(PreferredPlayHand.self, forKey: .preferredHand)
        self.boardScale = decodedScale
        self.verticalShiftFraction = decodedShift
        self.compactHUD = try container.decode(Bool.self, forKey: .compactHUD)
    }

    public static let `default` = OneHandedReachPreferencesSnapshot()

    public func effectiveBoardScale() -> Double {
        enabled ? boardScale : 1.0
    }

    public func effectiveHorizontalOffsetPoints(containerWidth: Double) -> Double {
        guard enabled, containerWidth.isFinite, containerWidth > 0 else {
            return 0.0
        }
        let slack = containerWidth * (1.0 - boardScale) * 0.5
        switch preferredHand {
        case .auto:
            return 0.0
        case .left:
            return -slack
        case .right:
            return slack
        }
    }

    public func effectiveVerticalOffsetPoints(containerHeight: Double) -> Double {
        guard enabled, containerHeight.isFinite, containerHeight > 0 else {
            return 0.0
        }
        return containerHeight * verticalShiftFraction
    }
}

public enum OneHandedReachPreferencesError: Error, Equatable, Sendable {
    case loadFailed(String)
    case saveFailed(String)
    case corruptedData(String)

    public var message: String {
        switch self {
        case .loadFailed(let detail):
            return "Failed to load one-handed reach preferences: \(detail)"
        case .saveFailed(let detail):
            return "Failed to save one-handed reach preferences: \(detail)"
        case .corruptedData(let detail):
            return "One-handed reach preferences were corrupted: \(detail)"
        }
    }
}

public protocol OneHandedReachPreferencesStore: AnyObject {
    func load() throws -> OneHandedReachPreferencesSnapshot?
    func save(_ snapshot: OneHandedReachPreferencesSnapshot) throws
    func clear() throws
}

public final class InMemoryOneHandedReachPreferencesStore: OneHandedReachPreferencesStore {
    public private(set) var storedSnapshot: OneHandedReachPreferencesSnapshot?
    public private(set) var saveCallCount: Int = 0
    public private(set) var clearCallCount: Int = 0
    public var forcedLoadError: OneHandedReachPreferencesError?
    public var forcedSaveError: OneHandedReachPreferencesError?

    public init(initialSnapshot: OneHandedReachPreferencesSnapshot? = nil) {
        self.storedSnapshot = initialSnapshot
    }

    public func load() throws -> OneHandedReachPreferencesSnapshot? {
        if let forcedLoadError {
            throw forcedLoadError
        }
        return storedSnapshot
    }

    public func save(_ snapshot: OneHandedReachPreferencesSnapshot) throws {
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

public final class UserDefaultsOneHandedReachPreferencesStore: OneHandedReachPreferencesStore {
    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = "com.puzzlegame.oneHandedReachPreferences.v1"
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() throws -> OneHandedReachPreferencesSnapshot? {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return nil
        }
        do {
            return try decoder.decode(OneHandedReachPreferencesSnapshot.self, from: data)
        } catch {
            throw OneHandedReachPreferencesError.corruptedData(error.localizedDescription)
        }
    }

    public func save(_ snapshot: OneHandedReachPreferencesSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: storageKey)
        } catch {
            throw OneHandedReachPreferencesError.saveFailed(error.localizedDescription)
        }
    }

    public func clear() throws {
        userDefaults.removeObject(forKey: storageKey)
    }
}

@MainActor
public final class OneHandedReachPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: OneHandedReachPreferencesSnapshot
    @Published public private(set) var error: OneHandedReachPreferencesError?

    private let store: OneHandedReachPreferencesStore

    public init(store: OneHandedReachPreferencesStore) {
        self.store = store
        do {
            if let loaded = try store.load() {
                self.snapshot = loaded
                self.error = nil
            } else {
                self.snapshot = .default
                self.error = nil
            }
        } catch let prefError as OneHandedReachPreferencesError {
            self.snapshot = .default
            self.error = prefError
        } catch {
            self.snapshot = .default
            self.error = .loadFailed(error.localizedDescription)
        }
    }

    @discardableResult
    public func setEnabled(_ enabled: Bool) -> Bool {
        apply(
            OneHandedReachPreferencesSnapshot(
                enabled: enabled,
                preferredHand: snapshot.preferredHand,
                boardScale: snapshot.boardScale,
                verticalShiftFraction: snapshot.verticalShiftFraction,
                compactHUD: snapshot.compactHUD
            )
        )
    }

    @discardableResult
    public func setPreferredHand(_ hand: PreferredPlayHand) -> Bool {
        apply(
            OneHandedReachPreferencesSnapshot(
                enabled: snapshot.enabled,
                preferredHand: hand,
                boardScale: snapshot.boardScale,
                verticalShiftFraction: snapshot.verticalShiftFraction,
                compactHUD: snapshot.compactHUD
            )
        )
    }

    @discardableResult
    public func setBoardScale(_ scale: Double) -> Bool {
        apply(
            OneHandedReachPreferencesSnapshot(
                enabled: snapshot.enabled,
                preferredHand: snapshot.preferredHand,
                boardScale: scale,
                verticalShiftFraction: snapshot.verticalShiftFraction,
                compactHUD: snapshot.compactHUD
            )
        )
    }

    @discardableResult
    public func setVerticalShiftFraction(_ shift: Double) -> Bool {
        apply(
            OneHandedReachPreferencesSnapshot(
                enabled: snapshot.enabled,
                preferredHand: snapshot.preferredHand,
                boardScale: snapshot.boardScale,
                verticalShiftFraction: shift,
                compactHUD: snapshot.compactHUD
            )
        )
    }

    @discardableResult
    public func setCompactHUD(_ compact: Bool) -> Bool {
        apply(
            OneHandedReachPreferencesSnapshot(
                enabled: snapshot.enabled,
                preferredHand: snapshot.preferredHand,
                boardScale: snapshot.boardScale,
                verticalShiftFraction: snapshot.verticalShiftFraction,
                compactHUD: compact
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
        } catch let prefError as OneHandedReachPreferencesError {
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

    private func apply(_ candidate: OneHandedReachPreferencesSnapshot) -> Bool {
        if candidate == snapshot {
            return true
        }
        do {
            try store.save(candidate)
            snapshot = candidate
            error = nil
            return true
        } catch let prefError as OneHandedReachPreferencesError {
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

public struct OneHandedReachPreferencesErrorBannerView: View {
    public let error: OneHandedReachPreferencesError
    public let onReset: () -> Void

    public init(error: OneHandedReachPreferencesError, onReset: @escaping () -> Void) {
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

public struct OneHandedReachPreferencesCardView: View {
    @ObservedObject private var controller: OneHandedReachPreferencesController

    public init(controller: OneHandedReachPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let error = controller.error {
                OneHandedReachPreferencesErrorBannerView(error: error) {
                    _ = controller.reset()
                }
            }
            Toggle(
                "One-Handed Reach Mode",
                isOn: Binding(
                    get: { controller.snapshot.enabled },
                    set: { _ = controller.setEnabled($0) }
                )
            )
            Picker(
                "Preferred Hand",
                selection: Binding(
                    get: { controller.snapshot.preferredHand },
                    set: { _ = controller.setPreferredHand($0) }
                )
            ) {
                ForEach(PreferredPlayHand.allCases) { hand in
                    Text(hand.displayName).tag(hand)
                }
            }
            .disabled(!controller.snapshot.enabled)
            VStack(alignment: .leading, spacing: 4) {
                Text("Board Scale: \(Int((controller.snapshot.boardScale * 100).rounded()))%")
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.boardScale },
                        set: { _ = controller.setBoardScale($0) }
                    ),
                    in: OneHandedReachBounds.minBoardScale...OneHandedReachBounds.maxBoardScale,
                    step: 0.05
                )
            }
            .disabled(!controller.snapshot.enabled)
            VStack(alignment: .leading, spacing: 4) {
                Text("Vertical Shift: \(Int((controller.snapshot.verticalShiftFraction * 100).rounded()))%")
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.verticalShiftFraction },
                        set: { _ = controller.setVerticalShiftFraction($0) }
                    ),
                    in: OneHandedReachBounds.minVerticalShiftFraction...OneHandedReachBounds.maxVerticalShiftFraction,
                    step: 0.05
                )
            }
            .disabled(!controller.snapshot.enabled)
            Toggle(
                "Compact Top HUD",
                isOn: Binding(
                    get: { controller.snapshot.compactHUD },
                    set: { _ = controller.setCompactHUD($0) }
                )
            )
            .disabled(!controller.snapshot.enabled)
        }
    }
}
#endif
