import Foundation

public enum DailyStreakFreezeEventKind: String, Codable, CaseIterable, Equatable, Sendable {
    case earned
    case granted
    case consumed

    public var displayName: String {
        switch self {
        case .earned:
            return "Earned"
        case .granted:
            return "Granted"
        case .consumed:
            return "Consumed"
        }
    }
}

public struct DailyStreakFreezeEvent: Codable, Equatable, Sendable, Identifiable {
    public let id: String
    public let kind: DailyStreakFreezeEventKind
    public let delta: Int
    public let dayKey: String

    public init(id: String, kind: DailyStreakFreezeEventKind, delta: Int, dayKey: String) {
        self.id = id
        self.kind = kind
        self.delta = delta
        self.dayKey = dayKey
    }
}

public enum DailyStreakFreezeBankBounds {
    public static let minMaxCapacity: Int = 1
    public static let maxMaxCapacity: Int = 10
    public static let defaultMaxCapacity: Int = 3
    public static let maxHistoryCount: Int = 30

    public static func isValidCapacity(_ value: Int) -> Bool {
        value >= minMaxCapacity && value <= maxMaxCapacity
    }

    public static func isValidDayKey(_ value: String) -> Bool {
        let parts = value.split(separator: "-", omittingEmptySubsequences: false)
        guard parts.count == 3,
              parts[0].count == 4, parts[1].count == 2, parts[2].count == 2,
              let year = Int(parts[0]), let month = Int(parts[1]), let day = Int(parts[2]),
              year >= 1,
              (1...12).contains(month),
              (1...31).contains(day) else {
            return false
        }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        var components = DateComponents()
        components.year = year
        components.month = month
        components.day = day
        guard let date = calendar.date(from: components) else {
            return false
        }
        let roundTrip = calendar.dateComponents([.year, .month, .day], from: date)
        return roundTrip.year == year && roundTrip.month == month && roundTrip.day == day
    }
}

public struct DailyStreakFreezeBankSnapshot: Codable, Equatable, Sendable {
    public let availableTokens: Int
    public let maxCapacity: Int
    public let totalConsumed: Int
    public let history: [DailyStreakFreezeEvent]

    public init(
        availableTokens: Int = 1,
        maxCapacity: Int = DailyStreakFreezeBankBounds.defaultMaxCapacity,
        totalConsumed: Int = 0,
        history: [DailyStreakFreezeEvent] = []
    ) {
        self.availableTokens = availableTokens
        self.maxCapacity = maxCapacity
        self.totalConsumed = totalConsumed
        self.history = history
    }

    public var isFull: Bool {
        availableTokens >= maxCapacity
    }

    public var isEmpty: Bool {
        availableTokens <= 0
    }

    public var isValid: Bool {
        DailyStreakFreezeBankBounds.isValidCapacity(maxCapacity) &&
        availableTokens >= 0 &&
        availableTokens <= maxCapacity &&
        totalConsumed >= 0 &&
        history.count <= DailyStreakFreezeBankBounds.maxHistoryCount &&
        Set(history.map(\.id)).count == history.count &&
        history.allSatisfy {
            !$0.id.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
            $0.delta > 0 &&
            DailyStreakFreezeBankBounds.isValidDayKey($0.dayKey)
        }
    }

    public var summaryLabel: String {
        "\(availableTokens)/\(maxCapacity) freezes · \(totalConsumed) used"
    }
}

public enum DailyStreakFreezeBankError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed
    case invalidAmount
    case invalidDayKey
    case invalidCapacity
    case invalidEventID
    case duplicateEventID
    case insufficientTokens
    case capacityExceeded
    case counterOverflow

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Streak freeze bank could not be loaded."
        case .saveFailed:
            return "Streak freeze bank could not be saved."
        case .invalidAmount:
            return "Freeze token amount must be positive."
        case .invalidDayKey:
            return "Date must use YYYY-MM-DD format."
        case .invalidCapacity:
            return "Freeze bank capacity must be between 1 and 10."
        case .invalidEventID:
            return "Event identifier cannot be empty."
        case .duplicateEventID:
            return "This freeze event has already been recorded."
        case .insufficientTokens:
            return "No streak freeze tokens are available."
        case .capacityExceeded:
            return "Freeze bank is already at full capacity."
        case .counterOverflow:
            return "Freeze usage counter reached its maximum value."
        }
    }
}

public protocol DailyStreakFreezeBankStore: AnyObject {
    func load() throws -> DailyStreakFreezeBankSnapshot?
    func save(_ snapshot: DailyStreakFreezeBankSnapshot) throws
    func clear()
}

public final class InMemoryDailyStreakFreezeBankStore: DailyStreakFreezeBankStore {
    private var snapshot: DailyStreakFreezeBankSnapshot?

    public init(initialSnapshot: DailyStreakFreezeBankSnapshot? = nil) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> DailyStreakFreezeBankSnapshot? {
        snapshot
    }

    public func save(_ snapshot: DailyStreakFreezeBankSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = nil
    }
}

