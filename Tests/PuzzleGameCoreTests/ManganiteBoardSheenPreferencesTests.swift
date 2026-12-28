import XCTest
@testable import PuzzleGameCore

final class ManganiteBoardSheenPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: ManganiteBoardSheenPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "ManganiteBoardSheenPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = ManganiteBoardSheenPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), ManganiteBoardSheenSettings())

        let custom = ManganiteBoardSheenSettings(
            isEnabled: true,
            style: .gloss,
            durationSeconds: 1.4,
            sheenWidth: 4.5,
            opacity: 0.92,
            minComboCount: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), ManganiteBoardSheenSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = ManganiteBoardSheenSettings(
            durationSeconds: .infinity,
            sheenWidth: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, ManganiteBoardSheenSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.sheenWidth, ManganiteBoardSheenSettings.minSheenWidth)
        XCTAssertEqual(extreme.sheenWidth.sign, .plus)
        XCTAssertEqual(extreme.opacity, ManganiteBoardSheenSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, ManganiteBoardSheenSettings.maxAllowedComboCount)

        let nanValues = ManganiteBoardSheenSettings(
            durationSeconds: .nan,
            sheenWidth: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, ManganiteBoardSheenSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.sheenWidth, ManganiteBoardSheenSettings.defaultSheenWidth)
        XCTAssertEqual(nanValues.opacity, ManganiteBoardSheenSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, ManganiteBoardSheenSettings.minAllowedComboCount)
    }

    func testResolvedSheenWhenDisabledOffOrBelowThreshold() {
        let disabled = ManganiteBoardSheenSettings(isEnabled: false, style: .satin)
        XCTAssertFalse(disabled.resolvedSheen(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = ManganiteBoardSheenSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedSheen(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = ManganiteBoardSheenSettings(isEnabled: true, style: .matte, minComboCount: 4)
        let belowPlan = settings.resolvedSheen(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.sheenWidth.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedSheenAdaptsToReduceMotion() {
        let settings = ManganiteBoardSheenSettings(
            isEnabled: true,
            style: .gloss,
            durationSeconds: 1.2,
            sheenWidth: 4.0,
            opacity: 0.85,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedSheen(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .matte)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.sheenWidth, 4.0)
    }

    func testResolvedSheenHandlesNonFiniteAndNegativeZeroScale() {
        let settings = ManganiteBoardSheenSettings(
            isEnabled: true,
            style: .satin,
            durationSeconds: 0.68,
            sheenWidth: 4.0,
            opacity: 0.8,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedSheen(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.sheenWidth, 8.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedSheen(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.sheenWidth, 2.0, accuracy: 0.001)

        let nanPlan = settings.resolvedSheen(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.sheenWidth, 4.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedSheen(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.sheenWidth, 2.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: ManganiteBoardSheenPreferences.storageKey)
        XCTAssertEqual(preferences.load(), ManganiteBoardSheenSettings())

        let outOfRange = #"{"isEnabled":true,"style":"satin","durationSeconds":25,"sheenWidth":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: ManganiteBoardSheenPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .satin)
        XCTAssertEqual(loaded.durationSeconds, ManganiteBoardSheenSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.sheenWidth, ManganiteBoardSheenSettings.minSheenWidth)
        XCTAssertEqual(loaded.opacity, ManganiteBoardSheenSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, ManganiteBoardSheenSettings.minAllowedComboCount)
    }
}
