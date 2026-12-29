import XCTest
@testable import PuzzleGameCore

final class TorberniteScoreAuraPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: TorberniteScoreAuraPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "TorberniteScoreAuraPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = TorberniteScoreAuraPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), TorberniteScoreAuraSettings())

        let custom = TorberniteScoreAuraSettings(
            isEnabled: true,
            style: .emerald,
            durationSeconds: 1.15,
            auraSpread: 8.6,
            opacity: 0.92,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), TorberniteScoreAuraSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = TorberniteScoreAuraSettings(
            durationSeconds: .infinity,
            auraSpread: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, TorberniteScoreAuraSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.auraSpread, TorberniteScoreAuraSettings.minAuraSpread)
        XCTAssertEqual(extreme.auraSpread.sign, .plus)
        XCTAssertEqual(extreme.opacity, TorberniteScoreAuraSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, TorberniteScoreAuraSettings.maxAllowedComboCount)

        let nanValues = TorberniteScoreAuraSettings(
            durationSeconds: .nan,
            auraSpread: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, TorberniteScoreAuraSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.auraSpread, TorberniteScoreAuraSettings.defaultAuraSpread)
        XCTAssertEqual(nanValues.opacity, TorberniteScoreAuraSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, TorberniteScoreAuraSettings.minAllowedComboCount)
    }

    func testResolvedAuraWhenDisabledOffOrBelowThreshold() {
        let disabled = TorberniteScoreAuraSettings(isEnabled: false, style: .aura)
        XCTAssertFalse(disabled.resolvedAura(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = TorberniteScoreAuraSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedAura(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = TorberniteScoreAuraSettings(isEnabled: true, style: .soft, minComboCount: 4)
        let belowPlan = settings.resolvedAura(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.auraSpread.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedAuraAdaptsToReduceMotion() {
        let settings = TorberniteScoreAuraSettings(
            isEnabled: true,
            style: .emerald,
            durationSeconds: 1.2,
            auraSpread: 7.6,
            opacity: 0.9,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedAura(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .soft)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.auraSpread, 7.6)
    }

    func testResolvedAuraHandlesNonFiniteAndNegativeZeroScale() {
        let settings = TorberniteScoreAuraSettings(
            isEnabled: true,
            style: .aura,
            durationSeconds: 0.53,
            auraSpread: 5.6,
            opacity: 0.86,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedAura(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.auraSpread, 11.2, accuracy: 0.001)

        let negInfPlan = settings.resolvedAura(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.auraSpread, 2.8, accuracy: 0.001)

        let nanPlan = settings.resolvedAura(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.auraSpread, 5.6, accuracy: 0.001)

        let negZeroPlan = settings.resolvedAura(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.auraSpread, 2.8, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: TorberniteScoreAuraPreferences.storageKey)
        XCTAssertEqual(preferences.load(), TorberniteScoreAuraSettings())

        let outOfRange = #"{"isEnabled":true,"style":"aura","durationSeconds":25,"auraSpread":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: TorberniteScoreAuraPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .aura)
        XCTAssertEqual(loaded.durationSeconds, TorberniteScoreAuraSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.auraSpread, TorberniteScoreAuraSettings.minAuraSpread)
        XCTAssertEqual(loaded.opacity, TorberniteScoreAuraSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, TorberniteScoreAuraSettings.minAllowedComboCount)
    }
}
