import XCTest
@testable import PuzzleGameCore

final class HornblendeMatchVeilPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: HornblendeMatchVeilPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "HornblendeMatchVeilPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = HornblendeMatchVeilPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), HornblendeMatchVeilSettings())

        let custom = HornblendeMatchVeilSettings(
            isEnabled: true,
            style: .slate,
            durationSeconds: 1.06,
            veilWidth: 8.2,
            opacity: 0.88,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), HornblendeMatchVeilSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = HornblendeMatchVeilSettings(
            durationSeconds: .infinity,
            veilWidth: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, HornblendeMatchVeilSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.veilWidth, HornblendeMatchVeilSettings.minVeilWidth)
        XCTAssertEqual(extreme.veilWidth.sign, .plus)
        XCTAssertEqual(extreme.opacity, HornblendeMatchVeilSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, HornblendeMatchVeilSettings.maxAllowedComboCount)

        let nanValues = HornblendeMatchVeilSettings(
            durationSeconds: .nan,
            veilWidth: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, HornblendeMatchVeilSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.veilWidth, HornblendeMatchVeilSettings.defaultVeilWidth)
        XCTAssertEqual(nanValues.opacity, HornblendeMatchVeilSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, HornblendeMatchVeilSettings.minAllowedComboCount)
    }

    func testResolvedVeilWhenDisabledOffOrBelowThreshold() {
        let disabled = HornblendeMatchVeilSettings(isEnabled: false, style: .veil)
        XCTAssertFalse(disabled.resolvedVeil(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = HornblendeMatchVeilSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedVeil(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = HornblendeMatchVeilSettings(isEnabled: true, style: .soft, minComboCount: 4)
        let belowPlan = settings.resolvedVeil(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.veilWidth.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedVeilAdaptsToReduceMotion() {
        let settings = HornblendeMatchVeilSettings(
            isEnabled: true,
            style: .slate,
            durationSeconds: 1.1,
            veilWidth: 7.2,
            opacity: 0.86,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedVeil(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .soft)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.veilWidth, 7.2)
    }

    func testResolvedVeilHandlesNonFiniteAndNegativeZeroScale() {
        let settings = HornblendeMatchVeilSettings(
            isEnabled: true,
            style: .veil,
            durationSeconds: 0.50,
            veilWidth: 5.6,
            opacity: 0.80,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedVeil(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.veilWidth, 11.2, accuracy: 0.001)

        let negInfPlan = settings.resolvedVeil(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.veilWidth, 2.8, accuracy: 0.001)

        let nanPlan = settings.resolvedVeil(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.veilWidth, 5.6, accuracy: 0.001)

        let negZeroPlan = settings.resolvedVeil(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.veilWidth, 2.8, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: HornblendeMatchVeilPreferences.storageKey)
        XCTAssertEqual(preferences.load(), HornblendeMatchVeilSettings())

        let outOfRange = #"{"isEnabled":true,"style":"veil","durationSeconds":25,"veilWidth":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: HornblendeMatchVeilPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .veil)
        XCTAssertEqual(loaded.durationSeconds, HornblendeMatchVeilSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.veilWidth, HornblendeMatchVeilSettings.minVeilWidth)
        XCTAssertEqual(loaded.opacity, HornblendeMatchVeilSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, HornblendeMatchVeilSettings.minAllowedComboCount)
    }
}
