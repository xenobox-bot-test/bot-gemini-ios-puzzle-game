import XCTest
@testable import PuzzleGameCore

final class GibbsiteHintVeilPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: GibbsiteHintVeilPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "GibbsiteHintVeilPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = GibbsiteHintVeilPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), GibbsiteHintVeilSettings())

        let custom = GibbsiteHintVeilSettings(
            isEnabled: true,
            style: .frost,
            durationSeconds: 1.14,
            veilSpread: 9.0,
            opacity: 0.92,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), GibbsiteHintVeilSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = GibbsiteHintVeilSettings(
            durationSeconds: .infinity,
            veilSpread: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, GibbsiteHintVeilSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.veilSpread, GibbsiteHintVeilSettings.minVeilSpread)
        XCTAssertEqual(extreme.veilSpread.sign, .plus)
        XCTAssertEqual(extreme.opacity, GibbsiteHintVeilSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, GibbsiteHintVeilSettings.maxAllowedComboCount)

        let nanValues = GibbsiteHintVeilSettings(
            durationSeconds: .nan,
            veilSpread: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, GibbsiteHintVeilSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.veilSpread, GibbsiteHintVeilSettings.defaultVeilSpread)
        XCTAssertEqual(nanValues.opacity, GibbsiteHintVeilSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, GibbsiteHintVeilSettings.minAllowedComboCount)
    }

    func testResolvedVeilWhenDisabledOffOrBelowThreshold() {
        let disabled = GibbsiteHintVeilSettings(isEnabled: false, style: .veil)
        XCTAssertFalse(disabled.resolvedVeil(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = GibbsiteHintVeilSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedVeil(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = GibbsiteHintVeilSettings(isEnabled: true, style: .light, minComboCount: 4)
        let belowPlan = settings.resolvedVeil(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.veilSpread.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedVeilAdaptsToReduceMotion() {
        let settings = GibbsiteHintVeilSettings(
            isEnabled: true,
            style: .frost,
            durationSeconds: 1.18,
            veilSpread: 7.8,
            opacity: 0.9,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedVeil(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .light)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.veilSpread, 7.8)
    }

    func testResolvedVeilHandlesNonFiniteAndNegativeZeroScale() {
        let settings = GibbsiteHintVeilSettings(
            isEnabled: true,
            style: .veil,
            durationSeconds: 0.54,
            veilSpread: 6.0,
            opacity: 0.82,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedVeil(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.veilSpread, 12.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedVeil(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.veilSpread, 3.0, accuracy: 0.001)

        let nanPlan = settings.resolvedVeil(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.veilSpread, 6.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedVeil(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.veilSpread, 3.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: GibbsiteHintVeilPreferences.storageKey)
        XCTAssertEqual(preferences.load(), GibbsiteHintVeilSettings())

        let outOfRange = #"{"isEnabled":true,"style":"veil","durationSeconds":25,"veilSpread":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: GibbsiteHintVeilPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .veil)
        XCTAssertEqual(loaded.durationSeconds, GibbsiteHintVeilSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.veilSpread, GibbsiteHintVeilSettings.minVeilSpread)
        XCTAssertEqual(loaded.opacity, GibbsiteHintVeilSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, GibbsiteHintVeilSettings.minAllowedComboCount)
    }
}
