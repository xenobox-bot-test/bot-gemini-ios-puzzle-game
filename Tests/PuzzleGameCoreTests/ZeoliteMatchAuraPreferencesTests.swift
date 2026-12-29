import XCTest
@testable import PuzzleGameCore

final class ZeoliteMatchAuraPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: ZeoliteMatchAuraPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "ZeoliteMatchAuraPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = ZeoliteMatchAuraPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), ZeoliteMatchAuraSettings())

        let custom = ZeoliteMatchAuraSettings(
            isEnabled: true,
            style: .ivory,
            durationSeconds: 1.16,
            auraSpread: 9.2,
            opacity: 0.91,
            minComboCount: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), ZeoliteMatchAuraSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = ZeoliteMatchAuraSettings(
            durationSeconds: .infinity,
            auraSpread: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, ZeoliteMatchAuraSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.auraSpread, ZeoliteMatchAuraSettings.minAuraSpread)
        XCTAssertEqual(extreme.auraSpread.sign, .plus)
        XCTAssertEqual(extreme.opacity, ZeoliteMatchAuraSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, ZeoliteMatchAuraSettings.maxAllowedComboCount)

        let nanValues = ZeoliteMatchAuraSettings(
            durationSeconds: .nan,
            auraSpread: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, ZeoliteMatchAuraSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.auraSpread, ZeoliteMatchAuraSettings.defaultAuraSpread)
        XCTAssertEqual(nanValues.opacity, ZeoliteMatchAuraSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, ZeoliteMatchAuraSettings.minAllowedComboCount)
    }

    func testResolvedAuraWhenDisabledOffOrBelowThreshold() {
        let disabled = ZeoliteMatchAuraSettings(isEnabled: false, style: .aura)
        XCTAssertFalse(disabled.resolvedAura(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = ZeoliteMatchAuraSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedAura(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = ZeoliteMatchAuraSettings(isEnabled: true, style: .soft, minComboCount: 4)
        let belowPlan = settings.resolvedAura(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.auraSpread.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedAuraAdaptsToReduceMotion() {
        let settings = ZeoliteMatchAuraSettings(
            isEnabled: true,
            style: .ivory,
            durationSeconds: 1.2,
            auraSpread: 8.2,
            opacity: 0.89,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedAura(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .soft)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.auraSpread, 8.2)
    }

    func testResolvedAuraHandlesNonFiniteAndNegativeZeroScale() {
        let settings = ZeoliteMatchAuraSettings(
            isEnabled: true,
            style: .aura,
            durationSeconds: 0.56,
            auraSpread: 6.2,
            opacity: 0.83,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedAura(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.auraSpread, 12.4, accuracy: 0.001)

        let negInfPlan = settings.resolvedAura(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.auraSpread, 3.1, accuracy: 0.001)

        let nanPlan = settings.resolvedAura(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.auraSpread, 6.2, accuracy: 0.001)

        let negZeroPlan = settings.resolvedAura(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.auraSpread, 3.1, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: ZeoliteMatchAuraPreferences.storageKey)
        XCTAssertEqual(preferences.load(), ZeoliteMatchAuraSettings())

        let outOfRange = #"{"isEnabled":true,"style":"aura","durationSeconds":25,"auraSpread":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: ZeoliteMatchAuraPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .aura)
        XCTAssertEqual(loaded.durationSeconds, ZeoliteMatchAuraSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.auraSpread, ZeoliteMatchAuraSettings.minAuraSpread)
        XCTAssertEqual(loaded.opacity, ZeoliteMatchAuraSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, ZeoliteMatchAuraSettings.minAllowedComboCount)
    }
}
