import Foundation

public struct MoveUndoQuotaSnapshot: Equatable, Codable, Sendable {
    public static let currentSchemaVersion = 1
    public static let defaultMaxCharges = 3

    public let schemaVersion: Int
    public private(set) var remainingCharges: Int
    public let maxCharges: Int
    public private(set) var totalUndosUsed: Int

    public init(
        schemaVersion: Int = MoveUndoQuotaSnapshot.currentSchemaVersion,
        remainingCharges: Int? = nil,
        maxCharges: Int = MoveUndoQuotaSnapshot.defaultMaxCharges,
        totalUndosUsed: Int = 0
    ) {
        let clampedMax = max(1, maxCharges)
        self.schemaVersion = schemaVersion
        self.maxCharges = clampedMax
        self.remainingCharges = min(clampedMax, max(0, remainingCharges ?? clampedMax))
        self.totalUndosUsed = max(0, totalUndosUsed)
    }

    public var canUndo: Bool {
        remainingCharges > 0
    }

    public var isFull: Bool {
        remainingCharges >= maxCharges
    }

    @discardableResult
    public mutating func consumeUndo() -> Bool {
        guard remainingCharges > 0 else {
            return false
        }
        remainingCharges -= 1
        totalUndosUsed += 1
        return true
    }

    public mutating func refillForNewGame() {
        remainingCharges = maxCharges
    }

    public mutating func grantBonusCharges(_ count: Int) {
        guard count > 0 else {
            return
        }
        remainingCharges = min(maxCharges, remainingCharges + count)
    }
}

public enum MoveUndoQuotaError: Error, Equatable, Sendable {
    case exhausted
    case unsupportedSchemaVersion(Int)
    case corruptedData

    public var userFacingMessage: String {
        switch self {
        case .exhausted:
            return "No undo charges left for this game."
        case .unsupportedSchemaVersion(let version):
            return "Saved undo quota uses an unsupported format (v\(version))."
        case .corruptedData:
            return "Saved undo quota could not be read."
        }
    }
}

public protocol MoveUndoQuotaStore {
    func load() throws -> MoveUndoQuotaSnapshot?
    func save(_ snapshot: MoveUndoQuotaSnapshot) throws
    func clear()
}

public final class InMemoryMoveUndoQuotaStore: MoveUndoQuotaStore {
    private var stored: MoveUndoQuotaSnapshot?

    public init(initialSnapshot: MoveUndoQuotaSnapshot? = nil) {
        self.stored = initialSnapshot
    }

    public func load() throws -> MoveUndoQuotaSnapshot? {
        stored
    }

    public func save(_ snapshot: MoveUndoQuotaSnapshot) throws {
        stored = snapshot
    }

    public func clear() {
        stored = nil
    }
}

