import Foundation

public enum BoardCornerAnchor: String, Codable, CaseIterable, Equatable, Sendable {
    case topLeft
    case topRight
    case bottomLeft
    case bottomRight

    public var displayName: String {
        switch self {
        case .topLeft:
            return "Top Left"
        case .topRight:
            return "Top Right"
        case .bottomLeft:
            return "Bottom Left"
        case .bottomRight:
            return "Bottom Right"
        }
    }
}

public struct CornerAnchorSnapshot: Codable, Equatable, Sendable {
    public let preferredCorner: BoardCornerAnchor
    public let totalChecks: Int
    public let anchoredCount: Int

    public init(
        preferredCorner: BoardCornerAnchor = .bottomLeft,
        totalChecks: Int = 0,
        anchoredCount: Int = 0
    ) {
        let clampedTotal = max(0, totalChecks)
        self.preferredCorner = preferredCorner
        self.totalChecks = clampedTotal
        self.anchoredCount = min(max(0, anchoredCount), clampedTotal)
    }

    public var anchorRate: Double {
        guard totalChecks > 0 else { return 0 }
        return Double(anchoredCount) / Double(totalChecks)
    }

    public var anchorPercentage: Int {
        Int((anchorRate * 100.0).rounded())
    }
}

public enum CornerAnchorError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Corner anchor coach data could not be loaded."
        case .saveFailed:
            return "Corner anchor coach changes could not be saved."
        }
    }
}

public protocol CornerAnchorStore {
    func load() throws -> CornerAnchorSnapshot
    func save(_ snapshot: CornerAnchorSnapshot) throws
    func clear()
}

public final class InMemoryCornerAnchorStore: CornerAnchorStore {
    private var snapshot: CornerAnchorSnapshot

    public init(initialSnapshot: CornerAnchorSnapshot = CornerAnchorSnapshot()) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> CornerAnchorSnapshot {
        snapshot
    }

    public func save(_ snapshot: CornerAnchorSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = CornerAnchorSnapshot(preferredCorner: snapshot.preferredCorner)
    }
}

public final class UserDefaultsCornerAnchorStore: CornerAnchorStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.corner_anchor.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> CornerAnchorSnapshot {
        guard let data = userDefaults.data(forKey: key) else {
            return CornerAnchorSnapshot()
        }
        do {
            return try decoder.decode(CornerAnchorSnapshot.self, from: data)
        } catch {
            throw CornerAnchorError.corruptedData
        }
    }

    public func save(_ snapshot: CornerAnchorSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw CornerAnchorError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class CornerAnchorController {
    private let store: CornerAnchorStore
    public private(set) var snapshot: CornerAnchorSnapshot
    public private(set) var lastError: CornerAnchorError?

    public init(store: CornerAnchorStore = InMemoryCornerAnchorStore()) {
        self.store = store
        do {
            self.snapshot = try store.load()
            self.lastError = nil
        } catch let error as CornerAnchorError {
            self.snapshot = CornerAnchorSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = CornerAnchorSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectPreferredCorner(_ corner: BoardCornerAnchor) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.preferredCorner != corner else {
            return false
        }
        let updated = CornerAnchorSnapshot(
            preferredCorner: corner,
            totalChecks: snapshot.totalChecks,
            anchoredCount: snapshot.anchoredCount
        )
        return persist(updated)
    }

    @discardableResult
    public func recordCheck(isHighestTileAnchored: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        let updated = CornerAnchorSnapshot(
            preferredCorner: snapshot.preferredCorner,
            totalChecks: snapshot.totalChecks + 1,
            anchoredCount: snapshot.anchoredCount + (isHighestTileAnchored ? 1 : 0)
        )
        return persist(updated)
    }

    public func reset() {
        store.clear()
        snapshot = CornerAnchorSnapshot()
        lastError = nil
    }

    private func persist(_ updated: CornerAnchorSnapshot) -> Bool {
        do {
            try store.save(updated)
            snapshot = updated
            lastError = nil
            return true
        } catch let error as CornerAnchorError {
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

public enum CornerAnchorVisualState: String, Equatable, Sendable {
    case idle
    case drifting
    case locked
}

@available(macOS 11.0, iOS 14.0, *)
public struct CornerAnchorCardView: View {
    public let snapshot: CornerAnchorSnapshot
    public let onSelectCorner: ((BoardCornerAnchor) -> Void)?

    public init(snapshot: CornerAnchorSnapshot, onSelectCorner: ((BoardCornerAnchor) -> Void)? = nil) {
        self.snapshot = snapshot
        self.onSelectCorner = onSelectCorner
    }

    public var visualState: CornerAnchorVisualState {
        guard snapshot.totalChecks > 0 else { return .idle }
        return snapshot.anchorRate >= 0.7 ? .locked : .drifting
    }

    public var accessibilitySummary: String {
        switch visualState {
        case .idle:
            return "Corner anchor coach set to \(snapshot.preferredCorner.displayName), no checks yet"
        case .drifting:
            return "Corner anchor \(snapshot.preferredCorner.displayName) drifting, \(snapshot.anchorPercentage) percent anchored"
        case .locked:
            return "Corner anchor \(snapshot.preferredCorner.displayName) locked, \(snapshot.anchorPercentage) percent anchored"
        }
    }

    public var accessibilityHintText: String {
        "Keep your highest tile in your chosen corner to stabilize merges."
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Label("Corner Anchor", systemImage: visualState == .locked ? "pin.fill" : "pin")
                    .font(.caption.weight(.semibold))
                    .foregroundColor(visualState == .locked ? .green : (visualState == .drifting ? .orange : .secondary))
                Spacer()
                Text(visualState == .idle ? snapshot.preferredCorner.displayName : "\(snapshot.anchorPercentage)%")
                    .font(.caption2.monospacedDigit())
                    .foregroundColor(.secondary)
            }
            if let onSelectCorner {
                HStack(spacing: 6) {
                    ForEach(BoardCornerAnchor.allCases, id: \.self) { corner in
                        Button(corner.displayName) {
                            onSelectCorner(corner)
                        }
                        .font(.caption2.weight(corner == snapshot.preferredCorner ? .bold : .regular))
                    }
                }
            }
        }
        .padding(12)
        .background(Color.secondary.opacity(0.08))
        .cornerRadius(10)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text(accessibilitySummary))
        .accessibilityHint(Text(accessibilityHintText))
    }
}

@available(macOS 11.0, iOS 14.0, *)
public struct CornerAnchorErrorBannerView: View {
    public let error: CornerAnchorError
    public let onReset: (() -> Void)?

    public init(error: CornerAnchorError, onReset: (() -> Void)? = nil) {
        self.error = error
        self.onReset = onReset
    }

    public var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundColor(.orange)
            Text(error.userFacingMessage)
                .font(.caption)
            Spacer()
            if let onReset {
                Button("Reset", action: onReset)
                    .font(.caption.weight(.semibold))
            }
        }
        .padding(10)
        .background(Color.orange.opacity(0.12))
        .cornerRadius(10)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text(error.userFacingMessage))
        .accessibilityHint(Text("Activate Reset to clear corrupted corner anchor data."))
    }
}
#endif
