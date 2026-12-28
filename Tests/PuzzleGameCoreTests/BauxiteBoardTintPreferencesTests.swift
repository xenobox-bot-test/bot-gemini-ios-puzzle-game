import XCTest
@testable import PuzzleGameCore

final class BauxiteBoardTintPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: BauxiteBoardTintPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "BauxiteBoardTintPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = BauxiteBoardTintPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), BauxiteBoardTintSettings())

        let custom = BauxiteBoardTintSettings(
            isEnabled: true,
            style: .warm,
            durationSeconds: 1.2,
            tintSpread: 9.0,
            opacity: 0.9,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), BauxiteBoardTintSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = BauxiteBoardTintSettings(
            durationSeconds: .infinity,
            tintSpread: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, BauxiteBoardTintSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.tintSpread, BauxiteBoardTintSettings.minTintSpread)
        XCTAssertEqual(extreme.tintSpread.sign, .plus)
        XCTAssertEqual(extreme.opacity, BauxiteBoardTintSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, BauxiteBoardTintSettings.maxAllowedComboCount)

        let nanValues = BauxiteBoardTintSettings(
            durationSeconds: .nan,
            tintSpread: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, BauxiteBoardTintSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.tintSpread, BauxiteBoardTintSettings.defaultTintSpread)
        XCTAssertEqual(nanValues.opacity, BauxiteBoardTintSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, BauxiteBoardTintSettings.minAllowedComboCount)
    }

    func testResolvedTintWhenDisabledOffOrBelowThreshold() {
        let disabled = BauxiteBoardTintSettings(isEnabled: false, style: .tinted)
        XCTAssertFalse(disabled.resolvedTint(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = BauxiteBoardTintSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedTint(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = BauxiteBoardTintSettings(isEnabled: true, style: .soft, minComboCount: 4)
        let belowPlan = settings.resolvedTint(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.tintSpread.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedTintAdaptsToReduceMotion() {
        let settings = BauxiteBoardTintSettings(
            isEnabled: true,
            style: .warm,
            durationSeconds: 1.25,
            tintSpread: 7.5,
            opacity: 0.85,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedTint(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .soft)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.tintSpread, 7.5)
    }

    func testResolvedTintHandlesNonFiniteAndNegativeZeroScale() {
        let settings = BauxiteBoardTintSettings(
            isEnabled: true,
            style: .tinted,
            durationSeconds: 0.6,
            tintSpread: 6.0,
            opacity: 0.78,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedTint(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.tintSpread, 12.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedTint(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.tintSpread, 3.0, accuracy: 0.001)

        let nanPlan = settings.resolvedTint(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.tintSpread, 6.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedTint(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.tintSpread, 3.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: BauxiteBoardTintPreferences.storageKey)
        XCTAssertEqual(preferences.load(), BauxiteBoardTintSettings())

        let outOfRange = #"{"isEnabled":true,"style":"tinted","durationSeconds":25,"tintSpread":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: BauxiteBoardTintPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .tinted)
        XCTAssertEqual(loaded.durationSeconds, BauxiteBoardTintSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.tintSpread, BauxiteBoardTintSettings.minTintSpread)
        XCTAssertEqual(loaded.opacity, BauxiteBoardTintSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, BauxiteBoardTintSettings.minAllowedComboCount)
    }
}