public final class UserDefaultsDailyStreakFreezeBankStore: DailyStreakFreezeBankStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.daily_streak_freeze_bank.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> DailyStreakFreezeBankSnapshot? {
        guard let data = userDefaults.data(forKey: key) else {
            return nil
        }
        let decoded: DailyStreakFreezeBankSnapshot
        do {
            decoded = try decoder.decode(DailyStreakFreezeBankSnapshot.self, from: data)
        } catch {
            throw DailyStreakFreezeBankError.corruptedData
        }
        guard decoded.isValid else {
            throw DailyStreakFreezeBankError.corruptedData
        }
        return decoded
    }

    public func save(_ snapshot: DailyStreakFreezeBankSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw DailyStreakFreezeBankError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class DailyStreakFreezeBankController: ObservableObject {
    @Published public private(set) var snapshot: DailyStreakFreezeBankSnapshot
    @Published public private(set) var lastError: DailyStreakFreezeBankError?

    private let store: DailyStreakFreezeBankStore

    public init(store: DailyStreakFreezeBankStore = InMemoryDailyStreakFreezeBankStore()) {
        self.store = store
        do {
            self.snapshot = try store.load() ?? DailyStreakFreezeBankSnapshot()
            self.lastError = nil
        } catch let error as DailyStreakFreezeBankError {
            self.snapshot = DailyStreakFreezeBankSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = DailyStreakFreezeBankSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func addTokens(
        id: String,
        amount: Int = 1,
        kind: DailyStreakFreezeEventKind = .earned,
        dayKey: String
    ) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard kind != .consumed else {
            return consumeToken(id: id, dayKey: dayKey)
        }
        let trimmedID = id.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedID.isEmpty else {
            lastError = .invalidEventID
            return false
        }
        guard !snapshot.history.contains(where: { $0.id == trimmedID }) else {
            lastError = .duplicateEventID
            return false
        }
        guard amount > 0 else {
            lastError = .invalidAmount
            return false
        }
        guard DailyStreakFreezeBankBounds.isValidDayKey(dayKey) else {
            lastError = .invalidDayKey
            return false
        }
        let added = snapshot.availableTokens.addingReportingOverflow(amount)
        guard !added.overflow, added.partialValue <= snapshot.maxCapacity else {
            lastError = .capacityExceeded
            return false
        }
        var updatedHistory = snapshot.history
        updatedHistory.append(DailyStreakFreezeEvent(id: trimmedID, kind: kind, delta: amount, dayKey: dayKey))
        if updatedHistory.count > DailyStreakFreezeBankBounds.maxHistoryCount {
            updatedHistory.removeFirst(updatedHistory.count - DailyStreakFreezeBankBounds.maxHistoryCount)
        }
        return persist(DailyStreakFreezeBankSnapshot(
            availableTokens: added.partialValue,
            maxCapacity: snapshot.maxCapacity,
            totalConsumed: snapshot.totalConsumed,
            history: updatedHistory
        ))
    }

    @discardableResult
    public func consumeToken(id: String, dayKey: String) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        let trimmedID = id.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedID.isEmpty else {
            lastError = .invalidEventID
            return false
        }
        guard !snapshot.history.contains(where: { $0.id == trimmedID }) else {
            lastError = .duplicateEventID
            return false
        }
        guard DailyStreakFreezeBankBounds.isValidDayKey(dayKey) else {
            lastError = .invalidDayKey
            return false
        }
        guard snapshot.availableTokens > 0 else {
            lastError = .insufficientTokens
            return false
        }
        let consumedResult = snapshot.totalConsumed.addingReportingOverflow(1)
        guard !consumedResult.overflow else {
            lastError = .counterOverflow
            return false
        }
        var updatedHistory = snapshot.history
        updatedHistory.append(DailyStreakFreezeEvent(id: trimmedID, kind: .consumed, delta: 1, dayKey: dayKey))
        if updatedHistory.count > DailyStreakFreezeBankBounds.maxHistoryCount {
            updatedHistory.removeFirst(updatedHistory.count - DailyStreakFreezeBankBounds.maxHistoryCount)
        }
        return persist(DailyStreakFreezeBankSnapshot(
            availableTokens: snapshot.availableTokens - 1,
            maxCapacity: snapshot.maxCapacity,
            totalConsumed: consumedResult.partialValue,
            history: updatedHistory
        ))
    }

    @discardableResult
    public func setMaxCapacity(_ capacity: Int) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard DailyStreakFreezeBankBounds.isValidCapacity(capacity) else {
            lastError = .invalidCapacity
            return false
        }
        let clampedTokens = min(snapshot.availableTokens, capacity)
        if snapshot.maxCapacity == capacity && snapshot.availableTokens == clampedTokens {
            return lastError == nil
        }
        return persist(DailyStreakFreezeBankSnapshot(
            availableTokens: clampedTokens,
            maxCapacity: capacity,
            totalConsumed: snapshot.totalConsumed,
            history: snapshot.history
        ))
    }

    public func reset() {
        store.clear()
        snapshot = DailyStreakFreezeBankSnapshot()
        lastError = nil
    }

    public func clearError() {
        lastError = nil
    }

    private func persist(_ updated: DailyStreakFreezeBankSnapshot) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        do {
            try store.save(updated)
            snapshot = updated
            lastError = nil
            return true
        } catch let error as DailyStreakFreezeBankError {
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
public struct DailyStreakFreezeBankErrorBannerView: View {
    public let error: DailyStreakFreezeBankError
    public let onDismiss: () -> Void

    public init(error: DailyStreakFreezeBankError, onDismiss: @escaping () -> Void) {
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
public struct DailyStreakFreezeBankCardView: View {
    @ObservedObject public var controller: DailyStreakFreezeBankController

    public init(controller: DailyStreakFreezeBankController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Streak Freeze Bank")
                    .font(.headline)
                Spacer()
                Text(controller.snapshot.summaryLabel)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            if let error = controller.lastError {
                DailyStreakFreezeBankErrorBannerView(error: error) {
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
