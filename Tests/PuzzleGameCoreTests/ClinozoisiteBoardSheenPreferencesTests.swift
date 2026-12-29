import XCTest
@testable import PuzzleGameCore

final class ClinozoisiteBoardSheenPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: ClinozoisiteBoardSheenPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "ClinozoisiteBoardSheenPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = ClinozoisiteBoardSheenPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), ClinozoisiteBoardSheenSettings())

        let custom = ClinozoisiteBoardSheenSettings(
            isEnabled: true,
            style: .olive,
            durationSeconds: 1.36,
            sheenWidth: 8.8,
            opacity: 0.94,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), ClinozoisiteBoardSheenSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = ClinozoisiteBoardSheenSettings(
            durationSeconds: .infinity,
            sheenWidth: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, ClinozoisiteBoardSheenSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.sheenWidth, ClinozoisiteBoardSheenSettings.minSheenWidth)
        XCTAssertEqual(extreme.sheenWidth.sign, .plus)
        XCTAssertEqual(extreme.opacity, ClinozoisiteBoardSheenSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, ClinozoisiteBoardSheenSettings.maxAllowedComboCount)

        let nanValues = ClinozoisiteBoardSheenSettings(
            durationSeconds: .nan,
            sheenWidth: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, ClinozoisiteBoardSheenSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.sheenWidth, ClinozoisiteBoardSheenSettings.defaultSheenWidth)
        XCTAssertEqual(nanValues.opacity, ClinozoisiteBoardSheenSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, ClinozoisiteBoardSheenSettings.minAllowedComboCount)
    }

    func testResolvedSheenWhenDisabledOffOrBelowThreshold() {
        let disabled = ClinozoisiteBoardSheenSettings(isEnabled: false, style: .sheen)
        XCTAssertFalse(disabled.resolvedSheen(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = ClinozoisiteBoardSheenSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedSheen(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = ClinozoisiteBoardSheenSettings(isEnabled: true, style: .muted, minComboCount: 4)
        let belowPlan = settings.resolvedSheen(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.sheenWidth.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedSheenAdaptsToReduceMotion() {
        let settings = ClinozoisiteBoardSheenSettings(
            isEnabled: true,
            style: .olive,
            durationSeconds: 1.4,
            sheenWidth: 8.2,
            opacity: 0.92,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedSheen(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .muted)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.sheenWidth, 8.2)
    }

    func testResolvedSheenHandlesNonFiniteAndNegativeZeroScale() {
        let settings = ClinozoisiteBoardSheenSettings(
            isEnabled: true,
            style: .sheen,
            durationSeconds: 0.59,
            sheenWidth: 6.0,
            opacity: 0.87,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedSheen(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.sheenWidth, 12.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedSheen(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.sheenWidth, 3.0, accuracy: 0.001)

        let nanPlan = settings.resolvedSheen(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.sheenWidth, 6.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedSheen(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.sheenWidth, 3.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: ClinozoisiteBoardSheenPreferences.storageKey)
        XCTAssertEqual(preferences.load(), ClinozoisiteBoardSheenSettings())

        let outOfRange = #"{"isEnabled":true,"style":"sheen","durationSeconds":25,"sheenWidth":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: ClinozoisiteBoardSheenPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .sheen)
        XCTAssertEqual(loaded.durationSeconds, ClinozoisiteBoardSheenSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.sheenWidth, ClinozoisiteBoardSheenSettings.minSheenWidth)
        XCTAssertEqual(loaded.opacity, ClinozoisiteBoardSheenSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, ClinozoisiteBoardSheenSettings.minAllowedComboCount)
    }
}
