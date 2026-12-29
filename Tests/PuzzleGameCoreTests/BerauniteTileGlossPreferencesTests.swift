import XCTest
@testable import PuzzleGameCore

final class BerauniteTileGlossPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: BerauniteTileGlossPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "BerauniteTileGlossPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = BerauniteTileGlossPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), BerauniteTileGlossSettings())

        let custom = BerauniteTileGlossSettings(
            isEnabled: true,
            style: .ochre,
            durationSeconds: 1.08,
            glossWidth: 7.2,
            opacity: 0.91,
            minComboCount: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), BerauniteTileGlossSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = BerauniteTileGlossSettings(
            durationSeconds: .infinity,
            glossWidth: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, BerauniteTileGlossSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.glossWidth, BerauniteTileGlossSettings.minGlossWidth)
        XCTAssertEqual(extreme.glossWidth.sign, .plus)
        XCTAssertEqual(extreme.opacity, BerauniteTileGlossSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, BerauniteTileGlossSettings.maxAllowedComboCount)

        let nanValues = BerauniteTileGlossSettings(
            durationSeconds: .nan,
            glossWidth: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, BerauniteTileGlossSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.glossWidth, BerauniteTileGlossSettings.defaultGlossWidth)
        XCTAssertEqual(nanValues.opacity, BerauniteTileGlossSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, BerauniteTileGlossSettings.minAllowedComboCount)
    }

    func testResolvedGlossWhenDisabledOffOrBelowThreshold() {
        let disabled = BerauniteTileGlossSettings(isEnabled: false, style: .gloss)
        XCTAssertFalse(disabled.resolvedGloss(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = BerauniteTileGlossSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedGloss(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = BerauniteTileGlossSettings(isEnabled: true, style: .mild, minComboCount: 4)
        let belowPlan = settings.resolvedGloss(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.glossWidth.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedGlossAdaptsToReduceMotion() {
        let settings = BerauniteTileGlossSettings(
            isEnabled: true,
            style: .ochre,
            durationSeconds: 1.12,
            glossWidth: 7.0,
            opacity: 0.89,
            minComboCount: 3,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedGloss(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .mild)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.glossWidth, 7.0)
    }

    func testResolvedGlossHandlesNonFiniteAndNegativeZeroScale() {
        let settings = BerauniteTileGlossSettings(
            isEnabled: true,
            style: .gloss,
            durationSeconds: 0.48,
            glossWidth: 5.8,
            opacity: 0.84,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedGloss(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.glossWidth, 11.6, accuracy: 0.001)

        let negInfPlan = settings.resolvedGloss(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.glossWidth, 2.9, accuracy: 0.001)

        let nanPlan = settings.resolvedGloss(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.glossWidth, 5.8, accuracy: 0.001)

        let negZeroPlan = settings.resolvedGloss(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.glossWidth, 2.9, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: BerauniteTileGlossPreferences.storageKey)
        XCTAssertEqual(preferences.load(), BerauniteTileGlossSettings())

        let outOfRange = #"{"isEnabled":true,"style":"gloss","durationSeconds":25,"glossWidth":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: BerauniteTileGlossPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .gloss)
        XCTAssertEqual(loaded.durationSeconds, BerauniteTileGlossSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.glossWidth, BerauniteTileGlossSettings.minGlossWidth)
        XCTAssertEqual(loaded.opacity, BerauniteTileGlossSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, BerauniteTileGlossSettings.minAllowedComboCount)
    }
}
