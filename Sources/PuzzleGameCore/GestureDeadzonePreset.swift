import Foundation

public struct GestureDeadzonePresetSnapshot: Codable, Equatable, Sendable {
    public static let allowedDistancesPoints: [Int] = [12, 20, 32, 48]
    public static let defaultDistancePoints: Int = 20

    public let minimumDistancePoints: Int
    public let requireDirectionalLock: Bool
    public let ignoreEdgeSwipes: Bool

    public init(
        minimumDistancePoints: Int = defaultDistancePoints,
        requireDirectionalLock: Bool = true,
        ignoreEdgeSwipes: Bool = false
    ) {
        if Self.allowedDistancesPoints.contains(minimumDistancePoints) {
            self.minimumDistancePoints = minimumDistancePoints
        } else {
            self.minimumDistancePoints = Self.defaultDistancePoints
        }
        self.requireDirectionalLock = requireDirectionalLock
        self.ignoreEdgeSwipes = ignoreEdgeSwipes
    }

    public func shouldAcceptSwipe(deltaX: Double, deltaY: Double, startedNearEdge: Bool = false) -> Bool {
        guard deltaX.isFinite && deltaY.isFinite else {
            return false
        }
        if ignoreEdgeSwipes && startedNearEdge {
            return false
        }
        let absX = abs(deltaX)
        let absY = abs(deltaY)
        let dominant = max(absX, absY)
        guard dominant >= Double(minimumDistancePoints) else {
            return false
        }
        if requireDirectionalLock {
            let secondary = min(absX, absY)
            return dominant >= secondary * 1.4
        }
        return true
    }

    public var statusLabel: String {
        var flags: [String] = []
        if requireDirectionalLock {
            flags.append("lock")
        }
        if ignoreEdgeSwipes {
            flags.append("no edge")
        }
        guard !flags.isEmpty else {
            return "\(minimumDistancePoints)pt"
        }
        return "\(minimumDistancePoints)pt (\(flags.joined(separator: ", ")))"
    }
}

public enum GestureDeadzonePresetError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Gesture deadzone preset data could not be loaded."
        case .saveFailed:
            return "Gesture deadzone preset data could not be saved."
        }
    }
}

public protocol GestureDeadzonePresetStore {
    func load() throws -> GestureDeadzonePresetSnapshot
    func save(_ snapshot: GestureDeadzonePresetSnapshot) throws
    func clear()
}

public final class InMemoryGestureDeadzonePresetStore: GestureDeadzonePresetStore {
    private var snapshot: GestureDeadzonePresetSnapshot

