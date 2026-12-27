import Foundation

public enum TutorialOnboardingStep: String, CaseIterable, Equatable, Codable, Sendable, Identifiable {
    case swipeBasics
    case mergeMatchingTiles
    case useUndoOnce
    case claimDailyReward

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .swipeBasics:
            return "Swipe to move tiles"
        case .mergeMatchingTiles:
            return "Merge matching tiles"
        case .useUndoOnce:
            return "Try undo once"
        case .claimDailyReward:
            return "Claim daily reward"
        }
    }
}

public struct TutorialOnboardingSnapshot: Equatable, Codable, Sendable {
    public static let currentSchemaVersion = 1

    public let schemaVersion: Int
    public private(set) var completedSteps: [TutorialOnboardingStep]
    public private(set) var isSkipped: Bool

    public init(
        schemaVersion: Int = TutorialOnboardingSnapshot.currentSchemaVersion,
        completedSteps: [TutorialOnboardingStep] = [],
        isSkipped: Bool = false
    ) {
        var unique: [TutorialOnboardingStep] = []
        for step in completedSteps where !unique.contains(step) {
            unique.append(step)
        }
        self.schemaVersion = schemaVersion
        self.completedSteps = unique
        self.isSkipped = isSkipped
    }

    public var isCompleted: Bool {
        isSkipped || completedSteps.count == TutorialOnboardingStep.allCases.count
    }

    public var nextPendingStep: TutorialOnboardingStep? {
        guard !isSkipped else {
            return nil
        }
        return TutorialOnboardingStep.allCases.first(where: { !completedSteps.contains($0) })
    }

    public var progressFraction: Double {
        if isSkipped {
            return 1.0
        }
        return Double(completedSteps.count) / Double(TutorialOnboardingStep.allCases.count)
    }

    @discardableResult
    public mutating func complete(_ step: TutorialOnboardingStep) -> Bool {
        guard !isSkipped else {
            return false
        }
        guard !completedSteps.contains(step) else {
            return false
        }
        completedSteps.append(step)
        return true
    }

    public mutating func skipAll() {
        isSkipped = true
    }
}

public enum TutorialOnboardingError: Error, Equatable, Sendable {
    case stepAlreadyCompleted(TutorialOnboardingStep)
    case tutorialAlreadySkipped
    case unsupportedSchemaVersion(Int)
    case corruptedData

    public var userFacingMessage: String {
        switch self {
        case .stepAlreadyCompleted(let step):
            return "Step \"\(step.title)\" is already completed."
        case .tutorialAlreadySkipped:
            return "Tutorial onboarding has already been skipped."
        case .unsupportedSchemaVersion(let version):
            return "Saved onboarding progress uses an unsupported format (v\(version))."
        case .corruptedData:
            return "Saved onboarding progress could not be read."
        }
    }
}

public protocol TutorialOnboardingStore {
    func load() throws -> TutorialOnboardingSnapshot?
    func save(_ snapshot: TutorialOnboardingSnapshot) throws
    func clear()
}

public final class InMemoryTutorialOnboardingStore: TutorialOnboardingStore {
    private var stored: TutorialOnboardingSnapshot?

    public init(initialSnapshot: TutorialOnboardingSnapshot? = nil) {
        self.stored = initialSnapshot
    }

    public func load() throws -> TutorialOnboardingSnapshot? {
        stored
    }

    public func save(_ snapshot: TutorialOnboardingSnapshot) throws {
        stored = snapshot
    }

    public func clear() {
        stored = nil
    }
}

public final class UserDefaultsTutorialOnboardingStore: TutorialOnboardingStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.tutorial_onboarding.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> TutorialOnboardingSnapshot? {
        guard let data = userDefaults.data(forKey: key) else {
            return nil
        }
        let decoded: TutorialOnboardingSnapshot
        do {
            decoded = try decoder.decode(TutorialOnboardingSnapshot.self, from: data)
        } catch {
            throw TutorialOnboardingError.corruptedData
        }
        guard decoded.schemaVersion == TutorialOnboardingSnapshot.currentSchemaVersion else {
            throw TutorialOnboardingError.unsupportedSchemaVersion(decoded.schemaVersion)
        }
        return decoded
    }

    public func save(_ snapshot: TutorialOnboardingSnapshot) throws {
        let data = try encoder.encode(snapshot)
        userDefaults.set(data, forKey: key)
    }

    public func clear() {
        userDefaults.removeObject(forKey: key)
    }
}

public final class TutorialOnboardingController {
    private let store: TutorialOnboardingStore
    public private(set) var snapshot: TutorialOnboardingSnapshot
    public private(set) var lastError: TutorialOnboardingError?

