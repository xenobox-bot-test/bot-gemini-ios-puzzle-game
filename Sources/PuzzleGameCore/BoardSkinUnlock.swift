import Foundation

public enum BoardSkinID: String, CaseIterable, Equatable, Codable, Sendable, Identifiable {
    case classic
    case midnight
    case forest
    case sunset
    case ocean

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .classic:
            return "Classic"
        case .midnight:
            return "Midnight"
        case .forest:
            return "Forest"
        case .sunset:
            return "Sunset"
        case .ocean:
            return "Ocean"
        }
    }

    public var unlockCostCoins: Int {
        switch self {
        case .classic:
            return 0
        case .midnight:
            return 150
        case .forest:
            return 250
        case .sunset:
            return 350
        case .ocean:
            return 500
        }
    }
}

public struct BoardSkinUnlockSnapshot: Equatable, Codable, Sendable {
    public static let currentSchemaVersion = 1

    public let schemaVersion: Int
    public private(set) var unlockedSkins: [BoardSkinID]
    public private(set) var selectedSkin: BoardSkinID

    public init(
        schemaVersion: Int = BoardSkinUnlockSnapshot.currentSchemaVersion,
        unlockedSkins: [BoardSkinID] = [.classic],
        selectedSkin: BoardSkinID = .classic
    ) {
        var unique: [BoardSkinID] = []
        for skin in unlockedSkins where !unique.contains(skin) {
            unique.append(skin)
        }
        if !unique.contains(.classic) {
            unique.insert(.classic, at: 0)
        }
        self.schemaVersion = schemaVersion
        self.unlockedSkins = unique
        self.selectedSkin = unique.contains(selectedSkin) ? selectedSkin : .classic
    }

    public var unlockedCount: Int {
        unlockedSkins.count
    }

    public var isAllUnlocked: Bool {
        unlockedSkins.count == BoardSkinID.allCases.count
    }

    public func isUnlocked(_ skin: BoardSkinID) -> Bool {
        unlockedSkins.contains(skin)
    }

    @discardableResult
    public mutating func unlock(_ skin: BoardSkinID) -> Bool {
        guard !unlockedSkins.contains(skin) else {
            return false
        }
        unlockedSkins.append(skin)
        return true
    }

    @discardableResult
    public mutating func select(_ skin: BoardSkinID) -> Bool {
        guard unlockedSkins.contains(skin) else {
            return false
        }
        selectedSkin = skin
        return true
    }
}

public enum BoardSkinUnlockError: Error, Equatable, Sendable {
    case skinNotUnlocked(BoardSkinID)
    case skinAlreadyUnlocked(BoardSkinID)
    case unsupportedSchemaVersion(Int)
    case corruptedData

    public var userFacingMessage: String {
        switch self {
        case .skinNotUnlocked(let skin):
            return "Unlock \(skin.displayName) before selecting it."
        case .skinAlreadyUnlocked(let skin):
            return "\(skin.displayName) is already unlocked."
        case .unsupportedSchemaVersion(let version):
            return "Saved board skins use an unsupported format (v\(version))."
        case .corruptedData:
            return "Saved board skin collection could not be read."
        }
    }
}

public protocol BoardSkinUnlockStore {
    func load() throws -> BoardSkinUnlockSnapshot?
    func save(_ snapshot: BoardSkinUnlockSnapshot) throws
    func clear()
}

public final class InMemoryBoardSkinUnlockStore: BoardSkinUnlockStore {
    private var stored: BoardSkinUnlockSnapshot?

    public init(initialSnapshot: BoardSkinUnlockSnapshot? = nil) {
        self.stored = initialSnapshot
    }

    public func load() throws -> BoardSkinUnlockSnapshot? {
        stored
    }

    public func save(_ snapshot: BoardSkinUnlockSnapshot) throws {
        stored = snapshot
    }

    public func clear() {
        stored = nil
    }
}

