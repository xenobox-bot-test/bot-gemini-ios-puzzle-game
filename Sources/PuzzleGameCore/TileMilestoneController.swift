import Foundation

public struct TileMilestoneUnlockNotice: Equatable, Identifiable, Sendable {
    public let milestone: TileMilestoneID
    public let reachedAt: Date
    public let bestScoreAtReach: Int
    public let boardSize: BoardSizeOption

    public var id: Int {
        milestone.rawValue
    }

    public var title: String {
        "Milestone Reached: \(milestone.displayTitle)"
    }

    public var message: String {
        "\(milestone.subtitle) · Score \(bestScoreAtReach) (\(boardSize.label))"
    }

    public var accessibilityLabel: String {
        "\(title). Score \(bestScoreAtReach) on \(boardSize.label) board"
    }

    public init(
        milestone: TileMilestoneID,
        reachedAt: Date,
        bestScoreAtReach: Int,
        boardSize: BoardSizeOption
    ) {
        self.milestone = milestone
        self.reachedAt = reachedAt
        self.bestScoreAtReach = max(0, bestScoreAtReach)
        self.boardSize = boardSize
    }
}

public final class TileMilestoneController {
    private let store: TileMilestoneStore
    private var hasCorruptedStore: Bool = false
    public private(set) var tracker: TileMilestoneTracker
    public private(set) var latestUnlockNotice: TileMilestoneUnlockNotice?
    public private(set) var lastStoreError: TileMilestoneStoreError?

    public var snapshot: TileMilestoneSnapshot {
        tracker.snapshot
    }

    public init(store: TileMilestoneStore = UserDefaultsTileMilestoneStore()) {
        self.store = store
        do {
            if let loaded = try store.load() {
                self.tracker = TileMilestoneTracker(snapshot: loaded)
            } else {
                self.tracker = TileMilestoneTracker()
            }
            self.lastStoreError = nil
        } catch let storeError as TileMilestoneStoreError {
            self.tracker = TileMilestoneTracker()
            self.lastStoreError = storeError
            self.hasCorruptedStore = (storeError == .corruptedData)
        } catch {
            self.tracker = TileMilestoneTracker()
            self.lastStoreError = .corruptedData
            self.hasCorruptedStore = true
        }
    }

    @discardableResult
    public func evaluate(
        board: GameBoard,
        boardSize: BoardSizeOption,
        now: Date = Date()
    ) -> [TileMilestoneID] {
        guard !hasCorruptedStore else {
            return []
        }
        let before = tracker.snapshot
        var nextTracker = tracker
        let newlyReached = nextTracker.evaluate(board: board, boardSize: boardSize, now: now)
        if nextTracker.snapshot != before {
            do {
                try store.save(nextTracker.snapshot)
                tracker = nextTracker
                lastStoreError = nil
            } catch let storeError as TileMilestoneStoreError {
                lastStoreError = storeError
                return []
            } catch {
                lastStoreError = .corruptedData
                return []
            }
        }
        if let highestNew = newlyReached.max(), let record = tracker.snapshot.records[highestNew] {
            latestUnlockNotice = TileMilestoneUnlockNotice(
                milestone: highestNew,
                reachedAt: record.reachedAt,
                bestScoreAtReach: record.bestScoreAtReach,
                boardSize: record.boardSize
            )
        }
        return newlyReached
    }

    public func dismissUnlockNotice() {
        latestUnlockNotice = nil
    }

    public func resetAll() {
        store.clear()
        tracker = TileMilestoneTracker()
        latestUnlockNotice = nil
        lastStoreError = nil
        hasCorruptedStore = false
    }
}

#if canImport(SwiftUI)
import SwiftUI

@available(macOS 11.0, iOS 14.0, *)
public struct TileMilestoneUnlockBannerView: View {
    public let notice: TileMilestoneUnlockNotice
    public let onDismiss: (() -> Void)?

    public init(
        notice: TileMilestoneUnlockNotice,
        onDismiss: (() -> Void)? = nil
    ) {
        self.notice = notice
        self.onDismiss = onDismiss
    }

    public var dismissButtonAccessibilityLabel: String {
        "Dismiss \(notice.milestone.displayTitle) milestone banner"
    }

    public var accessibilityHint: String {
        onDismiss != nil
            ? "Double-tap Dismiss to close this milestone banner"
            : "New tile milestone unlocked"
    }

    public var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "flag.checkered")
                .font(.subheadline.weight(.bold))
                .foregroundColor(.green)
                .padding(7)
                .background(Color.green.opacity(0.16))
                .clipShape(Circle())
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(notice.title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(.primary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                Text(notice.message)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .lineLimit(2)
                    .minimumScaleFactor(0.85)
            }
            Spacer(minLength: 4)
            if let onDismiss {
                Button(action: onDismiss) {
                    Image(systemName: "xmark")
                        .font(.caption.weight(.bold))
                        .foregroundColor(.secondary)
                        .padding(6)
                        .background(Color.secondary.opacity(0.14))
                        .clipShape(Circle())
                }
                .buttonStyle(PlainButtonStyle())
                .accessibilityLabel(dismissButtonAccessibilityLabel)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(Color.green.opacity(0.10))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .strokeBorder(Color.green.opacity(0.45), lineWidth: 1.5)
        )
        .cornerRadius(12)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text(notice.accessibilityLabel))
        .accessibilityHint(Text(accessibilityHint))
    }
}

@available(macOS 11.0, iOS 14.0, *)
public struct TileMilestoneStoreErrorBannerView: View {
    public let error: TileMilestoneStoreError
    public let onReset: (() -> Void)?

    public init(
        error: TileMilestoneStoreError,
        onReset: (() -> Void)? = nil
    ) {
        self.error = error
        self.onReset = onReset
    }

    public var accessibilityLabel: String {
        "Tile milestone storage error. \(error.userFacingMessage)"
    }

    public var accessibilityHint: String {
        "Reset to restore saved tile milestones"
    }

    public var resetButtonTitle: String {
        "Reset"
    }

    public var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.subheadline.weight(.bold))
                .foregroundColor(.orange)
                .padding(7)
                .background(Color.orange.opacity(0.16))
                .clipShape(Circle())
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text("Milestone Data Issue")
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(.primary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                Text(error.userFacingMessage)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .lineLimit(2)
                    .minimumScaleFactor(0.85)
            }
            Spacer(minLength: 4)
            if let onReset {
                Button(action: onReset) {
                    Text(resetButtonTitle)
                        .font(.caption.weight(.semibold))
                        .lineLimit(1)
                }
                .buttonStyle(PlainButtonStyle())
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Color.orange.opacity(0.18))
                .foregroundColor(.orange)
                .clipShape(Capsule())
                .accessibilityLabel("Reset saved tile milestones")
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(Color.orange.opacity(0.10))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .strokeBorder(Color.orange.opacity(0.45), lineWidth: 1.5)
        )
        .cornerRadius(12)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text(accessibilityLabel))
        .accessibilityHint(Text(accessibilityHint))
    }
}
#endif
