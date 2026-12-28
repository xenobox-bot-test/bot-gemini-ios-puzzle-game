import XCTest
@testable import PuzzleGameCore

final class AnnabergiteMatchAuraPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: AnnabergiteMatchAuraPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "AnnabergiteMatchAuraPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = AnnabergiteMatchAuraPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), AnnabergiteMatchAuraSettings())

        let custom = AnnabergiteMatchAuraSettings(
            isEnabled: true,
            style: .radiant,
            durationSeconds: 1.35,
            auraSpan: 12.0,
            opacity: 0.92,
            minComboCount: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), AnnabergiteMatchAuraSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = AnnabergiteMatchAuraSettings(
            durationSeconds: .infinity,
            auraSpan: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, AnnabergiteMatchAuraSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.auraSpan, AnnabergiteMatchAuraSettings.minAuraSpan)
        XCTAssertEqual(extreme.auraSpan.sign, .plus)
        XCTAssertEqual(extreme.opacity, AnnabergiteMatchAuraSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, AnnabergiteMatchAuraSettings.maxAllowedComboCount)

        let nanValues = AnnabergiteMatchAuraSettings(
            durationSeconds: .nan,
            auraSpan: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, AnnabergiteMatchAuraSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.auraSpan, AnnabergiteMatchAuraSettings.defaultAuraSpan)
        XCTAssertEqual(nanValues.opacity, AnnabergiteMatchAuraSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, AnnabergiteMatchAuraSettings.minAllowedComboCount)
    }

    func testResolvedAuraWhenDisabledOffOrBelowThreshold() {
        let disabled = AnnabergiteMatchAuraSettings(isEnabled: false, style: .aura)
        XCTAssertFalse(disabled.resolvedAura(comboCount: 6, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = AnnabergiteMatchAuraSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedAura(comboCount: 6, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = AnnabergiteMatchAuraSettings(isEnabled: true, style: .soft, minComboCount: 5)
        let belowPlan = settings.resolvedAura(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.auraSpan.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedAuraAdaptsToReduceMotion() {
        let settings = AnnabergiteMatchAuraSettings(
            isEnabled: true,
            style: .radiant,
            durationSeconds: 1.25,
            auraSpan: 11.0,
            opacity: 0.85,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedAura(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .soft)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.auraSpan, 11.0)
    }

    func testResolvedAuraHandlesNonFiniteAndNegativeZeroScale() {
        let settings = AnnabergiteMatchAuraSettings(
            isEnabled: true,
            style: .aura,
            durationSeconds: 0.68,
            auraSpan: 10.0,
            opacity: 0.85,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedAura(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.auraSpan, 20.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedAura(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.auraSpan, 5.0, accuracy: 0.001)

        let nanPlan = settings.resolvedAura(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.auraSpan, 10.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedAura(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.auraSpan, 5.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: AnnabergiteMatchAuraPreferences.storageKey)
        XCTAssertEqual(preferences.load(), AnnabergiteMatchAuraSettings())

        let outOfRange = #"{"isEnabled":true,"style":"aura","durationSeconds":25,"auraSpan":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: AnnabergiteMatchAuraPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .aura)
        XCTAssertEqual(loaded.durationSeconds, AnnabergiteMatchAuraSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.auraSpan, AnnabergiteMatchAuraSettings.minAuraSpan)
        XCTAssertEqual(loaded.opacity, AnnabergiteMatchAuraSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, AnnabergiteMatchAuraSettings.minAllowedComboCount)
    }
}