    public init(initialSnapshot: GestureDeadzonePresetSnapshot = GestureDeadzonePresetSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> GestureDeadzonePresetSnapshot {
        snapshot
    }

    public func save(_ snapshot: GestureDeadzonePresetSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = GestureDeadzonePresetSnapshot()
    }
}

public final class UserDefaultsGestureDeadzonePresetStore: GestureDeadzonePresetStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.gesture_deadzone_preset.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> GestureDeadzonePresetSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return GestureDeadzonePresetSnapshot()
        }
        let decoded: GestureDeadzonePresetSnapshot
        do {
            decoded = try decoder.decode(GestureDeadzonePresetSnapshot.self, from: data)
        } catch {
            throw GestureDeadzonePresetError.corruptedData
        }
        guard let rawObject = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let rawDistance = rawObject["minimumDistancePoints"] as? Int,
              GestureDeadzonePresetSnapshot.allowedDistancesPoints.contains(rawDistance) else {
            throw GestureDeadzonePresetError.corruptedData
        }
        return decoded
    }

    public func save(_ snapshot: GestureDeadzonePresetSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw GestureDeadzonePresetError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class GestureDeadzonePresetController {
    private let store: GestureDeadzonePresetStore
    public private(set) var snapshot: GestureDeadzonePresetSnapshot
    public private(set) var lastError: GestureDeadzonePresetError?

    public init(store: GestureDeadzonePresetStore = InMemoryGestureDeadzonePresetStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as GestureDeadzonePresetError {
            self.snapshot = GestureDeadzonePresetSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = GestureDeadzonePresetSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectMinimumDistancePoints(_ distance: Int) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard GestureDeadzonePresetSnapshot.allowedDistancesPoints.contains(distance) else {
            return false
        }
        guard snapshot.minimumDistancePoints != distance else {
            return false
        }
        return persist(GestureDeadzonePresetSnapshot(
            minimumDistancePoints: distance,
            requireDirectionalLock: snapshot.requireDirectionalLock,
            ignoreEdgeSwipes: snapshot.ignoreEdgeSwipes
        ))
    }

    @discardableResult
    public func setRequireDirectionalLock(_ required: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.requireDirectionalLock != required else {
            return false
        }
        return persist(GestureDeadzonePresetSnapshot(
            minimumDistancePoints: snapshot.minimumDistancePoints,
            requireDirectionalLock: required,
            ignoreEdgeSwipes: snapshot.ignoreEdgeSwipes
        ))
    }

    @discardableResult
    public func setIgnoreEdgeSwipes(_ ignore: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.ignoreEdgeSwipes != ignore else {
            return false
        }
        return persist(GestureDeadzonePresetSnapshot(
            minimumDistancePoints: snapshot.minimumDistancePoints,
            requireDirectionalLock: snapshot.requireDirectionalLock,
            ignoreEdgeSwipes: ignore
        ))
    }

    public func shouldAcceptSwipe(deltaX: Double, deltaY: Double, startedNearEdge: Bool = false) -> Bool {
        snapshot.shouldAcceptSwipe(deltaX: deltaX, deltaY: deltaY, startedNearEdge: startedNearEdge)
    }

    public func reset() {
        store.clear()
        snapshot = GestureDeadzonePresetSnapshot()
        lastError = nil
    }

    private func persist(_ updated: GestureDeadzonePresetSnapshot) -> Bool {
        do {
            try store.save(updated)
            snapshot = updated
            lastError = nil
            return true
        } catch let error as GestureDeadzonePresetError {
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
public enum GestureDeadzonePresetVisualState: Equatable, Sendable {
    case responsive
    case balanced
    case strict
}

@available(macOS 11.0, iOS 14.0, *)
public struct GestureDeadzonePresetCardView: View {
    public let snapshot: GestureDeadzonePresetSnapshot
    public let onSelectDistance: ((Int) -> Void)?
    public let onToggleDirectionalLock: (() -> Void)?
    public let onToggleIgnoreEdgeSwipes: (() -> Void)?

    public init(
        snapshot: GestureDeadzonePresetSnapshot,
        onSelectDistance: ((Int) -> Void)? = nil,
        onToggleDirectionalLock: (() -> Void)? = nil,
        onToggleIgnoreEdgeSwipes: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelectDistance = onSelectDistance
        self.onToggleDirectionalLock = onToggleDirectionalLock
        self.onToggleIgnoreEdgeSwipes = onToggleIgnoreEdgeSwipes
    }

    public var visualState: GestureDeadzonePresetVisualState {
        if snapshot.minimumDistancePoints <= 12 {
            return .responsive
        }
        if snapshot.minimumDistancePoints >= 32 {
            return .strict
        }
        return .balanced
    }

    public var accessibilitySummary: String {
        var parts = ["Gesture deadzone: \(snapshot.statusLabel)"]
        if snapshot.requireDirectionalLock {
            parts.append("Directional lock enabled")
        }
        if snapshot.ignoreEdgeSwipes {
            parts.append("Edge swipes ignored")
        }
        return parts.joined(separator: ". ")
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Gesture Deadzone")
                    .font(.headline)
                Spacer()
                Text(snapshot.statusLabel)
                    .font(.caption)
            }

            HStack(spacing: 6) {
                ForEach(GestureDeadzonePresetSnapshot.allowedDistancesPoints, id: \.self) { distance in
                    Button(action: { onSelectDistance?(distance) }) {
                        Text("\(distance)pt")
                            .font(.caption2)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 3)
                    }
                }
            }

            HStack(spacing: 8) {
                Button(action: { onToggleDirectionalLock?() }) {
                    Text(snapshot.requireDirectionalLock ? "Lock: On" : "Lock: Off")
                        .font(.caption)
                }
                Button(action: { onToggleIgnoreEdgeSwipes?() }) {
                    Text(snapshot.ignoreEdgeSwipes ? "Ignore Edge: On" : "Ignore Edge: Off")
                        .font(.caption)
                }
            }
        }
        .padding(12)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilitySummary)
    }
}

@available(macOS 11.0, iOS 14.0, *)
public struct GestureDeadzonePresetErrorBannerView: View {
    public let error: GestureDeadzonePresetError
    public let onReset: (() -> Void)?

    public init(error: GestureDeadzonePresetError, onReset: (() -> Void)? = nil) {
        self.error = error
        self.onReset = onReset
    }

    public var body: some View {
        HStack {
            Text(error.userFacingMessage)
                .font(.caption)
            Spacer()
            if let onReset {
                Button("Reset", action: onReset)
                    .font(.caption)
            }
        }
        .padding(8)
    }
}
#endif
