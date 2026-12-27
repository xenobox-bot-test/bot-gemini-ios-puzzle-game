import Foundation

public enum MergeFlashBounds {
    public static let minIntensity: Double = 0.2
    public static let maxIntensity: Double = 1.0
    public static let defaultIntensity: Double = 0.7
    public static let minMinimumTileValue: Int = 4
    public static let maxMinimumTileValue: Int = 2048
    public static let defaultMinimumTileValue: Int = 16

    public static func isValidIntensity(_ value: Double) -> Bool {
        value.isFinite && value >= minIntensity && value <= maxIntensity
    }

    public static func clampIntensity(_ value: Double) -> Double {
        guard value.isFinite else {
            return defaultIntensity
        }
        return Swift.min(maxIntensity, Swift.max(minIntensity, value))
    }

    public static func isValidMinimumTileValue(_ value: Int) -> Bool {
        value >= minMinimumTileValue && value <= maxMinimumTileValue
    }

    public static func clampMinimumTileValue(_ value: Int) -> Int {
        Swift.min(maxMinimumTileValue, Swift.max(minMinimumTileValue, value))
    }
}

public enum MergeFlashPattern: String, CaseIterable, Codable, Equatable, Sendable, Identifiable {
    case softGlow
    case crispFlash
    case expandingHalo

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .softGlow:
            return "Soft Glow"
        case .crispFlash:
            return "Crisp Flash"
        case .expandingHalo:
            return "Expanding Halo"
        }
    }
}

public struct MergeFlashPreferencesSnapshot: Codable, Equatable, Sendable {
    public let isEnabled: Bool
    public let pattern: MergeFlashPattern
    public let intensity: Double
    public let minimumTileValue: Int
    public let respectReduceMotion: Bool

    public init(
        isEnabled: Bool = true,
        pattern: MergeFlashPattern = .softGlow,
        intensity: Double = MergeFlashBounds.defaultIntensity,
        minimumTileValue: Int = MergeFlashBounds.defaultMinimumTileValue,
        respectReduceMotion: Bool = true
    ) {
        self.isEnabled = isEnabled
        self.pattern = pattern
        self.intensity = MergeFlashBounds.clampIntensity(intensity)
        self.minimumTileValue = MergeFlashBounds.clampMinimumTileValue(minimumTileValue)
        self.respectReduceMotion = respectReduceMotion
    }

    private enum CodingKeys: String, CodingKey {
        case isEnabled
        case pattern
        case intensity
        case minimumTileValue
        case respectReduceMotion
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let decodedIntensity = try container.decode(Double.self, forKey: .intensity)
        guard MergeFlashBounds.isValidIntensity(decodedIntensity) else {
            throw DecodingError.dataCorruptedError(
                forKey: .intensity,
                in: container,
                debugDescription: "intensity must be finite and between 0.2 and 1.0"
            )
        }
        let decodedMinimum = try container.decode(Int.self, forKey: .minimumTileValue)
        guard MergeFlashBounds.isValidMinimumTileValue(decodedMinimum) else {
            throw DecodingError.dataCorruptedError(
                forKey: .minimumTileValue,
                in: container,
                debugDescription: "minimumTileValue must be between 4 and 2048"
            )
        }
        self.isEnabled = try container.decode(Bool.self, forKey: .isEnabled)
        self.pattern = try container.decode(MergeFlashPattern.self, forKey: .pattern)
        self.intensity = decodedIntensity
        self.minimumTileValue = decodedMinimum
        self.respectReduceMotion = try container.decode(Bool.self, forKey: .respectReduceMotion)
    }

    public static let `default` = MergeFlashPreferencesSnapshot()

    public func shouldFlash(mergedTileValue: Int, reduceMotionEnabled: Bool = false) -> Bool {
        guard isEnabled, mergedTileValue >= minimumTileValue else {
            return false
        }
        if reduceMotionEnabled && respectReduceMotion && pattern == .expandingHalo {
            return false
        }
        return true
    }

