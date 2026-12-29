import XCTest
@testable import PuzzleGameCore

final class SerpentineBoardAuraPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: SerpentineBoardAuraPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "SerpentineBoardAuraPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = SerpentineBoardAuraPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), SerpentineBoardAuraSettings())

        let custom = SerpentineBoardAuraSettings(
            isEnabled: true,
            style: .jade,
            durationSeconds: 1.18,
            auraSpread: 9.0,
            opacity: 0.93,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), SerpentineBoardAuraSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = SerpentineBoardAuraSettings(
            durationSeconds: .infinity,
            auraSpread: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, SerpentineBoardAuraSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.auraSpread, SerpentineBoardAuraSettings.minAuraSpread)
        XCTAssertEqual(extreme.auraSpread.sign, .plus)
        XCTAssertEqual(extreme.opacity, SerpentineBoardAuraSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, SerpentineBoardAuraSettings.maxAllowedComboCount)

        let nanValues = SerpentineBoardAuraSettings(
            durationSeconds: .nan,
            auraSpread: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, SerpentineBoardAuraSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.auraSpread, SerpentineBoardAuraSettings.defaultAuraSpread)
        XCTAssertEqual(nanValues.opacity, SerpentineBoardAuraSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, SerpentineBoardAuraSettings.minAllowedComboCount)
    }

    func testResolvedAuraWhenDisabledOffOrBelowThreshold() {
        let disabled = SerpentineBoardAuraSettings(isEnabled: false, style: .aura)
        XCTAssertFalse(disabled.resolvedAura(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = SerpentineBoardAuraSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedAura(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = SerpentineBoardAuraSettings(isEnabled: true, style: .calm, minComboCount: 4)
        let belowPlan = settings.resolvedAura(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.auraSpread.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedAuraAdaptsToReduceMotion() {
        let settings = SerpentineBoardAuraSettings(
            isEnabled: true,
            style: .jade,
            durationSeconds: 1.2,
            auraSpread: 8.4,
            opacity: 0.9,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedAura(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .calm)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.auraSpread, 8.4)
    }

    func testResolvedAuraHandlesNonFiniteAndNegativeZeroScale() {
        let settings = SerpentineBoardAuraSettings(
            isEnabled: true,
            style: .aura,
            durationSeconds: 0.58,
            auraSpread: 6.0,
            opacity: 0.85,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedAura(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.auraSpread, 12.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedAura(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.auraSpread, 3.0, accuracy: 0.001)

        let nanPlan = settings.resolvedAura(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.auraSpread, 6.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedAura(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.auraSpread, 3.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: SerpentineBoardAuraPreferences.storageKey)
        XCTAssertEqual(preferences.load(), SerpentineBoardAuraSettings())

        let outOfRange = #"{"isEnabled":true,"style":"aura","durationSeconds":25,"auraSpread":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: SerpentineBoardAuraPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .aura)
        XCTAssertEqual(loaded.durationSeconds, SerpentineBoardAuraSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.auraSpread, SerpentineBoardAuraSettings.minAuraSpread)
        XCTAssertEqual(loaded.opacity, SerpentineBoardAuraSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, SerpentineBoardAuraSettings.minAllowedComboCount)
    }
}
