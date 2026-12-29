import XCTest
@testable import PuzzleGameCore

final class BoehmiteScoreMistPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: BoehmiteScoreMistPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "BoehmiteScoreMistPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = BoehmiteScoreMistPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), BoehmiteScoreMistSettings())

        let custom = BoehmiteScoreMistSettings(
            isEnabled: true,
            style: .ivory,
            durationSeconds: 1.18,
            mistSpread: 8.8,
            opacity: 0.91,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), BoehmiteScoreMistSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = BoehmiteScoreMistSettings(
            durationSeconds: .infinity,
            mistSpread: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, BoehmiteScoreMistSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.mistSpread, BoehmiteScoreMistSettings.minMistSpread)
        XCTAssertEqual(extreme.mistSpread.sign, .plus)
        XCTAssertEqual(extreme.opacity, BoehmiteScoreMistSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, BoehmiteScoreMistSettings.maxAllowedComboCount)

        let nanValues = BoehmiteScoreMistSettings(
            durationSeconds: .nan,
            mistSpread: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, BoehmiteScoreMistSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.mistSpread, BoehmiteScoreMistSettings.defaultMistSpread)
        XCTAssertEqual(nanValues.opacity, BoehmiteScoreMistSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, BoehmiteScoreMistSettings.minAllowedComboCount)
    }

    func testResolvedMistWhenDisabledOffOrBelowThreshold() {
        let disabled = BoehmiteScoreMistSettings(isEnabled: false, style: .mist)
        XCTAssertFalse(disabled.resolvedMist(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = BoehmiteScoreMistSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedMist(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = BoehmiteScoreMistSettings(isEnabled: true, style: .light, minComboCount: 4)
        let belowPlan = settings.resolvedMist(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.mistSpread.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedMistAdaptsToReduceMotion() {
        let settings = BoehmiteScoreMistSettings(
            isEnabled: true,
            style: .ivory,
            durationSeconds: 1.2,
            mistSpread: 7.8,
            opacity: 0.9,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedMist(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .light)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.mistSpread, 7.8)
    }

    func testResolvedMistHandlesNonFiniteAndNegativeZeroScale() {
        let settings = BoehmiteScoreMistSettings(
            isEnabled: true,
            style: .mist,
            durationSeconds: 0.54,
            mistSpread: 5.8,
            opacity: 0.84,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedMist(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.mistSpread, 11.6, accuracy: 0.001)

        let negInfPlan = settings.resolvedMist(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.mistSpread, 2.9, accuracy: 0.001)

        let nanPlan = settings.resolvedMist(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.mistSpread, 5.8, accuracy: 0.001)

        let negZeroPlan = settings.resolvedMist(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.mistSpread, 2.9, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: BoehmiteScoreMistPreferences.storageKey)
        XCTAssertEqual(preferences.load(), BoehmiteScoreMistSettings())

        let outOfRange = #"{"isEnabled":true,"style":"mist","durationSeconds":25,"mistSpread":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: BoehmiteScoreMistPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .mist)
        XCTAssertEqual(loaded.durationSeconds, BoehmiteScoreMistSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.mistSpread, BoehmiteScoreMistSettings.minMistSpread)
        XCTAssertEqual(loaded.opacity, BoehmiteScoreMistSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, BoehmiteScoreMistSettings.minAllowedComboCount)
    }
}
