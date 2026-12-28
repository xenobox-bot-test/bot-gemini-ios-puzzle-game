import XCTest
@testable import PuzzleGameCore

final class ChloriteBoardVeilPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: ChloriteBoardVeilPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "ChloriteBoardVeilPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = ChloriteBoardVeilPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), ChloriteBoardVeilSettings())

        let custom = ChloriteBoardVeilSettings(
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
        XCTAssertEqual(preferences.load(), ChloriteBoardVeilSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = ChloriteBoardVeilSettings(
            durationSeconds: .infinity,
            veilSpan: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, ChloriteBoardVeilSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.veilSpan, ChloriteBoardVeilSettings.minVeilSpan)
        XCTAssertEqual(extreme.veilSpan.sign, .plus)
        XCTAssertEqual(extreme.opacity, ChloriteBoardVeilSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, ChloriteBoardVeilSettings.maxAllowedComboCount)

        let nanValues = ChloriteBoardVeilSettings(
            durationSeconds: .nan,
            veilSpan: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, ChloriteBoardVeilSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.veilSpan, ChloriteBoardVeilSettings.defaultVeilSpan)
        XCTAssertEqual(nanValues.opacity, ChloriteBoardVeilSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, ChloriteBoardVeilSettings.minAllowedComboCount)
    }

    func testResolvedVeilWhenDisabledOffOrBelowThreshold() {
        let disabled = ChloriteBoardVeilSettings(isEnabled: false, style: .veil)
        XCTAssertFalse(disabled.resolvedVeil(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = ChloriteBoardVeilSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedVeil(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = ChloriteBoardVeilSettings(isEnabled: true, style: .light, minComboCount: 4)
        let belowPlan = settings.resolvedVeil(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.veilSpan.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedVeilAdaptsToReduceMotion() {
        let settings = ChloriteBoardVeilSettings(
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
        let settings = ChloriteBoardVeilSettings(
            isEnabled: true,
            style: .veil,
            durationSeconds: 0.58,
            veilSpan: 6.0,
            opacity: 0.78,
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
        defaults.set(Data("corrupt".utf8), forKey: ChloriteBoardVeilPreferences.storageKey)
        XCTAssertEqual(preferences.load(), ChloriteBoardVeilSettings())

        let outOfRange = #"{"isEnabled":true,"style":"veil","durationSeconds":25,"veilSpan":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: ChloriteBoardVeilPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .veil)
        XCTAssertEqual(loaded.durationSeconds, ChloriteBoardVeilSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.veilSpan, ChloriteBoardVeilSettings.minVeilSpan)
        XCTAssertEqual(loaded.opacity, ChloriteBoardVeilSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, ChloriteBoardVeilSettings.minAllowedComboCount)
    }
}
