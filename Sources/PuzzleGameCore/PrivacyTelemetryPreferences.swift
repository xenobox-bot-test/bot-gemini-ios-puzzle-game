import Foundation

public enum AnalyticsConsentLevel: String, Codable, CaseIterable, Equatable, Hashable, Sendable, Identifiable {
    case off
    case essentialOnly
    case full

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .off:
            return "Off"
        case .essentialOnly:
            return "Essential Only"
        case .full:
            return "Full Analytics"
        }
    }

    public var allowsGameplayMetrics: Bool {
        self == .full
    }

    public var allowsDiagnostics: Bool {
        self != .off
    }
}

public enum TelemetryEventCategory: String, Codable, CaseIterable, Equatable, Hashable, Sendable {
    case crash
    case gameplay
    case diagnostic
    case leaderboard
    case advertising
}

public struct PrivacyTelemetryPreferencesSnapshot: Codable, Equatable, Sendable {
    public let analyticsLevel: AnalyticsConsentLevel
    public let shareCrashReports: Bool
    public let allowPersonalizedAds: Bool
    public let shareAnonymousLeaderboardMetrics: Bool
    public let acceptedPolicyVersion: Int

    public init(
        analyticsLevel: AnalyticsConsentLevel = .essentialOnly,
        shareCrashReports: Bool = true,
        allowPersonalizedAds: Bool = false,
        shareAnonymousLeaderboardMetrics: Bool = false,
        acceptedPolicyVersion: Int = 0
    ) {
        self.analyticsLevel = analyticsLevel
        self.shareCrashReports = shareCrashReports
        self.allowPersonalizedAds = allowPersonalizedAds
        self.shareAnonymousLeaderboardMetrics = shareAnonymousLeaderboardMetrics
        self.acceptedPolicyVersion = max(0, acceptedPolicyVersion)
    }

    private enum CodingKeys: String, CodingKey {
        case analyticsLevel
        case shareCrashReports
        case allowPersonalizedAds
        case shareAnonymousLeaderboardMetrics
        case acceptedPolicyVersion
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let decodedVersion = try container.decode(Int.self, forKey: .acceptedPolicyVersion)
        guard decodedVersion >= 0 else {
            throw DecodingError.dataCorruptedError(
                forKey: .acceptedPolicyVersion,
                in: container,
                debugDescription: "acceptedPolicyVersion must be non-negative"
            )
        }
        self.analyticsLevel = try container.decode(AnalyticsConsentLevel.self, forKey: .analyticsLevel)
        self.shareCrashReports = try container.decode(Bool.self, forKey: .shareCrashReports)
        self.allowPersonalizedAds = try container.decode(Bool.self, forKey: .allowPersonalizedAds)
        self.shareAnonymousLeaderboardMetrics = try container.decode(Bool.self, forKey: .shareAnonymousLeaderboardMetrics)
        self.acceptedPolicyVersion = decodedVersion
    }

    public static let `default` = PrivacyTelemetryPreferencesSnapshot()

    public var effectiveTelemetryEnabled: Bool {
        analyticsLevel != .off || shareCrashReports
    }

    public func needsPolicyReconsent(currentPolicyVersion: Int) -> Bool {
        guard currentPolicyVersion > 0 else {
            return false
        }
        return acceptedPolicyVersion < currentPolicyVersion
    }

    public func canRecordEvent(category: TelemetryEventCategory) -> Bool {
        switch category {
        case .crash:
            return shareCrashReports
        case .gameplay:
            return analyticsLevel.allowsGameplayMetrics
        case .diagnostic:
            return analyticsLevel.allowsDiagnostics
        case .leaderboard:
            return shareAnonymousLeaderboardMetrics && analyticsLevel != .off
        case .advertising:
            return allowPersonalizedAds
        }
    }
}

public enum PrivacyTelemetryPreferencesError: Error, Equatable, Sendable {
    case corruptedData
    case invalidPolicyVersion(Int)
    case persistenceFailure(String)

    public var userMessage: String {
        switch self {
        case .corruptedData:
            return "Saved privacy preferences could not be read. Reset to defaults to continue."
        case .invalidPolicyVersion(let version):
            return "Policy version \(version) is invalid. Version must be positive."
        case .persistenceFailure(let detail):
            return "Could not save privacy preferences: \(detail)"
        }
    }
}

public protocol PrivacyTelemetryPreferencesStore: AnyObject {
    func load() throws -> PrivacyTelemetryPreferencesSnapshot?
    func save(_ snapshot: PrivacyTelemetryPreferencesSnapshot) throws
    func clear() throws
}

