import Foundation

public enum CoinTransactionKind: String, Equatable, Codable, Sendable {
    case gameReward
    case milestoneBonus
    case dailyBonus
    case powerUpPurchase
    case hintPurchase
    case adjustment
}

public struct CoinTransaction: Equatable, Codable, Sendable, Identifiable {
    public let id: UUID
    public let kind: CoinTransactionKind
    public let amount: Int
    public let balanceAfter: Int
    public let createdAt: Date

    public init(
        id: UUID = UUID(),
        kind: CoinTransactionKind,
        amount: Int,
        balanceAfter: Int,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.kind = kind
        self.amount = amount
        self.balanceAfter = max(0, balanceAfter)
        self.createdAt = createdAt
    }

    public var isCredit: Bool {
        amount > 0
    }
}

public struct CoinWalletSnapshot: Equatable, Codable, Sendable {
    public static let currentSchemaVersion = 1
    public static let maxTransactionCount = 50

    public let schemaVersion: Int
    public private(set) var balance: Int
    public private(set) var lifetimeEarned: Int
    public private(set) var lifetimeSpent: Int
    public private(set) var transactions: [CoinTransaction]

    public init(
        schemaVersion: Int = CoinWalletSnapshot.currentSchemaVersion,
        balance: Int = 0,
        lifetimeEarned: Int = 0,
        lifetimeSpent: Int = 0,
        transactions: [CoinTransaction] = []
    ) {
        self.schemaVersion = schemaVersion
        self.balance = max(0, balance)
        self.lifetimeEarned = max(0, lifetimeEarned)
        self.lifetimeSpent = max(0, lifetimeSpent)
        if transactions.count > Self.maxTransactionCount {
            self.transactions = Array(transactions.suffix(Self.maxTransactionCount))
        } else {
            self.transactions = transactions
        }
    }

    public var recentTransactions: [CoinTransaction] {
        Array(transactions.reversed())
    }

    @discardableResult
    public mutating func credit(
        _ amount: Int,
        kind: CoinTransactionKind = .gameReward,
        at date: Date = Date()
    ) -> Bool {
        guard amount > 0 else {
            return false
        }
        balance += amount
        lifetimeEarned += amount
        appendTransaction(
            CoinTransaction(
                kind: kind,
                amount: amount,
                balanceAfter: balance,
                createdAt: date
            )
        )
        return true
    }

    @discardableResult
    public mutating func debit(
        _ amount: Int,
        kind: CoinTransactionKind = .powerUpPurchase,
        at date: Date = Date()
    ) -> Bool {
        guard amount > 0, balance >= amount else {
            return false
        }
        balance -= amount
        lifetimeSpent += amount
        appendTransaction(
            CoinTransaction(
                kind: kind,
                amount: -amount,
                balanceAfter: balance,
                createdAt: date
            )
        )
        return true
    }

    public mutating func resetLedger() {
        transactions = []
    }

    private mutating func appendTransaction(_ transaction: CoinTransaction) {
        transactions.append(transaction)
        if transactions.count > Self.maxTransactionCount {
            transactions.removeFirst(transactions.count - Self.maxTransactionCount)
        }
    }
}

public enum CoinWalletError: Error, Equatable, Sendable {
    case invalidAmount
    case insufficientFunds(required: Int, available: Int)
    case unsupportedSchemaVersion(Int)
    case corruptedData

    public var userFacingMessage: String {
        switch self {
        case .invalidAmount:
            return "Coin amount must be greater than zero."
        case .insufficientFunds(let required, let available):
            return "Need \(required) coins, but only \(available) available."
        case .unsupportedSchemaVersion(let version):
            return "Saved coin wallet uses an unsupported format (v\(version))."
        case .corruptedData:
            return "Saved coin wallet could not be read."
        }
    }
}

public protocol CoinWalletStore {
    func load() throws -> CoinWalletSnapshot?
    func save(_ snapshot: CoinWalletSnapshot) throws
    func clear()
}

public final class InMemoryCoinWalletStore: CoinWalletStore {
    private var stored: CoinWalletSnapshot?

    public init(initialSnapshot: CoinWalletSnapshot? = nil) {
        self.stored = initialSnapshot
    }

    public func load() throws -> CoinWalletSnapshot? {
        stored
    }

    public func save(_ snapshot: CoinWalletSnapshot) throws {
        stored = snapshot
    }

    public func clear() {
        stored = nil
    }
}

