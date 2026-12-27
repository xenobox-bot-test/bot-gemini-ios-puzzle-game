import Foundation

public enum CornerAnchorPosition: String, Codable, CaseIterable, Equatable, Hashable, Sendable, Identifiable {
    case topLeft
    case topRight
    case bottomLeft
    case bottomRight

    public var id: String { rawValue }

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

    public var primaryDirectionLabel: String {
        switch self {
        case .topLeft, .topRight:
            return "Up"
        case .bottomLeft, .bottomRight:
            return "Down"
        }
    }

    public var secondaryDirectionLabel: String {
        switch self {
        case .topLeft, .bottomLeft:
            return "Left"
        case .topRight, .bottomRight:
            return "Right"
        }
    }

    public var avoidDirectionLabel: String {
        switch self {
        case .topLeft, .topRight:
            return "Down"
        case .bottomLeft, .bottomRight:
            return "Up"
        }
    }
}

public enum CornerLockStrategyLesson: String, Codable, CaseIterable, Equatable, Hashable, Sendable, Identifiable {
    case keepMaxInCorner
    case monotonicEdge
    case avoidOppositeSwipe
    case recoverDisplacedMax

    public var id: String { rawValue }

    public var stepNumber: Int {
        switch self {
        case .keepMaxInCorner:
            return 1
        case .monotonicEdge:
            return 2
        case .avoidOppositeSwipe:
            return 3
        case .recoverDisplacedMax:
            return 4
        }
    }

    public var title: String {
        switch self {
        case .keepMaxInCorner:
            return "Anchor your highest tile"
        case .monotonicEdge:
            return "Build a descending edge"
        case .avoidOppositeSwipe:
            return "Avoid pulling out of the anchor"
        case .recoverDisplacedMax:
            return "Re-seat a displaced max tile"
        }
    }

    public var coachingTip: String {
        switch self {
        case .keepMaxInCorner:
            return "Choose one corner and keep your largest tile parked there throughout the run."
        case .monotonicEdge:
            return "Order your next highest tiles along the anchor edge so merges cascade cleanly."
        case .avoidOppositeSwipe:
            return "Only swipe away from your anchor edge when that edge is completely filled."
        case .recoverDisplacedMax:
            return "If the max tile slides out, clear space along the edge and return it immediately."
        }
    }
}

public struct CornerLockStrategyGuideSnapshot: Codable, Equatable, Sendable {
    public let preferredCorner: CornerAnchorPosition
    public let isGuideVisible: Bool
    public let completedLessonIDs: Set<String>

    public init(
        preferredCorner: CornerAnchorPosition = .bottomLeft,
        isGuideVisible: Bool = true,
        completedLessonIDs: Set<String> = []
    ) {
        self.preferredCorner = preferredCorner
        self.isGuideVisible = isGuideVisible
        self.completedLessonIDs = completedLessonIDs
    }

    public func isCompleted(_ lesson: CornerLockStrategyLesson) -> Bool {
        completedLessonIDs.contains(lesson.rawValue)
    }

    public var completedCount: Int {
        CornerLockStrategyLesson.allCases.filter { completedLessonIDs.contains($0.rawValue) }.count
    }

    public var progressRatio: Double {
        let total = CornerLockStrategyLesson.allCases.count
        guard total > 0 else {
            return 0.0
        }
        return Double(completedCount) / Double(total)
    }

    public var isComplete: Bool {
        completedCount == CornerLockStrategyLesson.allCases.count
    }

    public var nextRecommendedLesson: CornerLockStrategyLesson? {
        CornerLockStrategyLesson.allCases
            .sorted { $0.stepNumber < $1.stepNumber }
            .first { !completedLessonIDs.contains($0.rawValue) }
    }

    public var summaryLabel: String {
        if isComplete {
            return "\(preferredCorner.displayName) · Complete"
        }
        return "\(preferredCorner.displayName) · \(completedCount)/\(CornerLockStrategyLesson.allCases.count)"
    }
}

public enum CornerLockStrategyGuideError: Error, Equatable, Sendable {
    case corruptedData
    case saveFailed
    case invalidLessonID

    public var userFacingMessage: String {
        switch self {
        case .corruptedData:
            return "Strategy guide progress could not be loaded."
        case .saveFailed:
            return "Strategy guide progress could not be saved."
        case .invalidLessonID:
            return "Strategy lesson identifier is not valid."
        }
    }
}

public protocol CornerLockStrategyGuideStore: AnyObject {
    func load() throws -> CornerLockStrategyGuideSnapshot?
    func save(_ snapshot: CornerLockStrategyGuideSnapshot) throws
    func clear()
}

public final class InMemoryCornerLockStrategyGuideStore: CornerLockStrategyGuideStore {
    private var snapshot: CornerLockStrategyGuideSnapshot?

    public init(initialSnapshot: CornerLockStrategyGuideSnapshot? = nil) {
        self.snapshot = initialSnapshot
    }

    public func load() throws -> CornerLockStrategyGuideSnapshot? {
        snapshot
    }

    public func save(_ snapshot: CornerLockStrategyGuideSnapshot) throws {
        self.snapshot = snapshot
    }

    public func clear() {
        snapshot = nil
    }
}

