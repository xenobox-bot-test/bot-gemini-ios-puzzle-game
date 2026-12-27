import Foundation

public enum QuickTipBounds {
    public static let minStallThresholdMoves: Int = 3
    public static let maxStallThresholdMoves: Int = 15
    public static let defaultStallThresholdMoves: Int = 6
    public static let minMaxTipsPerSession: Int = 1
    public static let maxMaxTipsPerSession: Int = 10
    public static let defaultMaxTipsPerSession: Int = 3

    public static func isValidStallThresholdMoves(_ value: Int) -> Bool {
        value >= minStallThresholdMoves && value <= maxStallThresholdMoves
    }

    public static func clampStallThresholdMoves(_ value: Int) -> Int {
        Swift.min(maxStallThresholdMoves, Swift.max(minStallThresholdMoves, value))
    }

    public static func isValidMaxTipsPerSession(_ value: Int) -> Bool {
        value >= minMaxTipsPerSession && value <= maxMaxTipsPerSession
    }

    public static func clampMaxTipsPerSession(_ value: Int) -> Int {
        Swift.min(maxMaxTipsPerSession, Swift.max(minMaxTipsPerSession, value))
    }
}

public enum QuickTipFrequency: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case everyMove
    case afterStall
    case firstSessionOnly

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .everyMove:
            return "Every Move"
        case .afterStall:
            return "After Stall"
        case .firstSessionOnly:
            return "First Session Only"
        }
    }
}

public struct QuickTipPreferencesSnapshot: Codable, Equatable, Sendable {
    public let isEnabled: Bool
    public let frequency: QuickTipFrequency
    public let stallThresholdMoves: Int
    public let maxTipsPerSession: Int

    public init(
        isEnabled: Bool = true,
        frequency: QuickTipFrequency = .afterStall,
        stallThresholdMoves: Int = QuickTipBounds.defaultStallThresholdMoves,
        maxTipsPerSession: Int = QuickTipBounds.defaultMaxTipsPerSession
    ) {
        self.isEnabled = isEnabled
        self.frequency = frequency
        self.stallThresholdMoves = QuickTipBounds.clampStallThresholdMoves(stallThresholdMoves)
        self.maxTipsPerSession = QuickTipBounds.clampMaxTipsPerSession(maxTipsPerSession)
    }

    private enum CodingKeys: String, CodingKey {
        case isEnabled
        case frequency
        case stallThresholdMoves
        case maxTipsPerSession
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let decodedStall = try container.decode(Int.self, forKey: .stallThresholdMoves)
        guard QuickTipBounds.isValidStallThresholdMoves(decodedStall) else {
            throw DecodingError.dataCorruptedError(
                forKey: .stallThresholdMoves,
                in: container,
                debugDescription: "stallThresholdMoves must be between 3 and 15"
            )
        }
        let decodedMaxTips = try container.decode(Int.self, forKey: .maxTipsPerSession)
        guard QuickTipBounds.isValidMaxTipsPerSession(decodedMaxTips) else {
            throw DecodingError.dataCorruptedError(
                forKey: .maxTipsPerSession,
                in: container,
                debugDescription: "maxTipsPerSession must be between 1 and 10"
            )
        }
        self.isEnabled = try container.decode(Bool.self, forKey: .isEnabled)
        self.frequency = try container.decode(QuickTipFrequency.self, forKey: .frequency)
        self.stallThresholdMoves = decodedStall
        self.maxTipsPerSession = decodedMaxTips
    }

    public static let `default` = QuickTipPreferencesSnapshot()

    public func shouldShowTip(
        movesSinceMerge: Int,
        tipsShownThisSession: Int,
        isFirstSession: Bool
    ) -> Bool {
        guard isEnabled, tipsShownThisSession >= 0, tipsShownThisSession < maxTipsPerSession else {
            return false
        }
        switch frequency {
        case .everyMove:
            return true
        case .afterStall:
            return movesSinceMerge >= stallThresholdMoves
        case .firstSessionOnly:
            return isFirstSession && movesSinceMerge >= stallThresholdMoves
        }
    }
}

public enum QuickTipPreferencesError: Error, Equatable, Sendable {
    case loadFailed(String)
    case saveFailed(String)
    case corruptedData(String)

    public var message: String {
        switch self {
        case .loadFailed(let detail):
            return "Failed to load quick tip preferences: \(detail)"
        case .saveFailed(let detail):
            return "Failed to save quick tip preferences: \(detail)"
        case .corruptedData(let detail):
            return "Quick tip preferences were corrupted: \(detail)"
        }
    }
}

public protocol QuickTipPreferencesStore: AnyObject {
    func load() throws -> QuickTipPreferencesSnapshot?
    func save(_ snapshot: QuickTipPreferencesSnapshot) throws
    func clear() throws
}

public final class InMemoryQuickTipPreferencesStore: QuickTipPreferencesStore {
    public private(set) var storedSnapshot: QuickTipPreferencesSnapshot?
    public private(set) var saveCallCount: Int = 0
    public private(set) var clearCallCount: Int = 0
    public var forcedLoadError: QuickTipPreferencesError?
    public var forcedSaveError: QuickTipPreferencesError?

    public init(initialSnapshot: QuickTipPreferencesSnapshot? = nil) {
        self.storedSnapshot = initialSnapshot
    }

