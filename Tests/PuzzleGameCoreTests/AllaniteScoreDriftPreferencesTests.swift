import XCTest
@testable import PuzzleGameCore

final class AllaniteScoreDriftPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: AllaniteScoreDriftPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "AllaniteScoreDriftPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = AllaniteScoreDriftPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), AllaniteScoreDriftSettings())

        let custom = AllaniteScoreDriftSettings(
            isEnabled: true,
            style: .glide,
            durationSeconds: 1.3,
            driftDistance: 10.5,
            opacity: 0.9,
            minComboCount: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), AllaniteScoreDriftSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = AllaniteScoreDriftSettings(
            durationSeconds: .infinity,
            driftDistance: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, AllaniteScoreDriftSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.driftDistance, AllaniteScoreDriftSettings.minDriftDistance)
        XCTAssertEqual(extreme.driftDistance.sign, .plus)
        XCTAssertEqual(extreme.opacity, AllaniteScoreDriftSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, AllaniteScoreDriftSettings.maxAllowedComboCount)

        let nanValues = AllaniteScoreDriftSettings(
            durationSeconds: .nan,
            driftDistance: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, AllaniteScoreDriftSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.driftDistance, AllaniteScoreDriftSettings.defaultDriftDistance)
        XCTAssertEqual(nanValues.opacity, AllaniteScoreDriftSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, AllaniteScoreDriftSettings.minAllowedComboCount)
    }

    func testResolvedDriftWhenDisabledOffOrBelowThreshold() {
        let disabled = AllaniteScoreDriftSettings(isEnabled: false, style: .drift)
        XCTAssertFalse(disabled.resolvedDrift(comboCount: 6, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = AllaniteScoreDriftSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedDrift(comboCount: 6, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = AllaniteScoreDriftSettings(isEnabled: true, style: .gentle, minComboCount: 5)
        let belowPlan = settings.resolvedDrift(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.driftDistance.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedDriftAdaptsToReduceMotion() {
        let settings = AllaniteScoreDriftSettings(
            isEnabled: true,
            style: .glide,
            durationSeconds: 1.35,
            driftDistance: 9.0,
            opacity: 0.85,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedDrift(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .gentle)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.driftDistance, 9.0)
    }

    func testResolvedDriftHandlesNonFiniteAndNegativeZeroScale() {
        let settings = AllaniteScoreDriftSettings(
            isEnabled: true,
            style: .drift,
            durationSeconds: 0.68,
            driftDistance: 8.0,
            opacity: 0.8,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedDrift(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.driftDistance, 16.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedDrift(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.driftDistance, 4.0, accuracy: 0.001)

        let nanPlan = settings.resolvedDrift(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.driftDistance, 8.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedDrift(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.driftDistance, 4.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: AllaniteScoreDriftPreferences.storageKey)
        XCTAssertEqual(preferences.load(), AllaniteScoreDriftSettings())

        let outOfRange = #"{"isEnabled":true,"style":"drift","durationSeconds":25,"driftDistance":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: AllaniteScoreDriftPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .drift)
        XCTAssertEqual(loaded.durationSeconds, AllaniteScoreDriftSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.driftDistance, AllaniteScoreDriftSettings.minDriftDistance)
        XCTAssertEqual(loaded.opacity, AllaniteScoreDriftSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, AllaniteScoreDriftSettings.minAllowedComboCount)
    }
}
