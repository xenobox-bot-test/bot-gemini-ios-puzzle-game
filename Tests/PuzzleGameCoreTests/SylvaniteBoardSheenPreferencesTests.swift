import XCTest
@testable import PuzzleGameCore

final class SylvaniteBoardSheenPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: SylvaniteBoardSheenPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "SylvaniteBoardSheenPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = SylvaniteBoardSheenPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), SylvaniteBoardSheenSettings())

        let custom = SylvaniteBoardSheenSettings(
            isEnabled: true,
            style: .silver,
            durationSeconds: 1.15,
            sheenSpread: 9.0,
            opacity: 0.92,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), SylvaniteBoardSheenSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = SylvaniteBoardSheenSettings(
            durationSeconds: .infinity,
            sheenSpread: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, SylvaniteBoardSheenSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.sheenSpread, SylvaniteBoardSheenSettings.minSheenSpread)
        XCTAssertEqual(extreme.sheenSpread.sign, .plus)
        XCTAssertEqual(extreme.opacity, SylvaniteBoardSheenSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, SylvaniteBoardSheenSettings.maxAllowedComboCount)

        let nanValues = SylvaniteBoardSheenSettings(
            durationSeconds: .nan,
            sheenSpread: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, SylvaniteBoardSheenSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.sheenSpread, SylvaniteBoardSheenSettings.defaultSheenSpread)
        XCTAssertEqual(nanValues.opacity, SylvaniteBoardSheenSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, SylvaniteBoardSheenSettings.minAllowedComboCount)
    }

    func testResolvedSheenWhenDisabledOffOrBelowThreshold() {
        let disabled = SylvaniteBoardSheenSettings(isEnabled: false, style: .sheen)
        XCTAssertFalse(disabled.resolvedSheen(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = SylvaniteBoardSheenSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedSheen(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = SylvaniteBoardSheenSettings(isEnabled: true, style: .soft, minComboCount: 4)
        let belowPlan = settings.resolvedSheen(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.sheenSpread.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedSheenAdaptsToReduceMotion() {
        let settings = SylvaniteBoardSheenSettings(
            isEnabled: true,
            style: .silver,
            durationSeconds: 1.2,
            sheenSpread: 8.2,
            opacity: 0.9,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedSheen(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .soft)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.sheenSpread, 8.2)
    }

    func testResolvedSheenHandlesNonFiniteAndNegativeZeroScale() {
        let settings = SylvaniteBoardSheenSettings(
            isEnabled: true,
            style: .sheen,
            durationSeconds: 0.54,
            sheenSpread: 6.0,
            opacity: 0.85,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedSheen(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.sheenSpread, 12.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedSheen(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.sheenSpread, 3.0, accuracy: 0.001)

        let nanPlan = settings.resolvedSheen(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.sheenSpread, 6.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedSheen(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.sheenSpread, 3.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: SylvaniteBoardSheenPreferences.storageKey)
        XCTAssertEqual(preferences.load(), SylvaniteBoardSheenSettings())

        let outOfRange = #"{"isEnabled":true,"style":"sheen","durationSeconds":25,"sheenSpread":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: SylvaniteBoardSheenPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .sheen)
        XCTAssertEqual(loaded.durationSeconds, SylvaniteBoardSheenSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.sheenSpread, SylvaniteBoardSheenSettings.minSheenSpread)
        XCTAssertEqual(loaded.opacity, SylvaniteBoardSheenSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, SylvaniteBoardSheenSettings.minAllowedComboCount)
    }
}