    public func load() throws -> QuickTipPreferencesSnapshot? {
        if let forcedLoadError {
            throw forcedLoadError
        }
        return storedSnapshot
    }

    public func save(_ snapshot: QuickTipPreferencesSnapshot) throws {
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

public final class UserDefaultsQuickTipPreferencesStore: QuickTipPreferencesStore {
    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = "com.puzzlegame.quickTipPreferences.v1"
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() throws -> QuickTipPreferencesSnapshot? {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return nil
        }
        do {
            return try decoder.decode(QuickTipPreferencesSnapshot.self, from: data)
        } catch {
            throw QuickTipPreferencesError.corruptedData(error.localizedDescription)
        }
    }

    public func save(_ snapshot: QuickTipPreferencesSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: storageKey)
        } catch {
            throw QuickTipPreferencesError.saveFailed(error.localizedDescription)
        }
    }

    public func clear() throws {
        userDefaults.removeObject(forKey: storageKey)
    }
}

@MainActor
public final class QuickTipPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: QuickTipPreferencesSnapshot
    @Published public private(set) var error: QuickTipPreferencesError?

    private let store: QuickTipPreferencesStore

    public init(store: QuickTipPreferencesStore) {
        self.store = store
        do {
            if let loaded = try store.load() {
                self.snapshot = loaded
                self.error = nil
            } else {
                self.snapshot = .default
                self.error = nil
            }
        } catch let prefError as QuickTipPreferencesError {
            self.snapshot = .default
            self.error = prefError
        } catch {
            self.snapshot = .default
            self.error = .loadFailed(error.localizedDescription)
        }
    }

    @discardableResult
    public func setEnabled(_ isEnabled: Bool) -> Bool {
        apply(
            QuickTipPreferencesSnapshot(
                isEnabled: isEnabled,
                frequency: snapshot.frequency,
                stallThresholdMoves: snapshot.stallThresholdMoves,
                maxTipsPerSession: snapshot.maxTipsPerSession
            )
        )
    }

    @discardableResult
    public func setFrequency(_ frequency: QuickTipFrequency) -> Bool {
        apply(
            QuickTipPreferencesSnapshot(
                isEnabled: snapshot.isEnabled,
                frequency: frequency,
                stallThresholdMoves: snapshot.stallThresholdMoves,
                maxTipsPerSession: snapshot.maxTipsPerSession
            )
        )
    }

    @discardableResult
    public func setStallThresholdMoves(_ moves: Int) -> Bool {
        apply(
            QuickTipPreferencesSnapshot(
                isEnabled: snapshot.isEnabled,
                frequency: snapshot.frequency,
                stallThresholdMoves: moves,
                maxTipsPerSession: snapshot.maxTipsPerSession
            )
        )
    }

    @discardableResult
    public func setMaxTipsPerSession(_ count: Int) -> Bool {
        apply(
            QuickTipPreferencesSnapshot(
                isEnabled: snapshot.isEnabled,
                frequency: snapshot.frequency,
                stallThresholdMoves: snapshot.stallThresholdMoves,
                maxTipsPerSession: count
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
        } catch let prefError as QuickTipPreferencesError {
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

    private func apply(_ candidate: QuickTipPreferencesSnapshot) -> Bool {
        if candidate == snapshot {
            return true
        }
        do {
            try store.save(candidate)
            snapshot = candidate
            error = nil
            return true
        } catch let prefError as QuickTipPreferencesError {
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

public struct QuickTipPreferencesErrorBannerView: View {
    public let error: QuickTipPreferencesError
    public let onReset: () -> Void

    public init(error: QuickTipPreferencesError, onReset: @escaping () -> Void) {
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

public struct QuickTipPreferencesCardView: View {
    @ObservedObject private var controller: QuickTipPreferencesController

    public init(controller: QuickTipPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let error = controller.error {
                QuickTipPreferencesErrorBannerView(error: error) {
                    _ = controller.reset()
                }
            }
            Toggle(
                "Show Quick Coaching Tips",
                isOn: Binding(
                    get: { controller.snapshot.isEnabled },
                    set: { _ = controller.setEnabled($0) }
                )
            )
            Picker(
                "Tip Frequency",
                selection: Binding(
                    get: { controller.snapshot.frequency },
                    set: { _ = controller.setFrequency($0) }
                )
            ) {
                ForEach(QuickTipFrequency.allCases) { frequency in
                    Text(frequency.displayName).tag(frequency)
                }
            }
            .disabled(!controller.snapshot.isEnabled)
            Stepper(
                "Show After \(controller.snapshot.stallThresholdMoves) Moves Without Merge",
                value: Binding(
                    get: { controller.snapshot.stallThresholdMoves },
                    set: { _ = controller.setStallThresholdMoves($0) }
                ),
                in: QuickTipBounds.minStallThresholdMoves...QuickTipBounds.maxStallThresholdMoves
            )
            .disabled(!controller.snapshot.isEnabled || controller.snapshot.frequency == .everyMove)
            Stepper(
                "Max Tips Per Session: \(controller.snapshot.maxTipsPerSession)",
                value: Binding(
                    get: { controller.snapshot.maxTipsPerSession },
                    set: { _ = controller.setMaxTipsPerSession($0) }
                ),
                in: QuickTipBounds.minMaxTipsPerSession...QuickTipBounds.maxMaxTipsPerSession
            )
            .disabled(!controller.snapshot.isEnabled)
        }
    }
}
#endif
