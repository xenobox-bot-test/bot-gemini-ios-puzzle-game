import XCTest
@testable import PuzzleGameCore

final class MolybdeniteBoardSheenPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: MolybdeniteBoardSheenPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "MolybdeniteBoardSheenPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = MolybdeniteBoardSheenPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), MolybdeniteBoardSheenSettings())

        let custom = MolybdeniteBoardSheenSettings(
            isEnabled: true,
            style: .graphite,
            durationSeconds: 1.14,
            sheenSpread: 8.6,
            opacity: 0.92,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), MolybdeniteBoardSheenSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = MolybdeniteBoardSheenSettings(
            durationSeconds: .infinity,
            sheenSpread: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, MolybdeniteBoardSheenSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.sheenSpread, MolybdeniteBoardSheenSettings.minSheenSpread)
        XCTAssertEqual(extreme.sheenSpread.sign, .plus)
        XCTAssertEqual(extreme.opacity, MolybdeniteBoardSheenSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, MolybdeniteBoardSheenSettings.maxAllowedComboCount)

        let nanValues = MolybdeniteBoardSheenSettings(
            durationSeconds: .nan,
            sheenSpread: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, MolybdeniteBoardSheenSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.sheenSpread, MolybdeniteBoardSheenSettings.defaultSheenSpread)
        XCTAssertEqual(nanValues.opacity, MolybdeniteBoardSheenSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, MolybdeniteBoardSheenSettings.minAllowedComboCount)
    }

    func testResolvedSheenWhenDisabledOffOrBelowThreshold() {
        let disabled = MolybdeniteBoardSheenSettings(isEnabled: false, style: .sheen)
        XCTAssertFalse(disabled.resolvedSheen(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = MolybdeniteBoardSheenSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedSheen(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = MolybdeniteBoardSheenSettings(isEnabled: true, style: .soft, minComboCount: 4)
        let belowPlan = settings.resolvedSheen(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.sheenSpread.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedSheenAdaptsToReduceMotion() {
        let settings = MolybdeniteBoardSheenSettings(
            isEnabled: true,
            style: .graphite,
            durationSeconds: 1.2,
            sheenSpread: 7.4,
            opacity: 0.9,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedSheen(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .soft)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.sheenSpread, 7.4)
    }

    func testResolvedSheenHandlesNonFiniteAndNegativeZeroScale() {
        let settings = MolybdeniteBoardSheenSettings(
            isEnabled: true,
            style: .sheen,
            durationSeconds: 0.52,
            sheenSpread: 5.4,
            opacity: 0.85,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedSheen(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.sheenSpread, 10.8, accuracy: 0.001)

        let negInfPlan = settings.resolvedSheen(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.sheenSpread, 2.7, accuracy: 0.001)

        let nanPlan = settings.resolvedSheen(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.sheenSpread, 5.4, accuracy: 0.001)

        let negZeroPlan = settings.resolvedSheen(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.sheenSpread, 2.7, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: MolybdeniteBoardSheenPreferences.storageKey)
        XCTAssertEqual(preferences.load(), MolybdeniteBoardSheenSettings())

        let outOfRange = #"{"isEnabled":true,"style":"sheen","durationSeconds":25,"sheenSpread":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: MolybdeniteBoardSheenPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .sheen)
        XCTAssertEqual(loaded.durationSeconds, MolybdeniteBoardSheenSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.sheenSpread, MolybdeniteBoardSheenSettings.minSheenSpread)
        XCTAssertEqual(loaded.opacity, MolybdeniteBoardSheenSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, MolybdeniteBoardSheenSettings.minAllowedComboCount)
    }
}
