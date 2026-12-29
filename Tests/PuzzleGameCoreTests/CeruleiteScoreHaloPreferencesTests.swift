import XCTest
@testable import PuzzleGameCore

final class CeruleiteScoreHaloPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: CeruleiteScoreHaloPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "CeruleiteScoreHaloPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = CeruleiteScoreHaloPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), CeruleiteScoreHaloSettings())

        let custom = CeruleiteScoreHaloSettings(
            isEnabled: true,
            style: .sky,
            durationSeconds: 1.48,
            haloRadius: 9.4,
            opacity: 0.96,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), CeruleiteScoreHaloSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = CeruleiteScoreHaloSettings(
            durationSeconds: .infinity,
            haloRadius: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, CeruleiteScoreHaloSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.haloRadius, CeruleiteScoreHaloSettings.minHaloRadius)
        XCTAssertEqual(extreme.haloRadius.sign, .plus)
        XCTAssertEqual(extreme.opacity, CeruleiteScoreHaloSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, CeruleiteScoreHaloSettings.maxAllowedComboCount)

        let nanValues = CeruleiteScoreHaloSettings(
            durationSeconds: .nan,
            haloRadius: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, CeruleiteScoreHaloSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.haloRadius, CeruleiteScoreHaloSettings.defaultHaloRadius)
        XCTAssertEqual(nanValues.opacity, CeruleiteScoreHaloSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, CeruleiteScoreHaloSettings.minAllowedComboCount)
    }

    func testResolvedHaloWhenDisabledOffOrBelowThreshold() {
        let disabled = CeruleiteScoreHaloSettings(isEnabled: false, style: .halo)
        XCTAssertFalse(disabled.resolvedHalo(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = CeruleiteScoreHaloSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedHalo(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = CeruleiteScoreHaloSettings(isEnabled: true, style: .quiet, minComboCount: 4)
        let belowPlan = settings.resolvedHalo(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.haloRadius.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedHaloAdaptsToReduceMotion() {
        let settings = CeruleiteScoreHaloSettings(
            isEnabled: true,
            style: .sky,
            durationSeconds: 1.5,
            haloRadius: 8.6,
            opacity: 0.94,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedHalo(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .quiet)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.haloRadius, 8.6)
    }

    func testResolvedHaloHandlesNonFiniteAndNegativeZeroScale() {
        let settings = CeruleiteScoreHaloSettings(
            isEnabled: true,
            style: .halo,
            durationSeconds: 0.63,
            haloRadius: 6.6,
            opacity: 0.92,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedHalo(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.haloRadius, 13.2, accuracy: 0.001)

        let negInfPlan = settings.resolvedHalo(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.haloRadius, 3.3, accuracy: 0.001)

        let nanPlan = settings.resolvedHalo(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.haloRadius, 6.6, accuracy: 0.001)

        let negZeroPlan = settings.resolvedHalo(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.haloRadius, 3.3, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: CeruleiteScoreHaloPreferences.storageKey)
        XCTAssertEqual(preferences.load(), CeruleiteScoreHaloSettings())

        let outOfRange = #"{"isEnabled":true,"style":"halo","durationSeconds":25,"haloRadius":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: CeruleiteScoreHaloPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .halo)
        XCTAssertEqual(loaded.durationSeconds, CeruleiteScoreHaloSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.haloRadius, CeruleiteScoreHaloSettings.minHaloRadius)
        XCTAssertEqual(loaded.opacity, CeruleiteScoreHaloSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, CeruleiteScoreHaloSettings.minAllowedComboCount)
    }
}