public final class UserDefaultsBoardSkinUnlockStore: BoardSkinUnlockStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.board_skins.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> BoardSkinUnlockSnapshot? {
        guard let data = userDefaults.data(forKey: key) else {
            return nil
        }
        let decoded: BoardSkinUnlockSnapshot
        do {
            decoded = try decoder.decode(BoardSkinUnlockSnapshot.self, from: data)
        } catch {
            throw BoardSkinUnlockError.corruptedData
        }
        guard decoded.schemaVersion == BoardSkinUnlockSnapshot.currentSchemaVersion else {
            throw BoardSkinUnlockError.unsupportedSchemaVersion(decoded.schemaVersion)
        }
        return decoded
    }

    public func save(_ snapshot: BoardSkinUnlockSnapshot) throws {
        let data = try encoder.encode(snapshot)
        userDefaults.set(data, forKey: key)
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class BoardSkinUnlockController {
    private let store: BoardSkinUnlockStore
    public private(set) var snapshot: BoardSkinUnlockSnapshot
    public private(set) var lastError: BoardSkinUnlockError?

    public init(store: BoardSkinUnlockStore = UserDefaultsBoardSkinUnlockStore()) {
        self.store = store
        do {
            self.snapshot = try store.load() ?? BoardSkinUnlockSnapshot()
            self.lastError = nil
        } catch let error as BoardSkinUnlockError {
            self.snapshot = BoardSkinUnlockSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = BoardSkinUnlockSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func unlockSkin(_ skin: BoardSkinID) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        var next = snapshot
        guard next.unlock(skin) else {
            lastError = .skinAlreadyUnlocked(skin)
            return false
        }
        return persist(next)
    }

    @discardableResult
    public func selectSkin(_ skin: BoardSkinID) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        var next = snapshot
        guard next.select(skin) else {
            lastError = .skinNotUnlocked(skin)
            return false
        }
        return persist(next)
    }

    public func clearError() {
        guard lastError != .corruptedData else {
            return
        }
        lastError = nil
    }

    public func reset() {
        store.clear()
        snapshot = BoardSkinUnlockSnapshot()
        lastError = nil
    }

    @discardableResult
    private func persist(_ candidate: BoardSkinUnlockSnapshot) -> Bool {
        do {
            try store.save(candidate)
            snapshot = candidate
            lastError = nil
            return true
        } catch let error as BoardSkinUnlockError {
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
public struct BoardSkinGalleryCardView: View {
    public enum VisualState: Equatable {
        case starter
        case collecting
        case allUnlocked
    }

    public let snapshot: BoardSkinUnlockSnapshot
    public let onSelect: ((BoardSkinID) -> Void)?

    public init(
        snapshot: BoardSkinUnlockSnapshot,
        onSelect: ((BoardSkinID) -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSelect = onSelect
    }

    public var visualState: VisualState {
        if snapshot.unlockedCount >= BoardSkinID.allCases.count {
            return .allUnlocked
        }
        if snapshot.unlockedCount > 1 {
            return .collecting
        }
        return .starter
    }

    public var progressText: String {
        "\(snapshot.unlockedCount)/\(BoardSkinID.allCases.count) unlocked"
    }

    public var accessibilitySummary: String {
        "Board skins: \(snapshot.selectedSkin.displayName) selected, \(snapshot.unlockedCount) of \(BoardSkinID.allCases.count) unlocked"
    }

    public var accessibilityHint: String {
        switch visualState {
        case .allUnlocked:
            return "All board skins unlocked. Choose any skin to apply it"
        case .collecting:
            return "Select an unlocked skin or earn coins to unlock more"
        case .starter:
            return "Classic skin active. Earn coins to unlock additional skins"
        }
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Board Skins")
                    .font(.subheadline.weight(.bold))
                    .foregroundColor(.primary)
                Spacer()
                Text(progressText)
                    .font(.caption.weight(.semibold))
                    .foregroundColor(.secondary)
            }
            HStack(spacing: 6) {
                ForEach(BoardSkinID.allCases) { skin in
                    let unlocked = snapshot.isUnlocked(skin)
                    let selected = snapshot.selectedSkin == skin
                    Button(skin.displayName) {
                        onSelect?(skin)
                    }
                    .font(.caption2.weight(.semibold))
                    .buttonStyle(PlainButtonStyle())
                    .padding(.horizontal, 8)
                    .padding(.vertical, 5)
                    .background(
                        selected
                            ? Color.accentColor.opacity(0.24)
                            : (unlocked ? Color.secondary.opacity(0.14) : Color.secondary.opacity(0.06))
                    )
                    .foregroundColor(selected ? .accentColor : (unlocked ? .primary : .secondary))
                    .clipShape(Capsule())
                    .disabled(onSelect == nil || !unlocked)
                }
            }
        }
        .padding(12)
        .background(visualState == .allUnlocked ? Color.green.opacity(0.08) : Color.secondary.opacity(0.08))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .strokeBorder(
                    visualState == .allUnlocked ? Color.green.opacity(0.35) : Color.clear,
                    lineWidth: 1
                )
        )
        .cornerRadius(12)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(accessibilitySummary)
        .accessibilityHint(accessibilityHint)
    }
}

@available(macOS 11.0, iOS 14.0, *)
public struct BoardSkinUnlockErrorBannerView: View {
    public let error: BoardSkinUnlockError
    public let onReset: (() -> Void)?

    public init(error: BoardSkinUnlockError, onReset: (() -> Void)? = nil) {
        self.error = error
        self.onReset = onReset
    }

    public var accessibilitySummary: String {
        "Board skins error: \(error.userFacingMessage)"
    }

    public var accessibilityHint: String {
        "Reset to restore board skin settings"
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
                    .accessibilityLabel("Reset board skins")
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
