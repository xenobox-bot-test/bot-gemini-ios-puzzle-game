import XCTest
@testable import PuzzleGameCore

final class PhosphophylliteTileAuraPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: PhosphophylliteTileAuraPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "PhosphophylliteTileAuraPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = PhosphophylliteTileAuraPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), PhosphophylliteTileAuraSettings())

        let custom = PhosphophylliteTileAuraSettings(
            isEnabled: true,
            style: .aqua,
            durationSeconds: 1.14,
            auraRadius: 8.2,
            opacity: 0.91,
            minComboCount: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), PhosphophylliteTileAuraSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = PhosphophylliteTileAuraSettings(
            durationSeconds: .infinity,
            auraRadius: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, PhosphophylliteTileAuraSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.auraRadius, PhosphophylliteTileAuraSettings.minAuraRadius)
        XCTAssertEqual(extreme.auraRadius.sign, .plus)
        XCTAssertEqual(extreme.opacity, PhosphophylliteTileAuraSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, PhosphophylliteTileAuraSettings.maxAllowedComboCount)

        let nanValues = PhosphophylliteTileAuraSettings(
            durationSeconds: .nan,
            auraRadius: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, PhosphophylliteTileAuraSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.auraRadius, PhosphophylliteTileAuraSettings.defaultAuraRadius)
        XCTAssertEqual(nanValues.opacity, PhosphophylliteTileAuraSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, PhosphophylliteTileAuraSettings.minAllowedComboCount)
    }

    func testResolvedAuraWhenDisabledOffOrBelowThreshold() {
        let disabled = PhosphophylliteTileAuraSettings(isEnabled: false, style: .aura)
        XCTAssertFalse(disabled.resolvedAura(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = PhosphophylliteTileAuraSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedAura(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = PhosphophylliteTileAuraSettings(isEnabled: true, style: .mild, minComboCount: 4)
        let belowPlan = settings.resolvedAura(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.auraRadius.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedAuraAdaptsToReduceMotion() {
        let settings = PhosphophylliteTileAuraSettings(
            isEnabled: true,
            style: .aqua,
            durationSeconds: 1.16,
            auraRadius: 7.4,
            opacity: 0.9,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedAura(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .mild)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.auraRadius, 7.4)
    }

    func testResolvedAuraHandlesNonFiniteAndNegativeZeroScale() {
        let settings = PhosphophylliteTileAuraSettings(
            isEnabled: true,
            style: .aura,
            durationSeconds: 0.51,
            auraRadius: 5.4,
            opacity: 0.85,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedAura(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.auraRadius, 10.8, accuracy: 0.001)

        let negInfPlan = settings.resolvedAura(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.auraRadius, 2.7, accuracy: 0.001)

        let nanPlan = settings.resolvedAura(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.auraRadius, 5.4, accuracy: 0.001)

        let negZeroPlan = settings.resolvedAura(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.auraRadius, 2.7, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: PhosphophylliteTileAuraPreferences.storageKey)
        XCTAssertEqual(preferences.load(), PhosphophylliteTileAuraSettings())

        let outOfRange = #"{"isEnabled":true,"style":"aura","durationSeconds":25,"auraRadius":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: PhosphophylliteTileAuraPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .aura)
        XCTAssertEqual(loaded.durationSeconds, PhosphophylliteTileAuraSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.auraRadius, PhosphophylliteTileAuraSettings.minAuraRadius)
        XCTAssertEqual(loaded.opacity, PhosphophylliteTileAuraSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, PhosphophylliteTileAuraSettings.minAllowedComboCount)
    }
}
