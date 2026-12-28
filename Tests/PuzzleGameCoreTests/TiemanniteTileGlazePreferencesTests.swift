import XCTest
@testable import PuzzleGameCore

final class TiemanniteTileGlazePreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: TiemanniteTileGlazePreferences!

    override func setUp() {
        super.setUp()
        suiteName = "TiemanniteTileGlazePreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = TiemanniteTileGlazePreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), TiemanniteTileGlazeSettings())

        let custom = TiemanniteTileGlazeSettings(
            isEnabled: true,
            style: .vivid,
            durationSeconds: 1.1,
            glazeRadius: 10.5,
            opacity: 0.92,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), TiemanniteTileGlazeSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = TiemanniteTileGlazeSettings(
            durationSeconds: .infinity,
            glazeRadius: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, TiemanniteTileGlazeSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.glazeRadius, TiemanniteTileGlazeSettings.minGlazeRadius)
        XCTAssertEqual(extreme.glazeRadius.sign, .plus)
        XCTAssertEqual(extreme.opacity, TiemanniteTileGlazeSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, TiemanniteTileGlazeSettings.maxAllowedComboCount)

        let nanValues = TiemanniteTileGlazeSettings(
            durationSeconds: .nan,
            glazeRadius: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, TiemanniteTileGlazeSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.glazeRadius, TiemanniteTileGlazeSettings.defaultGlazeRadius)
        XCTAssertEqual(nanValues.opacity, TiemanniteTileGlazeSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, TiemanniteTileGlazeSettings.minAllowedComboCount)
    }

    func testResolvedGlazeWhenDisabledOffOrBelowThreshold() {
        let disabled = TiemanniteTileGlazeSettings(isEnabled: false, style: .gloss)
        XCTAssertFalse(disabled.resolvedGlaze(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = TiemanniteTileGlazeSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedGlaze(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = TiemanniteTileGlazeSettings(isEnabled: true, style: .soft, minComboCount: 4)
        let belowPlan = settings.resolvedGlaze(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.glazeRadius.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedGlazeAdaptsToReduceMotion() {
        let settings = TiemanniteTileGlazeSettings(
            isEnabled: true,
            style: .vivid,
            durationSeconds: 1.2,
            glazeRadius: 9.0,
            opacity: 0.85,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedGlaze(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .soft)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.glazeRadius, 9.0)
    }

    func testResolvedGlazeHandlesNonFiniteAndNegativeZeroScale() {
        let settings = TiemanniteTileGlazeSettings(
            isEnabled: true,
            style: .gloss,
            durationSeconds: 0.58,
            glazeRadius: 8.0,
            opacity: 0.8,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedGlaze(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.glazeRadius, 16.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedGlaze(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.glazeRadius, 4.0, accuracy: 0.001)

        let nanPlan = settings.resolvedGlaze(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.glazeRadius, 8.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedGlaze(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.glazeRadius, 4.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: TiemanniteTileGlazePreferences.storageKey)
        XCTAssertEqual(preferences.load(), TiemanniteTileGlazeSettings())

        let outOfRange = #"{"isEnabled":true,"style":"gloss","durationSeconds":25,"glazeRadius":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: TiemanniteTileGlazePreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .gloss)
        XCTAssertEqual(loaded.durationSeconds, TiemanniteTileGlazeSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.glazeRadius, TiemanniteTileGlazeSettings.minGlazeRadius)
        XCTAssertEqual(loaded.opacity, TiemanniteTileGlazeSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, TiemanniteTileGlazeSettings.minAllowedComboCount)
    }
}
