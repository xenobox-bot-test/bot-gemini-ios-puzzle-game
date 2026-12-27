import Foundation

public enum BoardAnimationSpeedPreset: String, Codable, CaseIterable, Equatable, Hashable, Sendable, Identifiable {
    case instant
    case brisk
    case normal
    case relaxed

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .instant:
            return "Instant"
        case .brisk:
            return "Brisk"
        case .normal:
            return "Normal"
        case .relaxed:
            return "Relaxed"
        }
    }

    public var durationMultiplier: Double {
        switch self {
        case .instant:
            return 0.0
        case .brisk:
            return 0.65
        case .normal:
            return 1.0
        case .relaxed:
            return 1.4
        }
    }
}

public enum BoardAnimationSpeedBounds {
    public static let minCustomMultiplier: Double = 0.0
    public static let maxCustomMultiplier: Double = 2.0
    public static let defaultCustomMultiplier: Double = 1.0
    public static let baseSlideDurationMs: Double = 120.0
    public static let baseMergeDurationMs: Double = 160.0
    public static let baseSpawnDurationMs: Double = 140.0

    public static func isValidMultiplier(_ value: Double) -> Bool {
        value.isFinite && value >= minCustomMultiplier && value <= maxCustomMultiplier
    }
}

public struct BoardAnimationSpeedProfileSnapshot: Codable, Equatable, Sendable {
    public let preset: BoardAnimationSpeedPreset
    public let customMultiplier: Double
    public let respectReduceMotion: Bool
    public let isSystemReduceMotionEnabled: Bool

    public init(
        preset: BoardAnimationSpeedPreset = .normal,
        customMultiplier: Double = BoardAnimationSpeedBounds.defaultCustomMultiplier,
        respectReduceMotion: Bool = true,
        isSystemReduceMotionEnabled: Bool = false
    ) {
        self.preset = preset
        self.customMultiplier = customMultiplier
        self.respectReduceMotion = respectReduceMotion
        self.isSystemReduceMotionEnabled = isSystemReduceMotionEnabled
    }

    public var isReducedMotionActive: Bool {
        respectReduceMotion && isSystemReduceMotionEnabled
    }

    public var effectiveMultiplier: Double {
        if isReducedMotionActive {
            return 0.0
        }
        return preset.durationMultiplier * customMultiplier
    }

    public var slideDurationMs: Double {
        BoardAnimationSpeedBounds.baseSlideDurationMs * effectiveMultiplier
    }

    public var mergeDurationMs: Double {
        BoardAnimationSpeedBounds.baseMergeDurationMs * effectiveMultiplier
    }

    public var spawnDurationMs: Double {
        BoardAnimationSpeedBounds.baseSpawnDurationMs * effectiveMultiplier
    }

    public var isValid: Bool {
        BoardAnimationSpeedBounds.isValidMultiplier(customMultiplier)
    }

    public var summaryLabel: String {
        if effectiveMultiplier == 0.0 {
            return isReducedMotionActive ? "Instant · Reduce Motion" : "Instant · 0ms"
        }
        return "\(preset.displayName) · \(Int(slideDurationMs.rounded()))ms slide"
    }
}

public enum BoardAnimationSpeedProfileError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed
    case invalidMultiplier

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Animation speed settings could not be loaded."
        case .saveFailed:
            return "Animation speed settings could not be saved."
        case .invalidMultiplier:
            return "Animation speed multiplier must be between 0.0 and 2.0."
        }
    }
}

public protocol BoardAnimationSpeedProfileStore: AnyObject {
    func load() throws -> BoardAnimationSpeedProfileSnapshot?
    func save(_ snapshot: BoardAnimationSpeedProfileSnapshot) throws
    func clear()
}

public final class InMemoryBoardAnimationSpeedProfileStore: BoardAnimationSpeedProfileStore {
    private var snapshot: BoardAnimationSpeedProfileSnapshot?

    public init(initialSnapshot: BoardAnimationSpeedProfileSnapshot? = nil) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> BoardAnimationSpeedProfileSnapshot? {
        snapshot
    }

    public func save(_ snapshot: BoardAnimationSpeedProfileSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = nil
    }
}