public final class UserDefaultsMoveUndoQuotaStore: MoveUndoQuotaStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.undo_quota.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> MoveUndoQuotaSnapshot? {
        guard let data = userDefaults.data(forKey: key) else {
            return nil
        }
        let decoded: MoveUndoQuotaSnapshot
        do {
            decoded = try decoder.decode(MoveUndoQuotaSnapshot.self, from: data)
        } catch {
            throw MoveUndoQuotaError.corruptedData
        }
        guard decoded.schemaVersion == MoveUndoQuotaSnapshot.currentSchemaVersion else {
            throw MoveUndoQuotaError.unsupportedSchemaVersion(decoded.schemaVersion)
        }
        return decoded
    }

    public func save(_ snapshot: MoveUndoQuotaSnapshot) throws {
        let data = try encoder.encode(snapshot)
        userDefaults.set(data, forKey: key)
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class MoveUndoQuotaController {
    private let store: MoveUndoQuotaStore
    public let maxCharges: Int
    public private(set) var snapshot: MoveUndoQuotaSnapshot
    public private(set) var lastError: MoveUndoQuotaError?

    public init(
        store: MoveUndoQuotaStore = UserDefaultsMoveUndoQuotaStore(),
        maxCharges: Int = MoveUndoQuotaSnapshot.defaultMaxCharges
    ) {
        self.store = store
        self.maxCharges = max(1, maxCharges)
        do {
            self.snapshot = try store.load() ?? MoveUndoQuotaSnapshot(maxCharges: self.maxCharges)
            self.lastError = nil
        } catch let error as MoveUndoQuotaError {
            self.snapshot = MoveUndoQuotaSnapshot(maxCharges: self.maxCharges)
            self.lastError = error
        } catch {
            self.snapshot = MoveUndoQuotaSnapshot(maxCharges: self.maxCharges)
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func consumeUndo() -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        var next = snapshot
        guard next.consumeUndo() else {
            lastError = .exhausted
            return false
        }
        return persist(next)
    }

    public func refillForNewGame() {
        guard lastError != .corruptedData else {
            return
        }
        var next = snapshot
        next.refillForNewGame()
        guard next != snapshot else {
            return
        }
        persist(next)
    }

    public func grantBonusCharges(_ count: Int) {
        guard lastError != .corruptedData else {
            return
        }
        var next = snapshot
        next.grantBonusCharges(count)
        guard next != snapshot else {
            return
        }
        persist(next)
    }

    public func clearError() {
        guard lastError != .corruptedData else {
            return
        }
        lastError = nil
    }

    public func reset() {
        store.clear()
        snapshot = MoveUndoQuotaSnapshot(maxCharges: maxCharges)
        lastError = nil
    }

    @discardableResult
    private func persist(_ candidate: MoveUndoQuotaSnapshot) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        do {
            try store.save(candidate)
            snapshot = candidate
            lastError = nil
            return true
        } catch let error as MoveUndoQuotaError {
            lastError = error
            return false
        } catch {
            lastError = .corruptedData
            return false
        }
    }
}

#if canImport(SwiftUI)
import SwiftUI

@available(macOS 11.0, iOS 14.0, *)
public struct MoveUndoQuotaBadgeView: View {
    public enum VisualState: Equatable, Sendable {
        case normal
        case low
        case exhausted
    }

    public let snapshot: MoveUndoQuotaSnapshot

    public init(snapshot: MoveUndoQuotaSnapshot) {
        self.snapshot = snapshot
    }

    public var visualState: VisualState {
        if snapshot.remainingCharges == 0 {
            return .exhausted
        }
        if snapshot.remainingCharges == 1 {
            return .low
        }
        return .normal
    }

    public var quotaText: String {
        "\(snapshot.remainingCharges)/\(snapshot.maxCharges)"
    }

    public var accentColor: Color {
        switch visualState {
        case .normal:
            return .purple
        case .low:
            return .orange
        case .exhausted:
            return .red
        }
    }

    public var accessibilityLabel: String {
        "\(snapshot.remainingCharges) of \(snapshot.maxCharges) undo charges remaining"
    }

    public var accessibilityHint: String {
        switch visualState {
        case .exhausted:
            return "Start a new game to refill undo charges"
        case .low:
            return "Last undo charge remaining"
        case .normal:
            return "Undo charges available for this game"
        }
    }

    public var body: some View {
        HStack(spacing: 5) {
            Image(systemName: "arrow.uturn.backward.circle.fill")
                .font(.caption.weight(.semibold))
                .foregroundColor(accentColor)
                .accessibilityHidden(true)
            Text(quotaText)
                .font(.caption.weight(.bold))
                .foregroundColor(accentColor)
                .lineLimit(1)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(accentColor.opacity(0.14))
        .clipShape(Capsule())
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text(accessibilityLabel))
        .accessibilityHint(Text(accessibilityHint))
    }
}

@available(macOS 11.0, iOS 14.0, *)
public struct MoveUndoQuotaErrorBannerView: View {
    public let error: MoveUndoQuotaError
    public let onReset: (() -> Void)?

    public init(error: MoveUndoQuotaError, onReset: (() -> Void)? = nil) {
        self.error = error
        self.onReset = onReset
    }

    public var accessibilitySummary: String {
        "Undo quota error: \(error.userFacingMessage)"
    }

    public var accessibilityHint: String {
        "Reset to restore undo quota"
    }

    public var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.subheadline.weight(.bold))
                .foregroundColor(.orange)
                .padding(6)
                .background(Color.orange.opacity(0.16))
                .clipShape(Circle())
                .accessibilityHidden(true)
            Text(error.userFacingMessage)
                .font(.caption)
                .foregroundColor(.secondary)
                .lineLimit(2)
            Spacer(minLength: 4)
            if let onReset {
                Button("Reset", action: onReset)
                    .font(.caption.weight(.semibold))
                    .buttonStyle(PlainButtonStyle())
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Color.orange.opacity(0.18))
                    .foregroundColor(.orange)
                    .clipShape(Capsule())
                    .accessibilityLabel("Reset undo quota")
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Color.orange.opacity(0.10))
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .strokeBorder(Color.orange.opacity(0.45), lineWidth: 1)
        )
        .cornerRadius(10)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(accessibilitySummary)
        .accessibilityHint(accessibilityHint)
    }
}
#endif