public final class InMemoryPrivacyTelemetryPreferencesStore: PrivacyTelemetryPreferencesStore {
    public var storedSnapshot: PrivacyTelemetryPreferencesSnapshot?
    public var loadError: PrivacyTelemetryPreferencesError?
    public var saveError: PrivacyTelemetryPreferencesError?
    public var clearError: PrivacyTelemetryPreferencesError?
    public private(set) var saveCallCount: Int = 0

    public init(initial: PrivacyTelemetryPreferencesSnapshot? = nil) {
        self.storedSnapshot = initial
    }

    public func load() throws -> PrivacyTelemetryPreferencesSnapshot? {
        if let loadError {
            throw loadError
        }
        return storedSnapshot
    }

    public func save(_ snapshot: PrivacyTelemetryPreferencesSnapshot) throws {
        if let saveError {
            throw saveError
        }
        saveCallCount += 1
        storedSnapshot = snapshot
    }

    public func clear() throws {
        if let clearError {
            throw clearError
        }
        storedSnapshot = nil
    }
}

public final class UserDefaultsPrivacyTelemetryPreferencesStore: PrivacyTelemetryPreferencesStore {
    private let userDefaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        key: String = "puzzle_game.privacy_telemetry_preferences.v1"
    ) {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> PrivacyTelemetryPreferencesSnapshot? {
        guard let data = userDefaults.data(forKey: key) else {
            return nil
        }
        do {
            return try decoder.decode(PrivacyTelemetryPreferencesSnapshot.self, from: data)
        } catch {
            throw PrivacyTelemetryPreferencesError.corruptedData
        }
    }

    public func save(_ snapshot: PrivacyTelemetryPreferencesSnapshot) throws {
        do {
            let data = try encoder.encode(snapshot)
            userDefaults.set(data, forKey: key)
        } catch {
            throw PrivacyTelemetryPreferencesError.persistenceFailure(error.localizedDescription)
        }
    }

    public func clear() throws {
        userDefaults.removeObject(forKey: key)
    }
}

@MainActor
public final class PrivacyTelemetryPreferencesController: ObservableObject {
    @Published public private(set) var snapshot: PrivacyTelemetryPreferencesSnapshot
    @Published public private(set) var error: PrivacyTelemetryPreferencesError?
    @Published public private(set) var isCorrupted: Bool = false

    private let store: PrivacyTelemetryPreferencesStore

    public init(store: PrivacyTelemetryPreferencesStore) {
        self.store = store
        do {
            self.snapshot = try store.load() ?? .default
        } catch let prefError as PrivacyTelemetryPreferencesError {
            self.snapshot = .default
            self.error = prefError
            if prefError == .corruptedData {
                self.isCorrupted = true
            }
        } catch {
            self.snapshot = .default
            self.error = .persistenceFailure(error.localizedDescription)
        }
    }

    @discardableResult
    public func setAnalyticsLevel(_ level: AnalyticsConsentLevel) -> Bool {
        update(
            PrivacyTelemetryPreferencesSnapshot(
                analyticsLevel: level,
                shareCrashReports: snapshot.shareCrashReports,
                allowPersonalizedAds: snapshot.allowPersonalizedAds,
                shareAnonymousLeaderboardMetrics: snapshot.shareAnonymousLeaderboardMetrics,
                acceptedPolicyVersion: snapshot.acceptedPolicyVersion
            )
        )
    }

    @discardableResult
    public func setShareCrashReports(_ enabled: Bool) -> Bool {
        update(
            PrivacyTelemetryPreferencesSnapshot(
                analyticsLevel: snapshot.analyticsLevel,
                shareCrashReports: enabled,
                allowPersonalizedAds: snapshot.allowPersonalizedAds,
                shareAnonymousLeaderboardMetrics: snapshot.shareAnonymousLeaderboardMetrics,
                acceptedPolicyVersion: snapshot.acceptedPolicyVersion
            )
        )
    }

    @discardableResult
    public func setAllowPersonalizedAds(_ enabled: Bool) -> Bool {
        update(
            PrivacyTelemetryPreferencesSnapshot(
                analyticsLevel: snapshot.analyticsLevel,
                shareCrashReports: snapshot.shareCrashReports,
                allowPersonalizedAds: enabled,
                shareAnonymousLeaderboardMetrics: snapshot.shareAnonymousLeaderboardMetrics,
                acceptedPolicyVersion: snapshot.acceptedPolicyVersion
            )
        )
    }