public final class UserDefaultsBoardAnimationSpeedProfileStore: BoardAnimationSpeedProfileStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.board_animation_speed_profile.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> BoardAnimationSpeedProfileSnapshot? {
        guard let data = userDefaults.data(forKey: key) else {
            return nil
        }
        let decoded: BoardAnimationSpeedProfileSnapshot
        do {
            decoded = try decoder.decode(BoardAnimationSpeedProfileSnapshot.self, from: data)
        } catch {
            throw BoardAnimationSpeedProfileError.corruptedData
        }
        guard decoded.isValid else {
            throw BoardAnimationSpeedProfileError.corruptedData
        }
        return decoded
    }

    public func save(_ snapshot: BoardAnimationSpeedProfileSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw BoardAnimationSpeedProfileError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class BoardAnimationSpeedProfileController: ObservableObject {
    @Published public private(set) var snapshot: BoardAnimationSpeedProfileSnapshot
    @Published public private(set) var lastError: BoardAnimationSpeedProfileError?

    private let store: BoardAnimationSpeedProfileStore

    public init(store: BoardAnimationSpeedProfileStore = InMemoryBoardAnimationSpeedProfileStore()) {
        self.store = store
        do {
            self.snapshot = try store.load() ?? BoardAnimationSpeedProfileSnapshot()
            self.lastError = nil
        } catch let error as BoardAnimationSpeedProfileError {
            self.snapshot = BoardAnimationSpeedProfileSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = BoardAnimationSpeedProfileSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func selectPreset(_ preset: BoardAnimationSpeedPreset) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        if snapshot.preset == preset {
            return lastError == nil
        }
        return persist(BoardAnimationSpeedProfileSnapshot(
            preset: preset,
            customMultiplier: snapshot.customMultiplier,
            respectReduceMotion: snapshot.respectReduceMotion,
            isSystemReduceMotionEnabled: snapshot.isSystemReduceMotionEnabled
        ))
    }

    @discardableResult
    public func setCustomMultiplier(_ multiplier: Double) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard BoardAnimationSpeedBounds.isValidMultiplier(multiplier) else {
            lastError = .invalidMultiplier
            return false
        }
        if snapshot.customMultiplier == multiplier {
            return lastError == nil
        }
        return persist(BoardAnimationSpeedProfileSnapshot(
            preset: snapshot.preset,
            customMultiplier: multiplier,
            respectReduceMotion: snapshot.respectReduceMotion,
            isSystemReduceMotionEnabled: snapshot.isSystemReduceMotionEnabled
        ))
    }

    @discardableResult
    public func setRespectReduceMotion(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        if snapshot.respectReduceMotion == enabled {
            return lastError == nil
        }
        return persist(BoardAnimationSpeedProfileSnapshot(
            preset: snapshot.preset,
            customMultiplier: snapshot.customMultiplier,
            respectReduceMotion: enabled,
            isSystemReduceMotionEnabled: snapshot.isSystemReduceMotionEnabled
        ))
    }

    @discardableResult
    public func setSystemReduceMotionEnabled(_ enabled: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        if snapshot.isSystemReduceMotionEnabled == enabled {
            return lastError == nil
        }
        return persist(BoardAnimationSpeedProfileSnapshot(
            preset: snapshot.preset,
            customMultiplier: snapshot.customMultiplier,
            respectReduceMotion: snapshot.respectReduceMotion,
            isSystemReduceMotionEnabled: enabled
        ))
    }

    public func reset() {
        store.clear()
        snapshot = BoardAnimationSpeedProfileSnapshot()
        lastError = nil
    }

    public func clearError() {
        lastError = nil
    }

    private func persist(_ updated: BoardAnimationSpeedProfileSnapshot) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        do {
            try store.save(updated)
            snapshot = updated
            lastError = nil
            return true
        } catch let error as BoardAnimationSpeedProfileError {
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
public struct BoardAnimationSpeedProfileErrorBannerView: View {
    public let error: BoardAnimationSpeedProfileError
    public let onDismiss: () -> Void

    public init(error: BoardAnimationSpeedProfileError, onDismiss: @escaping () -> Void) {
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
public struct BoardAnimationSpeedProfileCardView: View {
    @ObservedObject public var controller: BoardAnimationSpeedProfileController

    public init(controller: BoardAnimationSpeedProfileController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Animation Speed")
                    .font(.headline)
                Spacer()
                Text(controller.snapshot.summaryLabel)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            HStack {
                Text("Merge / Spawn")
                    .font(.subheadline)
                Spacer()
                Text("\(Int(controller.snapshot.mergeDurationMs.rounded()))ms / \(Int(controller.snapshot.spawnDurationMs.rounded()))ms")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            if let error = controller.lastError {
                BoardAnimationSpeedProfileErrorBannerView(error: error) {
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
