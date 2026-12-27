import XCTest
@testable import PuzzleGameCore

final class PrivacyTelemetryPreferencesTests: XCTestCase {
    @MainActor
    func testDefaultsNoOpSaveAndOptOutAll() {
        let store = InMemoryPrivacyTelemetryPreferencesStore()
        let controller = PrivacyTelemetryPreferencesController(store: store)

        XCTAssertEqual(controller.snapshot, .default)
        XCTAssertEqual(controller.snapshot.analyticsLevel, .essentialOnly)
        XCTAssertTrue(controller.snapshot.shareCrashReports)
        XCTAssertFalse(controller.snapshot.allowPersonalizedAds)
        XCTAssertFalse(controller.snapshot.shareAnonymousLeaderboardMetrics)
        XCTAssertEqual(controller.snapshot.acceptedPolicyVersion, 0)
        XCTAssertTrue(controller.snapshot.effectiveTelemetryEnabled)

        XCTAssertTrue(controller.setAnalyticsLevel(.essentialOnly))
        XCTAssertEqual(store.saveCallCount, 0)

        XCTAssertTrue(controller.setAnalyticsLevel(.full))
        XCTAssertEqual(store.saveCallCount, 1)
        XCTAssertTrue(controller.setAnalyticsLevel(.full))
        XCTAssertEqual(store.saveCallCount, 1)

        XCTAssertTrue(controller.optOutAll())
        XCTAssertEqual(controller.snapshot.analyticsLevel, .off)
        XCTAssertFalse(controller.snapshot.shareCrashReports)
        XCTAssertFalse(controller.snapshot.allowPersonalizedAds)
        XCTAssertFalse(controller.snapshot.shareAnonymousLeaderboardMetrics)
        XCTAssertFalse(controller.snapshot.effectiveTelemetryEnabled)
    }

    func testCanRecordEventAndPolicyReconsentLogic() {
        let essential = PrivacyTelemetryPreferencesSnapshot(
            analyticsLevel: .essentialOnly,
            shareCrashReports: true,
            allowPersonalizedAds: false,
            shareAnonymousLeaderboardMetrics: true,
            acceptedPolicyVersion: 2
        )
        XCTAssertTrue(essential.canRecordEvent(category: .crash))
        XCTAssertTrue(essential.canRecordEvent(category: .diagnostic))
        XCTAssertFalse(essential.canRecordEvent(category: .gameplay))
        XCTAssertTrue(essential.canRecordEvent(category: .leaderboard))
        XCTAssertFalse(essential.canRecordEvent(category: .advertising))
        XCTAssertFalse(essential.needsPolicyReconsent(currentPolicyVersion: 0))
        XCTAssertFalse(essential.needsPolicyReconsent(currentPolicyVersion: 2))
        XCTAssertTrue(essential.needsPolicyReconsent(currentPolicyVersion: 3))

        let analyticsOff = PrivacyTelemetryPreferencesSnapshot(
            analyticsLevel: .off,
            shareCrashReports: false,
            allowPersonalizedAds: true,
            shareAnonymousLeaderboardMetrics: true,
            acceptedPolicyVersion: 1
        )
        XCTAssertFalse(analyticsOff.canRecordEvent(category: .crash))
        XCTAssertFalse(analyticsOff.canRecordEvent(category: .diagnostic))
        XCTAssertFalse(analyticsOff.canRecordEvent(category: .leaderboard))
        XCTAssertTrue(analyticsOff.canRecordEvent(category: .advertising))
    }

    @MainActor
    func testAcceptPolicyValidationAndPersistenceFailure() {
        let store = InMemoryPrivacyTelemetryPreferencesStore()
        let controller = PrivacyTelemetryPreferencesController(store: store)

        XCTAssertFalse(controller.acceptPolicy(version: 0))
        XCTAssertEqual(controller.error, .invalidPolicyVersion(0))
        XCTAssertFalse(controller.acceptPolicy(version: -3))
        XCTAssertEqual(controller.error, .invalidPolicyVersion(-3))

        XCTAssertTrue(controller.acceptPolicy(version: 2))
        XCTAssertEqual(controller.snapshot.acceptedPolicyVersion, 2)
        XCTAssertNil(controller.error)

        XCTAssertTrue(controller.acceptPolicy(version: 1))
        XCTAssertEqual(controller.snapshot.acceptedPolicyVersion, 2)

        store.saveError = .persistenceFailure("storage unavailable")
        XCTAssertFalse(controller.setShareCrashReports(false))
        XCTAssertTrue(controller.snapshot.shareCrashReports)
        XCTAssertEqual(controller.error, .persistenceFailure("storage unavailable"))
    }