    public init(store: TutorialOnboardingStore = UserDefaultsTutorialOnboardingStore()) {
        self.store = store
        do {
            self.snapshot = try store.load() ?? TutorialOnboardingSnapshot()
            self.lastError = nil
        } catch let error as TutorialOnboardingError {
            self.snapshot = TutorialOnboardingSnapshot()
            self.lastError = error
        } catch {
            self.snapshot = TutorialOnboardingSnapshot()
            self.lastError = .corruptedData
        }
    }

    @discardableResult
    public func completeStep(_ step: TutorialOnboardingStep) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        if snapshot.isSkipped {
            lastError = .tutorialAlreadySkipped
            return false
        }
        var next = snapshot
        guard next.complete(step) else {
            lastError = .stepAlreadyCompleted(step)
            return false
        }
        return persist(next)
    }

    public func skipTutorial() {
        guard lastError != .corruptedData else {
            return
        }
        var next = snapshot
        next.skipAll()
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

    public func restart() {
        store.clear()
        snapshot = TutorialOnboardingSnapshot()
        lastError = nil
    }

    @discardableResult
    private func persist(_ candidate: TutorialOnboardingSnapshot) -> Bool {
        guard lastError != .corruptedData else {
            return false
        }
        do {
            try store.save(candidate)
            snapshot = candidate
            lastError = nil
            return true
        } catch let error as TutorialOnboardingError {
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
public struct TutorialProgressCardView: View {
    public enum VisualState: Equatable, Sendable {
        case inProgress
        case skipped
        case completed
    }

    public let snapshot: TutorialOnboardingSnapshot
    public let onSkip: (() -> Void)?

    public init(
        snapshot: TutorialOnboardingSnapshot,
        onSkip: (() -> Void)? = nil
    ) {
        self.snapshot = snapshot
        self.onSkip = onSkip
    }

    public var visualState: VisualState {
        if snapshot.isSkipped {
            return .skipped
        }
        if snapshot.isCompleted {
            return .completed
        }
        return .inProgress
    }

    public var progressText: String {
        if snapshot.isSkipped {
            return "Skipped"
        }
        return "\(snapshot.completedSteps.count)/\(TutorialOnboardingStep.allCases.count) done"
    }

    public var accessibilitySummary: String {
        if snapshot.isSkipped {
            return "Getting started tutorial skipped"
        }
        if let next = snapshot.nextPendingStep {
            return "Getting started tutorial, \(progressText), next step: \(next.title)"
        }
        return "Getting started tutorial completed, \(progressText)"
    }

    public var accessibilityHint: String {
        switch visualState {
        case .inProgress:
            return "Complete the next step or use Skip to dismiss onboarding"
        case .skipped:
            return "Onboarding was skipped"
        case .completed:
            return "All onboarding steps are complete"
        }
    }

    public var body: some View {
        let backgroundColor: Color
        switch visualState {
        case .completed:
            backgroundColor = Color.green.opacity(0.08)
        case .skipped:
            backgroundColor = Color.orange.opacity(0.08)
        case .inProgress:
            backgroundColor = Color.secondary.opacity(0.08)
        }
        return HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("Getting Started · \(progressText)")
                    .font(.subheadline.weight(.bold))
                    .foregroundColor(.primary)
                if let next = snapshot.nextPendingStep {
                    Text("Next: \(next.title)")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }
            Spacer()
            if !snapshot.isCompleted, let onSkip {
                Button("Skip", action: onSkip)
                    .font(.caption.weight(.semibold))
                    .buttonStyle(PlainButtonStyle())
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Color.secondary.opacity(0.14))
                    .clipShape(Capsule())
                    .accessibilityLabel("Skip tutorial onboarding")
            }
        }
        .padding(12)
        .background(backgroundColor)
        .cornerRadius(12)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(accessibilitySummary)
        .accessibilityHint(accessibilityHint)
    }
}

@available(macOS 11.0, iOS 14.0, *)
public struct TutorialOnboardingErrorBannerView: View {
    public let error: TutorialOnboardingError
    public let onRestart: (() -> Void)?

    public init(error: TutorialOnboardingError, onRestart: (() -> Void)? = nil) {
        self.error = error
        self.onRestart = onRestart
    }

    public var accessibilitySummary: String {
        "Tutorial onboarding error: \(error.userFacingMessage)"
    }

    public var accessibilityHint: String {
        "Restart to reset tutorial onboarding progress"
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
            if let onRestart {
                Button("Restart", action: onRestart)
                    .font(.caption.weight(.semibold))
                    .buttonStyle(PlainButtonStyle())
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Color.orange.opacity(0.18))
                    .foregroundColor(.orange)
                    .clipShape(Capsule())
                    .accessibilityLabel("Restart tutorial onboarding")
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