    public func effectiveIntensity(mergedTileValue: Int, reduceMotionEnabled: Bool = false) -> Double {
        guard shouldFlash(mergedTileValue: mergedTileValue, reduceMotionEnabled: reduceMotionEnabled) else {
            return 0.0
        }
        if reduceMotionEnabled && respectReduceMotion {
            return intensity * 0.5
        }
        return intensity
    }
}

public enum MergeFlashPreferencesError: Error, Equatable, Sendable {
    case loadFailed(String)
    case saveFailed(String)
    case corruptedData(String)

    public var message: String {
        switch self {
        case .loadFailed(let detail):
            return "Failed to load merge flash preferences: \(detail)"
        case .saveFailed(let detail):
            return "Failed to save merge flash preferences: \(detail)"
        case .corruptedData(let detail):
            return "Merge flash preferences were corrupted: \(detail)"
        }
    }
}

public protocol MergeFlashPreferencesStore: AnyObject {
    func load() throws -> MergeFlashPreferencesSnapshot?
    func save(_ snapshot: MergeFlashPreferencesSnapshot) throws
    func clear() throws
}

public final class InMemoryMergeFlashPreferencesStore: MergeFlashPreferencesStore {
    public private(set) var storedSnapshot: MergeFlashPreferencesSnapshot?
    public private(set) var saveCallCount: Int = 0
    public private(set) var clearCallCount: Int = 0
    public var forcedLoadError: MergeFlashPreferencesError?
    public var forcedSaveError: MergeFlashPreferencesError?

    public init(initialSnapshot: MergeFlashPreferencesSnapshot? = nil) {
        self.storedSnapshot = initialSnapshot
    }

    public func load() throws -> MergeFlashPreferencesSnapshot? {
        if let forcedLoadError {
            throw forcedLoadError
        }
        return storedSnapshot
    }

    public func save(_ snapshot: MergeFlashPreferencesSnapshot) throws {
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

public final class UserDefaultsMergeFlashPreferencesStore: MergeFlashPreferencesStore {
    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = "com.puzzlegame.mergeFlashPreferences.v1"
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
    }

    public func load() throws -> MergeFlashPreferencesSnapshot? {
        guard let data = userDefaults.data(forKey: storageKey) else {
            return nil
        }
        do {
            return try decoder.decode(MergeFlashPreferencesSnapshot.self, from: data)
        } catch {
            throw MergeFlashPreferencesError.corruptedData(error.localizedDescription)
        }
    }

    public func save(_ snapshot: MergeFlashPreferencesSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: storageKey)
        } catch {
            throw MergeFlashPreferencesError.saveFailed(error.localizedDescription)
        }
    }

    public func clear() throws {
        userDefaults.removeObject(forKey: storageKey)
    }
}