    @MainActor
    func testUserDefaultsRoundTripAndCorruptionRecovery() {
        let suiteName = "PrivacyTelemetryPreferencesTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite")
            return
        }
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "test.privacy_telemetry_preferences"
        let store = UserDefaultsPrivacyTelemetryPreferencesStore(userDefaults: defaults, key: key)
        let controller = PrivacyTelemetryPreferencesController(store: store)

        XCTAssertTrue(controller.setAnalyticsLevel(.full))
        XCTAssertTrue(controller.setShareAnonymousLeaderboardMetrics(true))
        XCTAssertTrue(controller.acceptPolicy(version: 4))

        let reloaded = PrivacyTelemetryPreferencesController(store: store)
        XCTAssertEqual(reloaded.snapshot.analyticsLevel, .full)
        XCTAssertTrue(reloaded.snapshot.shareAnonymousLeaderboardMetrics)
        XCTAssertEqual(reloaded.snapshot.acceptedPolicyVersion, 4)

        defaults.set(Data("corrupt".utf8), forKey: key)
        let corrupted = PrivacyTelemetryPreferencesController(store: store)
        XCTAssertTrue(corrupted.isCorrupted)
        XCTAssertEqual(corrupted.error, .corruptedData)
        XCTAssertFalse(corrupted.setAnalyticsLevel(.off))
        XCTAssertFalse(corrupted.acceptPolicy(version: 5))

        XCTAssertTrue(corrupted.reset())
        XCTAssertFalse(corrupted.isCorrupted)
        XCTAssertNil(corrupted.error)
        XCTAssertTrue(corrupted.setAnalyticsLevel(.off))
        XCTAssertEqual(corrupted.snapshot.analyticsLevel, .off)
    }

    @MainActor
    func testEffectiveTelemetryConsistencyAndNegativeDecodedPolicyVersionRejected() {
        let leaderboardOnlyWithAnalyticsOff = PrivacyTelemetryPreferencesSnapshot(
            analyticsLevel: .off,
            shareCrashReports: false,
            allowPersonalizedAds: true,
            shareAnonymousLeaderboardMetrics: true,
            acceptedPolicyVersion: 2
        )
        XCTAssertFalse(leaderboardOnlyWithAnalyticsOff.canRecordEvent(category: .leaderboard))
        XCTAssertFalse(leaderboardOnlyWithAnalyticsOff.effectiveTelemetryEnabled)

        let crashOnlyWithAnalyticsOff = PrivacyTelemetryPreferencesSnapshot(
            analyticsLevel: .off,
            shareCrashReports: true,
            allowPersonalizedAds: false,
            shareAnonymousLeaderboardMetrics: false,
            acceptedPolicyVersion: 2
        )
        XCTAssertTrue(crashOnlyWithAnalyticsOff.canRecordEvent(category: .crash))
        XCTAssertTrue(crashOnlyWithAnalyticsOff.effectiveTelemetryEnabled)

        let suiteName = "PrivacyTelemetryPreferencesTests.NegativeVersion.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            XCTFail("Failed to create isolated UserDefaults suite")
            return
        }
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let key = "test.privacy_telemetry_preferences.negative"
        let payload = #"{"analyticsLevel":"full","shareCrashReports":true,"allowPersonalizedAds":false,"shareAnonymousLeaderboardMetrics":false,"acceptedPolicyVersion":-5}"#
        defaults.set(Data(payload.utf8), forKey: key)

        let store = UserDefaultsPrivacyTelemetryPreferencesStore(userDefaults: defaults, key: key)
        let controller = PrivacyTelemetryPreferencesController(store: store)
        XCTAssertTrue(controller.isCorrupted)
        XCTAssertEqual(controller.error, .corruptedData)
        XCTAssertEqual(controller.snapshot, .default)
    }
}