    @discardableResult
    public func setShareAnonymousLeaderboardMetrics(_ enabled: Bool) -> Bool {
        update(
            PrivacyTelemetryPreferencesSnapshot(
                analyticsLevel: snapshot.analyticsLevel,
                shareCrashReports: snapshot.shareCrashReports,
                allowPersonalizedAds: snapshot.allowPersonalizedAds,
                shareAnonymousLeaderboardMetrics: enabled,
                acceptedPolicyVersion: snapshot.acceptedPolicyVersion
            )
        )
    }

    @discardableResult
    public func acceptPolicy(version: Int) -> Bool {
        if isCorrupted {
            error = .corruptedData
            return false
        }
        guard version > 0 else {
            error = .invalidPolicyVersion(version)
            return false
        }
        return update(
            PrivacyTelemetryPreferencesSnapshot(
                analyticsLevel: snapshot.analyticsLevel,
                shareCrashReports: snapshot.shareCrashReports,
                allowPersonalizedAds: snapshot.allowPersonalizedAds,
                shareAnonymousLeaderboardMetrics: snapshot.shareAnonymousLeaderboardMetrics,
                acceptedPolicyVersion: max(snapshot.acceptedPolicyVersion, version)
            )
        )
    }

    @discardableResult
    public func optOutAll() -> Bool {
        update(
            PrivacyTelemetryPreferencesSnapshot(
                analyticsLevel: .off,
                shareCrashReports: false,
                allowPersonalizedAds: false,
                shareAnonymousLeaderboardMetrics: false,
                acceptedPolicyVersion: snapshot.acceptedPolicyVersion
            )
        )
    }

    @discardableResult
    public func reset() -> Bool {
        do {
            try store.clear()
            snapshot = .default
            error = nil
            isCorrupted = false
            return true
        } catch let prefError as PrivacyTelemetryPreferencesError {
            error = prefError
            return false
        } catch {
            self.error = .persistenceFailure(error.localizedDescription)
            return false
        }
    }

    private func update(_ next: PrivacyTelemetryPreferencesSnapshot) -> Bool {
        if isCorrupted {
            error = .corruptedData
            return false
        }
        guard next != snapshot else {
            return true
        }
        do {
            try store.save(next)
            snapshot = next
            error = nil
            return true
        } catch let prefError as PrivacyTelemetryPreferencesError {
            error = prefError
            return false
        } catch {
            self.error = .persistenceFailure(error.localizedDescription)
            return false
        }
    }
}

#if canImport(SwiftUI)
import SwiftUI

public struct PrivacyTelemetryPreferencesErrorBannerView: View {
    public let error: PrivacyTelemetryPreferencesError
    public let onReset: () -> Void

    public init(error: PrivacyTelemetryPreferencesError, onReset: @escaping () -> Void) {
        self.error = error
        self.onReset = onReset
    }

    public var body: some View {
        HStack(spacing: 12) {
            Text(error.userMessage)
                .font(.footnote)
            Spacer()
            Button("Reset", action: onReset)
                .font(.footnote.weight(.semibold))
        }
        .padding(10)
    }
}

public struct PrivacyTelemetryPreferencesCardView: View {
    @ObservedObject private var controller: PrivacyTelemetryPreferencesController

    public init(controller: PrivacyTelemetryPreferencesController) {
        self.controller = controller
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let error = controller.error {
                PrivacyTelemetryPreferencesErrorBannerView(error: error) {
                    _ = controller.reset()
                }
            }
            Picker(
                "Analytics",
                selection: Binding(
                    get: { controller.snapshot.analyticsLevel },
                    set: { _ = controller.setAnalyticsLevel($0) }
                )
            ) {
                ForEach(AnalyticsConsentLevel.allCases) { level in
                    Text(level.displayName).tag(level)
                }
            }
            Toggle(
                "Share Crash Reports",
                isOn: Binding(
                    get: { controller.snapshot.shareCrashReports },
                    set: { _ = controller.setShareCrashReports($0) }
                )
            )
            Toggle(
                "Anonymous Leaderboard Metrics",
                isOn: Binding(
                    get: { controller.snapshot.shareAnonymousLeaderboardMetrics },
                    set: { _ = controller.setShareAnonymousLeaderboardMetrics($0) }
                )
            )
            Toggle(
                "Personalized Ads",
                isOn: Binding(
                    get: { controller.snapshot.allowPersonalizedAds },
                    set: { _ = controller.setAllowPersonalizedAds($0) }
                )
            )
            Button("Opt Out All") {
                _ = controller.optOutAll()
            }
        }
    }
}
#endif
