import Foundation

public enum GestureHapticEventKind: String, Codable, CaseIterable, Equatable, Hashable, Sendable, Identifiable {
    case tileMove
    case tileMerge
    case comboChain
    case milestoneReached
    case boardLocked

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .tileMove:
            return "Tile Move"
        case .tileMerge:
            return "Tile Merge"
        case .comboChain:
            return "Combo Chain"
        case .milestoneReached:
            return "Milestone Reached"
        case .boardLocked:
            return "Board Locked"
        }
    }
}

public enum GestureHapticPatternPreset: String, Codable, CaseIterable, Equatable, Hashable, Sendable, Identifiable {
    case off
    case lightTap
    case crispPulse
    case doubleBeat
    case strongImpact

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .off:
            return "Off"
        case .lightTap:
            return "Light Tap"
        case .crispPulse:
            return "Crisp Pulse"
        case .doubleBeat:
            return "Double Beat"
        case .strongImpact:
            return "Strong Impact"
        }
    }

    public var pulseCount: Int {
        switch self {
        case .off:
            return 0
        case .lightTap, .crispPulse, .strongImpact:
            return 1
        case .doubleBeat:
            return 2
        }
    }

    public var baseIntensity: Double {
        switch self {
        case .off:
            return 0.0
        case .lightTap:
            return 0.35
        case .crispPulse:
            return 0.6
        case .doubleBeat:
            return 0.75
        case .strongImpact:
            return 1.0
        }
    }
}

public enum GestureHapticPatternCatalogBounds {
    public static let minIntensityScale: Double = 0.0
    public static let maxIntensityScale: Double = 1.0
    public static let defaultIntensityScale: Double = 0.8

    public static func isValidScale(_ value: Double) -> Bool {
        value.isFinite && value >= minIntensityScale && value <= maxIntensityScale
    }
}

public struct GestureHapticPatternCatalogSnapshot: Codable, Equatable, Sendable {
    public let isEnabled: Bool
    public let intensityScale: Double
    public let eventPatterns: [String: GestureHapticPatternPreset]

    public static var defaultEventPatterns: [String: GestureHapticPatternPreset] {
        [
            GestureHapticEventKind.tileMove.rawValue: .lightTap,
            GestureHapticEventKind.tileMerge.rawValue: .crispPulse,
            GestureHapticEventKind.comboChain.rawValue: .doubleBeat,
            GestureHapticEventKind.milestoneReached.rawValue: .strongImpact,
            GestureHapticEventKind.boardLocked.rawValue: .doubleBeat
        ]
    }

    public init(
        isEnabled: Bool = true,
        intensityScale: Double = GestureHapticPatternCatalogBounds.defaultIntensityScale,
        eventPatterns: [String: GestureHapticPatternPreset] = GestureHapticPatternCatalogSnapshot.defaultEventPatterns
    ) {
        self.isEnabled = isEnabled
        self.intensityScale = intensityScale
        self.eventPatterns = eventPatterns
    }

    public func pattern(for event: GestureHapticEventKind) -> GestureHapticPatternPreset {
        eventPatterns[event.rawValue] ?? .off
    }

    public func effectiveIntensity(for event: GestureHapticEventKind) -> Double {
        guard isEnabled, GestureHapticPatternCatalogBounds.isValidScale(intensityScale) else {
            return 0.0
        }
        return pattern(for: event).baseIntensity * intensityScale
    }

    public var activeEventCount: Int {
        guard isEnabled, intensityScale > 0 else {
            return 0
        }
        return GestureHapticEventKind.allCases.filter { pattern(for: $0) != .off }.count
    }

    public var summaryLabel: String {
        guard isEnabled, intensityScale > 0 else {
            return "Haptics off"
        }
        let percent = Int((intensityScale * 100.0).rounded())
        return "\(activeEventCount)/\(GestureHapticEventKind.allCases.count) active · \(percent)%"
    }
}

public enum GestureHapticPatternCatalogError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed
    case invalidIntensityScale
    case invalidEventKey

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Haptic pattern settings could not be loaded."
        case .saveFailed:
            return "Haptic pattern settings could not be saved."
        case .invalidIntensityScale:
            return "Haptic intensity must be between 0% and 100%."
        case .invalidEventKey:
            return "Haptic event identifier is not recognized."
        }
    }
}

public protocol GestureHapticPatternCatalogStore: AnyObject {
    func load() throws -> GestureHapticPatternCatalogSnapshot?
    func save(_ snapshot: GestureHapticPatternCatalogSnapshot) throws
    func clear()
}

public final class InMemoryGestureHapticPatternCatalogStore: GestureHapticPatternCatalogStore {
    private var snapshot: GestureHapticPatternCatalogSnapshot?

    public init(initialSnapshot: GestureHapticPatternCatalogSnapshot? = nil) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> GestureHapticPatternCatalogSnapshot? {
        snapshot
    }

    public func save(_ snapshot: GestureHapticPatternCatalogSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = nil
    }
}