public final class UserDefaultsCoinWalletStore: CoinWalletStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.coin_wallet.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
        self.encoder.dateEncodingStrategy = .iso8601
        self.decoder.dateDecodingStrategy = .iso8601
    }

    public func load() throws -> CoinWalletSnapshot? {
        guard let data = userDefaults.data(forKey: key) else {
            return nil
        }
        let decoded: CoinWalletSnapshot
        do {
            decoded = try decoder.decode(CoinWalletSnapshot.self, from: data)
        } catch {
            throw CoinWalletError.corruptedData
        }
        guard decoded.schemaVersion == CoinWalletSnapshot.currentSchemaVersion else {
            throw CoinWalletError.unsupportedSchemaVersion(decoded.schemaVersion)
        }
        return decoded
    }

    public func save(_ snapshot: CoinWalletSnapshot) throws {
        let data = try encoder.encode(snapshot)
        userDefaults.set(data, forKey: key)
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class CoinWalletController {
    private let store: CoinWalletStore
    public private(set) var snapshot: CoinWalletSnapshot
    public private(set) var lastError: CoinWalletError?

    public init(
        store: CoinWalletStore = UserDefaultsCoinWalletStore(),
        startingBalance: Int = 0
    ) {
        self.store = store
        do {
            if let loaded = try store.load() {
                self.snapshot = loaded
            } else {
                self.snapshot = CoinWalletSnapshot(
                    balance: startingBalance,
                    lifetimeEarned: max(0, startingBalance)
                )
            }
            self.lastError = nil
        } catch let error as CoinWalletError {
            self.snapshot = CoinWalletSnapshot(
                balance: startingBalance,
                lifetimeEarned: max(0, startingBalance)
            )
            self.lastError = error
        } catch {
            self.snapshot = CoinWalletSnapshot(
                balance: startingBalance,
                lifetimeEarned: max(0, startingBalance)
            )
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func earn(
        _ amount: Int,
        kind: CoinTransactionKind = .gameReward,
        at date: Date = Date()
    ) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard amount > 0 else {
            lastError = .invalidAmount
            return false
        }
        var next = snapshot
        next.credit(amount, kind: kind, at: date)
        return persist(next)
    }

    @discardableResult
    public func spend(
        _ amount: Int,
        kind: CoinTransactionKind = .powerUpPurchase,
        at date: Date = Date()
    ) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard amount > 0 else {
            lastError = .invalidAmount
            return false
        }
        guard snapshot.balance >= amount else {
            lastError = .insufficientFunds(required: amount, available: snapshot.balance)
            return false
        }
        var next = snapshot
        next.debit(amount, kind: kind, at: date)
        return persist(next)
    }

    public func clearError() {
        guard lastError != .corruptedData else {
            return
        }
        lastError = nil
    }

    public func reset(startingBalance: Int = 0) {
        store.clear()
        snapshot = CoinWalletSnapshot(
            balance: startingBalance,
            lifetimeEarned: max(0, startingBalance)
        )
        lastError = nil
    }

    @discardableResult
    private func persist(_ candidate: CoinWalletSnapshot) -> Bool {
        do {
            try store.save(candidate)
            snapshot = candidate
            lastError = nil
            return true
        } catch let error as CoinWalletError {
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
public struct CoinWalletBadgeView: View {
    public enum VisualState: Equatable, Sendable {
        case empty
        case funded
    }

    public let snapshot: CoinWalletSnapshot

    public init(snapshot: CoinWalletSnapshot) {
        self.snapshot = snapshot
    }

    public var visualState: VisualState {
        snapshot.balance > 0 ? .funded : .empty
    }

    public var formattedBalance: String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.locale = Locale(identifier: "en_US")
        return formatter.string(from: NSNumber(value: snapshot.balance)) ?? "\(snapshot.balance)"
    }

    public var accessibilityLabel: String {
        "\(formattedBalance) coins available"
    }

    public var accessibilityHint: String {
        visualState == .empty
            ? "Earn coins by completing games or daily rewards"
            : "Coins can be spent on hints and board skins"
    }

    public var body: some View {
        let accentColor: Color = visualState == .funded ? .yellow : .secondary
        return HStack(spacing: 5) {
            Image(systemName: "circle.hexagongrid.fill")
                .font(.caption.weight(.semibold))
                .foregroundColor(accentColor)
                .accessibilityHidden(true)
            Text(formattedBalance)
                .font(.caption.weight(.bold))
                .foregroundColor(.primary)
                .lineLimit(1)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(accentColor.opacity(0.16))
        .clipShape(Capsule())
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text(accessibilityLabel))
        .accessibilityHint(Text(accessibilityHint))
    }
}

@available(macOS 11.0, iOS 14.0, *)
public struct CoinWalletErrorBannerView: View {
    public let error: CoinWalletError
    public let onReset: (() -> Void)?

    public init(error: CoinWalletError, onReset: (() -> Void)? = nil) {
        self.error = error
        self.onReset = onReset
    }

    public var accessibilitySummary: String {
        "Coin wallet error: \(error.userFacingMessage)"
    }

    public var accessibilityHint: String {
        "Reset to restore coin wallet"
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
                    .accessibilityLabel("Reset coin wallet")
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
