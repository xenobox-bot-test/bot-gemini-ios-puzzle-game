import XCTest
@testable import PuzzleGameCore

final class SillimaniteBoardSheenPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: SillimaniteBoardSheenPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "SillimaniteBoardSheenPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = SillimaniteBoardSheenPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), SillimaniteBoardSheenSettings())

        let custom = SillimaniteBoardSheenSettings(
            isEnabled: true,
            style: .gloss,
            durationSeconds: 1.5,
            sheenSpread: 36.0,
            opacity: 0.88,
            minComboCount: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), SillimaniteBoardSheenSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = SillimaniteBoardSheenSettings(
            durationSeconds: .infinity,
            sheenSpread: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, SillimaniteBoardSheenSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.sheenSpread, SillimaniteBoardSheenSettings.minSheenSpread)
        XCTAssertEqual(extreme.sheenSpread.sign, .plus)
        XCTAssertEqual(extreme.opacity, SillimaniteBoardSheenSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, SillimaniteBoardSheenSettings.maxAllowedComboCount)

        let nanValues = SillimaniteBoardSheenSettings(
            durationSeconds: .nan,
            sheenSpread: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, SillimaniteBoardSheenSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.sheenSpread, SillimaniteBoardSheenSettings.defaultSheenSpread)
        XCTAssertEqual(nanValues.opacity, SillimaniteBoardSheenSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, SillimaniteBoardSheenSettings.minAllowedComboCount)
    }

    func testResolvedSheenWhenDisabledOffOrBelowThreshold() {
        let disabled = SillimaniteBoardSheenSettings(isEnabled: false, style: .satin)
        XCTAssertFalse(disabled.resolvedSheen(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = SillimaniteBoardSheenSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedSheen(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = SillimaniteBoardSheenSettings(isEnabled: true, style: .matte, minComboCount: 4)
        let belowPlan = settings.resolvedSheen(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.sheenSpread.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedSheenAdaptsToReduceMotion() {
        let settings = SillimaniteBoardSheenSettings(
            isEnabled: true,
            style: .gloss,
            durationSeconds: 1.3,
            sheenSpread: 28.0,
            opacity: 0.8,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedSheen(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .matte)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.sheenSpread, 28.0)
    }

    func testResolvedSheenHandlesNonFiniteAndNegativeZeroScale() {
        let settings = SillimaniteBoardSheenSettings(
            isEnabled: true,
            style: .satin,
            durationSeconds: 0.72,
            sheenSpread: 24.0,
            opacity: 0.64,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedSheen(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.sheenSpread, 48.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedSheen(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.sheenSpread, 12.0, accuracy: 0.001)

        let nanPlan = settings.resolvedSheen(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.sheenSpread, 24.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedSheen(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.sheenSpread, 12.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: SillimaniteBoardSheenPreferences.storageKey)
        XCTAssertEqual(preferences.load(), SillimaniteBoardSheenSettings())

        let outOfRange = #"{"isEnabled":true,"style":"satin","durationSeconds":25,"sheenSpread":0.5,"opacity":3,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: SillimaniteBoardSheenPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .satin)
        XCTAssertEqual(loaded.durationSeconds, SillimaniteBoardSheenSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.sheenSpread, SillimaniteBoardSheenSettings.minSheenSpread)
        XCTAssertEqual(loaded.opacity, SillimaniteBoardSheenSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, SillimaniteBoardSheenSettings.minAllowedComboCount)
    }
}