public final class UserDefaultsGestureHapticPatternCatalogStore: GestureHapticPatternCatalogStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.gesture_haptic_pattern_catalog.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> GestureHapticPatternCatalogSnapshot? {
        guard let data = userDefaults.data(forKey: key) else {
            return nil
        }
        let decoded: GestureHapticPatternCatalogSnapshot
        do {
            decoded = try decoder.decode(GestureHapticPatternCatalogSnapshot.self, from: data)
        } catch {
            throw GestureHapticPatternCatalogError.corruptedData
        }
        let validKeys = Set(GestureHapticEventKind.allCases.map(\.rawValue))
        guard GestureHapticPatternCatalogBounds.isValidScale(decoded.intensityScale),
              decoded.eventPatterns.keys.allSatisfy({ validKeys.contains($0) }) else {
            throw GestureHapticPatternCatalogError.corruptedData
        }
        return decoded
    }

    public func save(_ snapshot: GestureHapticPatternCatalogSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw GestureHapticPatternCatalogError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class GestureHapticPatternCatalogController: ObservableObject {
    @Published public private(set) var snapshot: GestureHapticPatternCatalogSnapshot
    @Published public private(set) var lastError: GestureHapticPatternCatalogError?

    private let store: GestureHapticPatternCatalogStore

    public init(store: GestureHapticPatternCatalogStore = InMemoryGestureHapticPatternCatalogStore()) {
        self.store = store
        do {
            self.snapshot = try store.load() ?? GestureHapticPatternCatalogSnapshot()
            self.lastError = nil
        } catch let error as GestureHapticPatternCatalogError {
            self.snapshot = GestureHapticPatternCatalogSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = GestureHapticPatternCatalogSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func setEnabled(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        if snapshot.isEnabled == enabled {
            return lastError == nil
        }
        return persist(GestureHapticPatternCatalogSnapshot(
            isEnabled: enabled,
            intensityScale: snapshot.intensityScale,
            eventPatterns: snapshot.eventPatterns
        ))
    }

    @discardableResult
    public func setIntensityScale(_ scale: Double) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard GestureHapticPatternCatalogBounds.isValidScale(scale) else {
            lastError = .invalidIntensityScale
            return false
        }
        if snapshot.intensityScale == scale {
            return lastError == nil
        }
        return persist(GestureHapticPatternCatalogSnapshot(
            isEnabled: snapshot.isEnabled,
            intensityScale: scale,
            eventPatterns: snapshot.eventPatterns
        ))
    }

    @discardableResult
    public func setPattern(_ pattern: GestureHapticPatternPreset, for event: GestureHapticEventKind) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        if snapshot.eventPatterns[event.rawValue] == pattern {
            return lastError == nil
        }
        var updated = snapshot.eventPatterns
        updated[event.rawValue] = pattern
        return persist(GestureHapticPatternCatalogSnapshot(
            isEnabled: snapshot.isEnabled,
            intensityScale: snapshot.intensityScale,
            eventPatterns: updated
        ))
    }

    @discardableResult
    public func applyPatternToAll(_ pattern: GestureHapticPatternPreset) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        var updated: [String: GestureHapticPatternPreset] = [:]
        for event in GestureHapticEventKind.allCases {
            updated[event.rawValue] = pattern
        }
        if snapshot.eventPatterns == updated {
            return lastError == nil
        }
        return persist(GestureHapticPatternCatalogSnapshot(
            isEnabled: snapshot.isEnabled,
            intensityScale: snapshot.intensityScale,
            eventPatterns: updated
        ))
    }

    public func reset() {
        store.clear()
        snapshot = GestureHapticPatternCatalogSnapshot()
        lastError = nil
    }

    public func clearError() {
        lastError = nil
    }

    private func persist(_ updated: GestureHapticPatternCatalogSnapshot) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        do {
            try store.save(updated)
            snapshot = updated
            lastError = nil
            return true
        } catch let error as GestureHapticPatternCatalogError {
            lastError = error
            return false
        } catch {
            lastError = .saveFailed
            return false
        }
    }
}

#if canImport(SwiftUI)
import SwiftUI

@available(macOS 11.0, iOS 14.0, *)
public struct GestureHapticPatternCatalogErrorBannerView: View {
    public let error: GestureHapticPatternCatalogError
    public let onDismiss: () -> Void

    public init(error: GestureHapticPatternCatalogError, onDismiss: @escaping () -> Void) {
        self.error = error
        self.onDismiss = onDismiss
    }

    public var body: some View {
        HStack(spacing: 8) {
            Text(error.userFacingMessage)
                .font(.footnote)
                .foregroundColor(.red)
            Spacer()
            Button("Dismiss", action: onDismiss)
                .font(.footnote)
        }
        .padding(10)
        .background(Color.red.opacity(0.1))
        .cornerRadius(8)
    }
}

@available(macOS 11.0, iOS 14.0, *)
public struct GestureHapticPatternCatalogCardView: View {
    @ObservedObject public var controller: GestureHapticPatternCatalogController

    public init(controller: GestureHapticPatternCatalogController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Haptic Patterns")
                    .font(.headline)
                Spacer()
                Text(controller.snapshot.summaryLabel)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            ForEach(GestureHapticEventKind.allCases) { event in
                HStack {
                    Text(event.displayName)
                        .font(.subheadline)
                    Spacer()
                    Text(controller.snapshot.pattern(for: event).displayName)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }

            if let error = controller.lastError {
                GestureHapticPatternCatalogErrorBannerView(error: error) {
                    controller.clearError()
                }
            }
        }
        .padding(14)
        .background(Color.secondary.opacity(0.08))
        .cornerRadius(12)
    }
}
#endif
