import Foundation

public enum SessionUndoQuotaMode: String, Codable, CaseIterable, Equatable, Hashable, Sendable, Identifiable {
    case unlimited
    case classic3
    case strict1
    case challenge0

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .unlimited:
            return "Unlimited"
        case .classic3:
            return "Classic (3)"
        case .strict1:
            return "Strict (1)"
        case .challenge0:
            return "No Undo"
        }
    }

    public var baseAllowance: Int? {
        switch self {
        case .unlimited:
            return nil
        case .classic3:
            return 3
        case .strict1:
            return 1
        case .challenge0:
            return 0
        }
    }
}

public enum SessionUndoQuotaBounds {
    public static let maxBonusUndos: Int = 20

    public static func isValidBonus(_ value: Int) -> Bool {
        value >= 0 && value <= maxBonusUndos
    }
}

public struct SessionUndoQuotaProfileSnapshot: Codable, Equatable, Sendable {
    public let mode: SessionUndoQuotaMode
    public let usedCount: Int
    public let bonusGranted: Int

    public init(
        mode: SessionUndoQuotaMode = .classic3,
        usedCount: Int = 0,
        bonusGranted: Int = 0
    ) {
        self.mode = mode
        self.usedCount = usedCount
        self.bonusGranted = bonusGranted
    }

    public var totalAllowance: Int? {
        guard let base = mode.baseAllowance else {
            return nil
        }
        let sum = base.addingReportingOverflow(bonusGranted)
        return sum.overflow ? Int.max : sum.partialValue
    }

    public var remainingCount: Int? {
        guard let total = totalAllowance else {
            return nil
        }
        return max(total - usedCount, 0)
    }

    public var canUndo: Bool {
        guard let remaining = remainingCount else {
            return true
        }
        return remaining > 0
    }

    public var isValid: Bool {
        guard usedCount >= 0, SessionUndoQuotaBounds.isValidBonus(bonusGranted) else {
            return false
        }
        if let total = totalAllowance {
            return usedCount <= total
        }
        return true
    }

    public var summaryLabel: String {
        guard let remaining = remainingCount, let total = totalAllowance else {
            return "\(mode.displayName) · \(usedCount) used"
        }
        return "\(mode.displayName) · \(remaining)/\(total) left"
    }
}

public enum SessionUndoQuotaProfileError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed
    case quotaExhausted
    case invalidBonusAmount
    case bonusLimitExceeded
    case counterOverflow

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Undo quota data could not be loaded."
        case .saveFailed:
            return "Undo quota data could not be saved."
        case .quotaExhausted:
            return "No undos remain for this session."
        case .invalidBonusAmount:
            return "Bonus undo amount must be positive."
        case .bonusLimitExceeded:
            return "Bonus undo limit has been reached."
        case .counterOverflow:
            return "Undo usage counter reached its maximum value."
        }
    }
}

public protocol SessionUndoQuotaProfileStore: AnyObject {
    func load() throws -> SessionUndoQuotaProfileSnapshot?
    func save(_ snapshot: SessionUndoQuotaProfileSnapshot) throws
    func clear()
}

public final class InMemorySessionUndoQuotaProfileStore: SessionUndoQuotaProfileStore {
    private var snapshot: SessionUndoQuotaProfileSnapshot?

    public init(initialSnapshot: SessionUndoQuotaProfileSnapshot? = nil) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> SessionUndoQuotaProfileSnapshot? {
        snapshot
    }

    public func save(_ snapshot: SessionUndoQuotaProfileSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = nil
    }
}

public final class UserDefaultsSessionUndoQuotaProfileStore: SessionUndoQuotaProfileStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.session_undo_quota_profile.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> SessionUndoQuotaProfileSnapshot? {
        guard let data = userDefaults.data(forKey: key) else {
            return nil
        }
        let decoded: SessionUndoQuotaProfileSnapshot
        do {
            decoded = try decoder.decode(SessionUndoQuotaProfileSnapshot.self, from: data)
        } catch {
            throw SessionUndoQuotaProfileError.corruptedData
        }
        guard decoded.isValid else {
            throw SessionUndoQuotaProfileError.corruptedData
        }
        return decoded
    }

    public func save(_ snapshot: SessionUndoQuotaProfileSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw SessionUndoQuotaProfileError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class SessionUndoQuotaProfileController: ObservableObject {
    @Published public private(set) var snapshot: SessionUndoQuotaProfileSnapshot
    @Published public private(set) var lastError: SessionUndoQuotaProfileError?

    private let store: SessionUndoQuotaProfileStore

    public init(store: SessionUndoQuotaProfileStore = InMemorySessionUndoQuotaProfileStore()) {
        self.store = store
        do {
            self.snapshot = try store.load() ?? SessionUndoQuotaProfileSnapshot()
            self.lastError = nil
        } catch let error as SessionUndoQuotaProfileError {
            self.snapshot = SessionUndoQuotaProfileSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = SessionUndoQuotaProfileSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectMode(_ mode: SessionUndoQuotaMode) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        if snapshot.mode == mode {
            return lastError == nil
        }
        return persist(SessionUndoQuotaProfileSnapshot(
            mode: mode,
            usedCount: 0,
            bonusGranted: 0
        ))
    }

    @discardableResult
    public func consumeUndo() -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard snapshot.canUndo else {
            lastError = .quotaExhausted
            return false
        }
        let nextUsed = snapshot.usedCount.addingReportingOverflow(1)
        guard !nextUsed.overflow else {
            lastError = .counterOverflow
            return false
        }
        return persist(SessionUndoQuotaProfileSnapshot(
            mode: snapshot.mode,
            usedCount: nextUsed.partialValue,
            bonusGranted: snapshot.bonusGranted
        ))
    }

    @discardableResult
    public func grantBonusUndos(_ amount: Int) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard amount > 0 else {
            lastError = .invalidBonusAmount
            return false
        }
        let nextBonus = snapshot.bonusGranted.addingReportingOverflow(amount)
        guard !nextBonus.overflow, SessionUndoQuotaBounds.isValidBonus(nextBonus.partialValue) else {
            lastError = .bonusLimitExceeded
            return false
        }
        return persist(SessionUndoQuotaProfileSnapshot(
            mode: snapshot.mode,
            usedCount: snapshot.usedCount,
            bonusGranted: nextBonus.partialValue
        ))
    }

    public func reset() {
        store.clear()
        snapshot = SessionUndoQuotaProfileSnapshot()
        lastError = nil
    }

    public func clearError() {
        lastError = nil
    }

    private func persist(_ updated: SessionUndoQuotaProfileSnapshot) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        do {
            try store.save(updated)
            snapshot = updated
            lastError = nil
            return true
        } catch let error as SessionUndoQuotaProfileError {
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
public struct SessionUndoQuotaProfileErrorBannerView: View {
    public let error: SessionUndoQuotaProfileError
    public let onDismiss: () -> Void

    public init(error: SessionUndoQuotaProfileError, onDismiss: @escaping () -> Void) {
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
public struct SessionUndoQuotaProfileCardView: View {
    @ObservedObject public var controller: SessionUndoQuotaProfileController

    public init(controller: SessionUndoQuotaProfileController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Undo Quota")
                    .font(.headline)
                Spacer()
                Text(controller.snapshot.summaryLabel)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            if let error = controller.lastError {
                SessionUndoQuotaProfileErrorBannerView(error: error) {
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
