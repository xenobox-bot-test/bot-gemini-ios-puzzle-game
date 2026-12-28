import XCTest
@testable import PuzzleGameCore

final class AxiniteTileVeilPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: AxiniteTileVeilPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "AxiniteTileVeilPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = AxiniteTileVeilPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), AxiniteTileVeilSettings())

        let custom = AxiniteTileVeilSettings(
            isEnabled: true,
            style: .deep,
            durationSeconds: 1.2,
            veilSpan: 8.5,
            opacity: 0.9,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), AxiniteTileVeilSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = AxiniteTileVeilSettings(
            durationSeconds: .infinity,
            veilSpan: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, AxiniteTileVeilSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.veilSpan, AxiniteTileVeilSettings.minVeilSpan)
        XCTAssertEqual(extreme.veilSpan.sign, .plus)
        XCTAssertEqual(extreme.opacity, AxiniteTileVeilSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, AxiniteTileVeilSettings.maxAllowedComboCount)

        let nanValues = AxiniteTileVeilSettings(
            durationSeconds: .nan,
            veilSpan: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, AxiniteTileVeilSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.veilSpan, AxiniteTileVeilSettings.defaultVeilSpan)
        XCTAssertEqual(nanValues.opacity, AxiniteTileVeilSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, AxiniteTileVeilSettings.minAllowedComboCount)
    }

    func testResolvedVeilWhenDisabledOffOrBelowThreshold() {
        let disabled = AxiniteTileVeilSettings(isEnabled: false, style: .veil)
        XCTAssertFalse(disabled.resolvedVeil(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = AxiniteTileVeilSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedVeil(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = AxiniteTileVeilSettings(isEnabled: true, style: .light, minComboCount: 4)
        let belowPlan = settings.resolvedVeil(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.veilSpan.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedVeilAdaptsToReduceMotion() {
        let settings = AxiniteTileVeilSettings(
            isEnabled: true,
            style: .deep,
            durationSeconds: 1.15,
            veilSpan: 7.5,
            opacity: 0.85,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedVeil(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .light)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.veilSpan, 7.5)
    }

    func testResolvedVeilHandlesNonFiniteAndNegativeZeroScale() {
        let settings = AxiniteTileVeilSettings(
            isEnabled: true,
            style: .veil,
            durationSeconds: 0.56,
            veilSpan: 6.0,
            opacity: 0.8,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedVeil(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.veilSpan, 12.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedVeil(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.veilSpan, 3.0, accuracy: 0.001)

        let nanPlan = settings.resolvedVeil(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.veilSpan, 6.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedVeil(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.veilSpan, 3.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: AxiniteTileVeilPreferences.storageKey)
        XCTAssertEqual(preferences.load(), AxiniteTileVeilSettings())

        let outOfRange = #"{"isEnabled":true,"style":"veil","durationSeconds":25,"veilSpan":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: AxiniteTileVeilPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .veil)
        XCTAssertEqual(loaded.durationSeconds, AxiniteTileVeilSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.veilSpan, AxiniteTileVeilSettings.minVeilSpan)
        XCTAssertEqual(loaded.opacity, AxiniteTileVeilSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, AxiniteTileVeilSettings.minAllowedComboCount)
    }
}
