import XCTest
@testable import PuzzleGameCore

final class AnkeriteTileDriftPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: AnkeriteTileDriftPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "AnkeriteTileDriftPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = AnkeriteTileDriftPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), AnkeriteTileDriftSettings())

        let custom = AnkeriteTileDriftSettings(
            isEnabled: true,
            style: .glide,
            durationSeconds: 1.2,
            driftDistance: 10.5,
            opacity: 0.9,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), AnkeriteTileDriftSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = AnkeriteTileDriftSettings(
            durationSeconds: .infinity,
            driftDistance: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, AnkeriteTileDriftSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.driftDistance, AnkeriteTileDriftSettings.minDriftDistance)
        XCTAssertEqual(extreme.driftDistance.sign, .plus)
        XCTAssertEqual(extreme.opacity, AnkeriteTileDriftSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, AnkeriteTileDriftSettings.maxAllowedComboCount)

        let nanValues = AnkeriteTileDriftSettings(
            durationSeconds: .nan,
            driftDistance: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, AnkeriteTileDriftSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.driftDistance, AnkeriteTileDriftSettings.defaultDriftDistance)
        XCTAssertEqual(nanValues.opacity, AnkeriteTileDriftSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, AnkeriteTileDriftSettings.minAllowedComboCount)
    }

    func testResolvedDriftWhenDisabledOffOrBelowThreshold() {
        let disabled = AnkeriteTileDriftSettings(isEnabled: false, style: .drift)
        XCTAssertFalse(disabled.resolvedDrift(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = AnkeriteTileDriftSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedDrift(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = AnkeriteTileDriftSettings(isEnabled: true, style: .gentle, minComboCount: 4)
        let belowPlan = settings.resolvedDrift(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.driftDistance.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedDriftAdaptsToReduceMotion() {
        let settings = AnkeriteTileDriftSettings(
            isEnabled: true,
            style: .glide,
            durationSeconds: 1.25,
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
        let settings = AnkeriteTileDriftSettings(
            isEnabled: true,
            style: .drift,
            durationSeconds: 0.6,
            driftDistance: 8.0,
            opacity: 0.82,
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
        defaults.set(Data("corrupt".utf8), forKey: AnkeriteTileDriftPreferences.storageKey)
        XCTAssertEqual(preferences.load(), AnkeriteTileDriftSettings())

        let outOfRange = #"{"isEnabled":true,"style":"drift","durationSeconds":25,"driftDistance":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: AnkeriteTileDriftPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .drift)
        XCTAssertEqual(loaded.durationSeconds, AnkeriteTileDriftSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.driftDistance, AnkeriteTileDriftSettings.minDriftDistance)
        XCTAssertEqual(loaded.opacity, AnkeriteTileDriftSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, AnkeriteTileDriftSettings.minAllowedComboCount)
    }
}
