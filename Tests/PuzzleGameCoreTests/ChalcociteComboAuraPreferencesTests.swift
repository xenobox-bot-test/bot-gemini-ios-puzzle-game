import XCTest
@testable import PuzzleGameCore

final class ChalcociteComboAuraPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: ChalcociteComboAuraPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "ChalcociteComboAuraPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = ChalcociteComboAuraPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), ChalcociteComboAuraSettings())

        let custom = ChalcociteComboAuraSettings(
            isEnabled: true,
            style: .slate,
            durationSeconds: 1.24,
            auraRadius: 9.4,
            opacity: 0.9,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), ChalcociteComboAuraSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = ChalcociteComboAuraSettings(
            durationSeconds: .infinity,
            auraRadius: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, ChalcociteComboAuraSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.auraRadius, ChalcociteComboAuraSettings.minAuraRadius)
        XCTAssertEqual(extreme.auraRadius.sign, .plus)
        XCTAssertEqual(extreme.opacity, ChalcociteComboAuraSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, ChalcociteComboAuraSettings.maxAllowedComboCount)

        let nanValues = ChalcociteComboAuraSettings(
            durationSeconds: .nan,
            auraRadius: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, ChalcociteComboAuraSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.auraRadius, ChalcociteComboAuraSettings.defaultAuraRadius)
        XCTAssertEqual(nanValues.opacity, ChalcociteComboAuraSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, ChalcociteComboAuraSettings.minAllowedComboCount)
    }

    func testResolvedAuraWhenDisabledOffOrBelowThreshold() {
        let disabled = ChalcociteComboAuraSettings(isEnabled: false, style: .aura)
        XCTAssertFalse(disabled.resolvedAura(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = ChalcociteComboAuraSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedAura(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = ChalcociteComboAuraSettings(isEnabled: true, style: .mild, minComboCount: 4)
        let belowPlan = settings.resolvedAura(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.auraRadius.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedAuraAdaptsToReduceMotion() {
        let settings = ChalcociteComboAuraSettings(
            isEnabled: true,
            style: .slate,
            durationSeconds: 1.3,
            auraRadius: 8.6,
            opacity: 0.88,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedAura(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .mild)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.auraRadius, 8.6)
    }

    func testResolvedAuraHandlesNonFiniteAndNegativeZeroScale() {
        let settings = ChalcociteComboAuraSettings(
            isEnabled: true,
            style: .aura,
            durationSeconds: 0.58,
            auraRadius: 6.4,
            opacity: 0.82,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedAura(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.auraRadius, 12.8, accuracy: 0.001)

        let negInfPlan = settings.resolvedAura(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.auraRadius, 3.2, accuracy: 0.001)

        let nanPlan = settings.resolvedAura(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.auraRadius, 6.4, accuracy: 0.001)

        let negZeroPlan = settings.resolvedAura(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.auraRadius, 3.2, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: ChalcociteComboAuraPreferences.storageKey)
        XCTAssertEqual(preferences.load(), ChalcociteComboAuraSettings())

        let outOfRange = #"{"isEnabled":true,"style":"aura","durationSeconds":25,"auraRadius":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: ChalcociteComboAuraPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .aura)
        XCTAssertEqual(loaded.durationSeconds, ChalcociteComboAuraSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.auraRadius, ChalcociteComboAuraSettings.minAuraRadius)
        XCTAssertEqual(loaded.opacity, ChalcociteComboAuraSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, ChalcociteComboAuraSettings.minAllowedComboCount)
    }
}
