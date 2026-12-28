import XCTest
@testable import PuzzleGameCore

final class ColemaniteScoreRimPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: ColemaniteScoreRimPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "ColemaniteScoreRimPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = ColemaniteScoreRimPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), ColemaniteScoreRimSettings())

        let custom = ColemaniteScoreRimSettings(
            isEnabled: true,
            style: .glow,
            durationSeconds: 1.12,
            rimThickness: 8.8,
            opacity: 0.9,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), ColemaniteScoreRimSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = ColemaniteScoreRimSettings(
            durationSeconds: .infinity,
            rimThickness: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, ColemaniteScoreRimSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.rimThickness, ColemaniteScoreRimSettings.minRimThickness)
        XCTAssertEqual(extreme.rimThickness.sign, .plus)
        XCTAssertEqual(extreme.opacity, ColemaniteScoreRimSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, ColemaniteScoreRimSettings.maxAllowedComboCount)

        let nanValues = ColemaniteScoreRimSettings(
            durationSeconds: .nan,
            rimThickness: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, ColemaniteScoreRimSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.rimThickness, ColemaniteScoreRimSettings.defaultRimThickness)
        XCTAssertEqual(nanValues.opacity, ColemaniteScoreRimSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, ColemaniteScoreRimSettings.minAllowedComboCount)
    }

    func testResolvedRimWhenDisabledOffOrBelowThreshold() {
        let disabled = ColemaniteScoreRimSettings(isEnabled: false, style: .rim)
        XCTAssertFalse(disabled.resolvedRim(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = ColemaniteScoreRimSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedRim(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = ColemaniteScoreRimSettings(isEnabled: true, style: .subtle, minComboCount: 4)
        let belowPlan = settings.resolvedRim(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.rimThickness.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedRimAdaptsToReduceMotion() {
        let settings = ColemaniteScoreRimSettings(
            isEnabled: true,
            style: .glow,
            durationSeconds: 1.15,
            rimThickness: 7.6,
            opacity: 0.88,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedRim(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .subtle)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.rimThickness, 7.6)
    }

    func testResolvedRimHandlesNonFiniteAndNegativeZeroScale() {
        let settings = ColemaniteScoreRimSettings(
            isEnabled: true,
            style: .rim,
            durationSeconds: 0.54,
            rimThickness: 6.0,
            opacity: 0.82,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedRim(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.rimThickness, 12.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedRim(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.rimThickness, 3.0, accuracy: 0.001)

        let nanPlan = settings.resolvedRim(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.rimThickness, 6.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedRim(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.rimThickness, 3.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: ColemaniteScoreRimPreferences.storageKey)
        XCTAssertEqual(preferences.load(), ColemaniteScoreRimSettings())

        let outOfRange = #"{"isEnabled":true,"style":"rim","durationSeconds":25,"rimThickness":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: ColemaniteScoreRimPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .rim)
        XCTAssertEqual(loaded.durationSeconds, ColemaniteScoreRimSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.rimThickness, ColemaniteScoreRimSettings.minRimThickness)
        XCTAssertEqual(loaded.opacity, ColemaniteScoreRimSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, ColemaniteScoreRimSettings.minAllowedComboCount)
    }
}