public final class UserDefaultsCornerLockStrategyGuideStore: CornerLockStrategyGuideStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.corner_lock_strategy_guide.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> CornerLockStrategyGuideSnapshot? {
        guard let data = userDefaults.data(forKey: key) else {
            return nil
        }
        let decoded: CornerLockStrategyGuideSnapshot
        do {
            decoded = try decoder.decode(CornerLockStrategyGuideSnapshot.self, from: data)
        } catch {
            throw CornerLockStrategyGuideError.corruptedData
        }
        let validLessonIDs = Set(CornerLockStrategyLesson.allCases.map(\.rawValue))
        guard decoded.completedLessonIDs.allSatisfy({ validLessonIDs.contains($0) }) else {
            throw CornerLockStrategyGuideError.corruptedData
        }
        return decoded
    }

    public func save(_ snapshot: CornerLockStrategyGuideSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw CornerLockStrategyGuideError.saveFailed
        }
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class CornerLockStrategyGuideController: ObservableObject {
    @Published public private(set) var snapshot: CornerLockStrategyGuideSnapshot
    @Published public private(set) var lastError: CornerLockStrategyGuideError?

    private let store: CornerLockStrategyGuideStore

    public init(store: CornerLockStrategyGuideStore = InMemoryCornerLockStrategyGuideStore()) {
        self.store = store
        do {
            self.snapshot = try store.load() ?? CornerLockStrategyGuideSnapshot()
            self.lastError = nil
        } catch let error as CornerLockStrategyGuideError {
            self.snapshot = CornerLockStrategyGuideSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = CornerLockStrategyGuideSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func setPreferredCorner(_ corner: CornerAnchorPosition) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        if snapshot.preferredCorner == corner {
            return lastError == nil
        }
        return persist(CornerLockStrategyGuideSnapshot(
            preferredCorner: corner,
            isGuideVisible: snapshot.isGuideVisible,
            completedLessonIDs: snapshot.completedLessonIDs
        ))
    }

    @discardableResult
    public func setGuideVisible(_ isVisible: Bool) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        if snapshot.isGuideVisible == isVisible {
            return lastError == nil
        }
        return persist(CornerLockStrategyGuideSnapshot(
            preferredCorner: snapshot.preferredCorner,
            isGuideVisible: isVisible,
            completedLessonIDs: snapshot.completedLessonIDs
        ))
    }

    @discardableResult
    public func markLessonCompleted(_ lesson: CornerLockStrategyLesson) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        if snapshot.completedLessonIDs.contains(lesson.rawValue) {
            return lastError == nil
        }
        var updated = snapshot.completedLessonIDs
        updated.insert(lesson.rawValue)
        return persist(CornerLockStrategyGuideSnapshot(
            preferredCorner: snapshot.preferredCorner,
            isGuideVisible: snapshot.isGuideVisible,
            completedLessonIDs: updated
        ))
    }

    @discardableResult
    public func markLessonIncomplete(_ lesson: CornerLockStrategyLesson) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        if !snapshot.completedLessonIDs.contains(lesson.rawValue) {
            return lastError == nil
        }
        var updated = snapshot.completedLessonIDs
        updated.remove(lesson.rawValue)
        return persist(CornerLockStrategyGuideSnapshot(
            preferredCorner: snapshot.preferredCorner,
            isGuideVisible: snapshot.isGuideVisible,
            completedLessonIDs: updated
        ))
    }

    @discardableResult
    public func markLessonCompletedByID(_ rawID: String) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        guard let lesson = CornerLockStrategyLesson(rawValue: rawID) else {
            lastError = .invalidLessonID
            return false
        }
        return markLessonCompleted(lesson)
    }

    public func reset() {
        store.clear()
        snapshot = CornerLockStrategyGuideSnapshot()
        lastError = nil
    }

    public func clearError() {
        lastError = nil
    }

    private func persist(_ updated: CornerLockStrategyGuideSnapshot) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        do {
            try store.save(updated)
            snapshot = updated
            lastError = nil
            return true
        } catch let error as CornerLockStrategyGuideError {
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
public struct CornerLockStrategyGuideErrorBannerView: View {
    public let error: CornerLockStrategyGuideError
    public let onDismiss: () -> Void

    public init(error: CornerLockStrategyGuideError, onDismiss: @escaping () -> Void) {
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
public struct CornerLockStrategyGuideCardView: View {
    @ObservedObject public var controller: CornerLockStrategyGuideController

    public init(controller: CornerLockStrategyGuideController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Corner Lock Guide")
                    .font(.headline)
                Spacer()
                Text(controller.snapshot.summaryLabel)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Text("Prefer \(controller.snapshot.preferredCorner.primaryDirectionLabel) and \(controller.snapshot.preferredCorner.secondaryDirectionLabel); avoid \(controller.snapshot.preferredCorner.avoidDirectionLabel).")
                .font(.footnote)
                .foregroundColor(.secondary)

            ForEach(CornerLockStrategyLesson.allCases) { lesson in
                HStack {
                    Text("\(lesson.stepNumber). \(lesson.title)")
                        .font(.subheadline)
                    Spacer()
                    Text(controller.snapshot.isCompleted(lesson) ? "Done" : "Pending")
                        .font(.caption)
                        .foregroundColor(controller.snapshot.isCompleted(lesson) ? .green : .secondary)
                }
            }

            if let error = controller.lastError {
                CornerLockStrategyGuideErrorBannerView(error: error) {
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
