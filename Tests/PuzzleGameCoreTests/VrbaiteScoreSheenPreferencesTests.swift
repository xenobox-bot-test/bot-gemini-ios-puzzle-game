import XCTest
@testable import PuzzleGameCore

final class VrbaiteScoreSheenPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: VrbaiteScoreSheenPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "VrbaiteScoreSheenPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = VrbaiteScoreSheenPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), VrbaiteScoreSheenSettings())

        let custom = VrbaiteScoreSheenSettings(
            isEnabled: true,
            style: .gleam,
            durationSeconds: 1.05,
            sheenWidth: 7.5,
            opacity: 0.9,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), VrbaiteScoreSheenSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = VrbaiteScoreSheenSettings(
            durationSeconds: .infinity,
            sheenWidth: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, VrbaiteScoreSheenSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.sheenWidth, VrbaiteScoreSheenSettings.minSheenWidth)
        XCTAssertEqual(extreme.sheenWidth.sign, .plus)
        XCTAssertEqual(extreme.opacity, VrbaiteScoreSheenSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, VrbaiteScoreSheenSettings.maxAllowedComboCount)

        let nanValues = VrbaiteScoreSheenSettings(
            durationSeconds: .nan,
            sheenWidth: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, VrbaiteScoreSheenSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.sheenWidth, VrbaiteScoreSheenSettings.defaultSheenWidth)
        XCTAssertEqual(nanValues.opacity, VrbaiteScoreSheenSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, VrbaiteScoreSheenSettings.minAllowedComboCount)
    }

    func testResolvedSheenWhenDisabledOffOrBelowThreshold() {
        let disabled = VrbaiteScoreSheenSettings(isEnabled: false, style: .sweep)
        XCTAssertFalse(disabled.resolvedSheen(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = VrbaiteScoreSheenSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedSheen(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = VrbaiteScoreSheenSettings(isEnabled: true, style: .faint, minComboCount: 4)
        let belowPlan = settings.resolvedSheen(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.sheenWidth.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedSheenAdaptsToReduceMotion() {
        let settings = VrbaiteScoreSheenSettings(
            isEnabled: true,
            style: .gleam,
            durationSeconds: 1.1,
            sheenWidth: 6.5,
            opacity: 0.85,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedSheen(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .faint)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.sheenWidth, 6.5)
    }

    func testResolvedSheenHandlesNonFiniteAndNegativeZeroScale() {
        let settings = VrbaiteScoreSheenSettings(
            isEnabled: true,
            style: .sweep,
            durationSeconds: 0.56,
            sheenWidth: 6.0,
            opacity: 0.78,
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
        defaults.set(Data("corrupt".utf8), forKey: VrbaiteScoreSheenPreferences.storageKey)
        XCTAssertEqual(preferences.load(), VrbaiteScoreSheenSettings())

        let outOfRange = #"{"isEnabled":true,"style":"sweep","durationSeconds":25,"sheenWidth":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: VrbaiteScoreSheenPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .sweep)
        XCTAssertEqual(loaded.durationSeconds, VrbaiteScoreSheenSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.sheenWidth, VrbaiteScoreSheenSettings.minSheenWidth)
        XCTAssertEqual(loaded.opacity, VrbaiteScoreSheenSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, VrbaiteScoreSheenSettings.minAllowedComboCount)
    }
}