@MainActor
public final class MergeFlashPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: MergeFlashPreferencesSnapshot
    @Published public private(set) var error: MergeFlashPreferencesError?

    private let store: MergeFlashPreferencesStore

    public init(store: MergeFlashPreferencesStore) {
        self.store = store
        do {
            if let loaded = try store.load() {
                self.snapshot = loaded
                self.error = nil
            } else {
                self.snapshot = .default
                self.error = nil
            }
        } catch let prefError as MergeFlashPreferencesError {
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
            MergeFlashPreferencesSnapshot(
                isEnabled: isEnabled,
                pattern: snapshot.pattern,
                intensity: snapshot.intensity,
                minimumTileValue: snapshot.minimumTileValue,
                respectReduceMotion: snapshot.respectReduceMotion
            )
        )
    }

    @discardableResult
    public func setPattern(_ pattern: MergeFlashPattern) -> Bool {
        apply(
            MergeFlashPreferencesSnapshot(
                isEnabled: snapshot.isEnabled,
                pattern: pattern,
                intensity: snapshot.intensity,
                minimumTileValue: snapshot.minimumTileValue,
                respectReduceMotion: snapshot.respectReduceMotion
            )
        )
    }

    @discardableResult
    public func setIntensity(_ intensity: Double) -> Bool {
        apply(
            MergeFlashPreferencesSnapshot(
                isEnabled: snapshot.isEnabled,
                pattern: snapshot.pattern,
                intensity: intensity,
                minimumTileValue: snapshot.minimumTileValue,
                respectReduceMotion: snapshot.respectReduceMotion
            )
        )
    }

    @discardableResult
    public func setMinimumTileValue(_ value: Int) -> Bool {
        apply(
            MergeFlashPreferencesSnapshot(
                isEnabled: snapshot.isEnabled,
                pattern: snapshot.pattern,
                intensity: snapshot.intensity,
                minimumTileValue: value,
                respectReduceMotion: snapshot.respectReduceMotion
            )
        )
    }

    @discardableResult
    public func setRespectReduceMotion(_ respect: Bool) -> Bool {
        apply(
            MergeFlashPreferencesSnapshot(
                isEnabled: snapshot.isEnabled,
                pattern: snapshot.pattern,
                intensity: snapshot.intensity,
                minimumTileValue: snapshot.minimumTileValue,
                respectReduceMotion: respect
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
        } catch let prefError as MergeFlashPreferencesError {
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

    private func apply(_ candidate: MergeFlashPreferencesSnapshot) -> Bool {
        if candidate == snapshot {
            return true
        }
        do {
            try store.save(candidate)
            snapshot = candidate
            error = nil
            return true
        } catch let prefError as MergeFlashPreferencesError {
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

public struct MergeFlashPreferencesErrorBannerView: View {
    public let error: MergeFlashPreferencesError
    public let onReset: () -> Void

    public init(error: MergeFlashPreferencesError, onReset: @escaping () -> Void) {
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

public struct MergeFlashPreferencesCardView: View {
    @ObservedObject private var controller: MergeFlashPreferencesController

    public init(controller: MergeFlashPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let error = controller.error {
                MergeFlashPreferencesErrorBannerView(error: error) {
                    _ = controller.reset()
                }
            }
            Toggle(
                "Merge Flash Effects",
                isOn: Binding(
                    get: { controller.snapshot.isEnabled },
                    set: { _ = controller.setEnabled($0) }
                )
            )
            Picker(
                "Flash Pattern",
                selection: Binding(
                    get: { controller.snapshot.pattern },
                    set: { _ = controller.setPattern($0) }
                )
            ) {
                ForEach(MergeFlashPattern.allCases) { pattern in
                    Text(pattern.displayName).tag(pattern)
                }
            }
            .disabled(!controller.snapshot.isEnabled)
            VStack(alignment: .leading, spacing: 4) {
                Text("Intensity: \(Int((controller.snapshot.intensity * 100).rounded()))%")
                    .font(.subheadline)
                Slider(
                    value: Binding(
                        get: { controller.snapshot.intensity },
                        set: { _ = controller.setIntensity($0) }
                    ),
                    in: MergeFlashBounds.minIntensity...MergeFlashBounds.maxIntensity,
                    step: 0.1
                )
            }
            .disabled(!controller.snapshot.isEnabled)
            Stepper(
                "Minimum Tile Value: \(controller.snapshot.minimumTileValue)",
                value: Binding(
                    get: { controller.snapshot.minimumTileValue },
                    set: { _ = controller.setMinimumTileValue($0) }
                ),
                in: MergeFlashBounds.minMinimumTileValue...MergeFlashBounds.maxMinimumTileValue,
                step: 4
            )
            .disabled(!controller.snapshot.isEnabled)
            Toggle(
                "Respect Reduce Motion",
                isOn: Binding(
                    get: { controller.snapshot.respectReduceMotion },
                    set: { _ = controller.setRespectReduceMotion($0) }
                )
            )
            .disabled(!controller.snapshot.isEnabled)
        }
    }
}
#endif
