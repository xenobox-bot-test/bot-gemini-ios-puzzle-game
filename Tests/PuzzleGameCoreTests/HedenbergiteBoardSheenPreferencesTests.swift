import XCTest
@testable import PuzzleGameCore

final class HedenbergiteBoardSheenPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: HedenbergiteBoardSheenPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "HedenbergiteBoardSheenPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = HedenbergiteBoardSheenPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), HedenbergiteBoardSheenSettings())

        let custom = HedenbergiteBoardSheenSettings(
            isEnabled: true,
            style: .olive,
            durationSeconds: 0.98,
            sheenRadius: 7.6,
            opacity: 0.86,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), HedenbergiteBoardSheenSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = HedenbergiteBoardSheenSettings(
            durationSeconds: .infinity,
            sheenRadius: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, HedenbergiteBoardSheenSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.sheenRadius, HedenbergiteBoardSheenSettings.minSheenRadius)
        XCTAssertEqual(extreme.sheenRadius.sign, .plus)
        XCTAssertEqual(extreme.opacity, HedenbergiteBoardSheenSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, HedenbergiteBoardSheenSettings.maxAllowedComboCount)

        let nanValues = HedenbergiteBoardSheenSettings(
            durationSeconds: .nan,
            sheenRadius: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, HedenbergiteBoardSheenSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.sheenRadius, HedenbergiteBoardSheenSettings.defaultSheenRadius)
        XCTAssertEqual(nanValues.opacity, HedenbergiteBoardSheenSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, HedenbergiteBoardSheenSettings.minAllowedComboCount)
    }

    func testResolvedSheenWhenDisabledOffOrBelowThreshold() {
        let disabled = HedenbergiteBoardSheenSettings(isEnabled: false, style: .sheen)
        XCTAssertFalse(disabled.resolvedSheen(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = HedenbergiteBoardSheenSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedSheen(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = HedenbergiteBoardSheenSettings(isEnabled: true, style: .matte, minComboCount: 4)
        let belowPlan = settings.resolvedSheen(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.sheenRadius.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedSheenAdaptsToReduceMotion() {
        let settings = HedenbergiteBoardSheenSettings(
            isEnabled: true,
            style: .olive,
            durationSeconds: 1.02,
            sheenRadius: 6.8,
            opacity: 0.84,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedSheen(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .matte)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.sheenRadius, 6.8)
    }

    func testResolvedSheenHandlesNonFiniteAndNegativeZeroScale() {
        let settings = HedenbergiteBoardSheenSettings(
            isEnabled: true,
            style: .sheen,
            durationSeconds: 0.46,
            sheenRadius: 5.0,
            opacity: 0.76,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedSheen(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.sheenRadius, 10.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedSheen(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.sheenRadius, 2.5, accuracy: 0.001)

        let nanPlan = settings.resolvedSheen(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.sheenRadius, 5.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedSheen(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.sheenRadius, 2.5, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: HedenbergiteBoardSheenPreferences.storageKey)
        XCTAssertEqual(preferences.load(), HedenbergiteBoardSheenSettings())

        let outOfRange = #"{"isEnabled":true,"style":"sheen","durationSeconds":25,"sheenRadius":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: HedenbergiteBoardSheenPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .sheen)
        XCTAssertEqual(loaded.durationSeconds, HedenbergiteBoardSheenSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.sheenRadius, HedenbergiteBoardSheenSettings.minSheenRadius)
        XCTAssertEqual(loaded.opacity, HedenbergiteBoardSheenSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, HedenbergiteBoardSheenSettings.minAllowedComboCount)
    }
}
