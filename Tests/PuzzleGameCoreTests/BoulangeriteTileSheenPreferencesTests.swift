import XCTest
@testable import PuzzleGameCore

final class BoulangeriteTileSheenPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: BoulangeriteTileSheenPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "BoulangeriteTileSheenPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = BoulangeriteTileSheenPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), BoulangeriteTileSheenSettings())

        let custom = BoulangeriteTileSheenSettings(
            isEnabled: true,
            style: .pearl,
            durationSeconds: 1.4,
            sheenRadius: 4.5,
            opacity: 0.92,
            minComboCount: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), BoulangeriteTileSheenSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = BoulangeriteTileSheenSettings(
            durationSeconds: .infinity,
            sheenRadius: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, BoulangeriteTileSheenSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.sheenRadius, BoulangeriteTileSheenSettings.minSheenRadius)
        XCTAssertEqual(extreme.sheenRadius.sign, .plus)
        XCTAssertEqual(extreme.opacity, BoulangeriteTileSheenSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, BoulangeriteTileSheenSettings.maxAllowedComboCount)

        let nanValues = BoulangeriteTileSheenSettings(
            durationSeconds: .nan,
            sheenRadius: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, BoulangeriteTileSheenSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.sheenRadius, BoulangeriteTileSheenSettings.defaultSheenRadius)
        XCTAssertEqual(nanValues.opacity, BoulangeriteTileSheenSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, BoulangeriteTileSheenSettings.minAllowedComboCount)
    }

    func testResolvedSheenWhenDisabledOffOrBelowThreshold() {
        let disabled = BoulangeriteTileSheenSettings(isEnabled: false, style: .satin)
        XCTAssertFalse(disabled.resolvedSheen(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = BoulangeriteTileSheenSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedSheen(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = BoulangeriteTileSheenSettings(isEnabled: true, style: .matte, minComboCount: 4)
        let belowPlan = settings.resolvedSheen(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.sheenRadius.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedSheenAdaptsToReduceMotion() {
        let settings = BoulangeriteTileSheenSettings(
            isEnabled: true,
            style: .pearl,
            durationSeconds: 1.2,
            sheenRadius: 4.0,
            opacity: 0.85,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedSheen(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .matte)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.sheenRadius, 4.0)
    }

    func testResolvedSheenHandlesNonFiniteAndNegativeZeroScale() {
        let settings = BoulangeriteTileSheenSettings(
            isEnabled: true,
            style: .satin,
            durationSeconds: 0.68,
            sheenRadius: 4.0,
            opacity: 0.8,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedSheen(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.sheenRadius, 8.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedSheen(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.sheenRadius, 2.0, accuracy: 0.001)

        let nanPlan = settings.resolvedSheen(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.sheenRadius, 4.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedSheen(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.sheenRadius, 2.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: BoulangeriteTileSheenPreferences.storageKey)
        XCTAssertEqual(preferences.load(), BoulangeriteTileSheenSettings())

        let outOfRange = #"{"isEnabled":true,"style":"satin","durationSeconds":25,"sheenRadius":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: BoulangeriteTileSheenPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .satin)
        XCTAssertEqual(loaded.durationSeconds, BoulangeriteTileSheenSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.sheenRadius, BoulangeriteTileSheenSettings.minSheenRadius)
        XCTAssertEqual(loaded.opacity, BoulangeriteTileSheenSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, BoulangeriteTileSheenSettings.minAllowedComboCount)
    }
}
