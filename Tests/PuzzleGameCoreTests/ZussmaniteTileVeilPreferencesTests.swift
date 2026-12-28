import XCTest
@testable import PuzzleGameCore

final class ZussmaniteTileVeilPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: ZussmaniteTileVeilPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "ZussmaniteTileVeilPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = ZussmaniteTileVeilPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), ZussmaniteTileVeilSettings())

        let custom = ZussmaniteTileVeilSettings(
            isEnabled: true,
            style: .dense,
            durationSeconds: 1.15,
            veilDepth: 9.5,
            opacity: 0.9,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), ZussmaniteTileVeilSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = ZussmaniteTileVeilSettings(
            durationSeconds: .infinity,
            veilDepth: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, ZussmaniteTileVeilSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.veilDepth, ZussmaniteTileVeilSettings.minVeilDepth)
        XCTAssertEqual(extreme.veilDepth.sign, .plus)
        XCTAssertEqual(extreme.opacity, ZussmaniteTileVeilSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, ZussmaniteTileVeilSettings.maxAllowedComboCount)

        let nanValues = ZussmaniteTileVeilSettings(
            durationSeconds: .nan,
            veilDepth: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, ZussmaniteTileVeilSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.veilDepth, ZussmaniteTileVeilSettings.defaultVeilDepth)
        XCTAssertEqual(nanValues.opacity, ZussmaniteTileVeilSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, ZussmaniteTileVeilSettings.minAllowedComboCount)
    }

    func testResolvedVeilWhenDisabledOffOrBelowThreshold() {
        let disabled = ZussmaniteTileVeilSettings(isEnabled: false, style: .veil)
        XCTAssertFalse(disabled.resolvedVeil(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = ZussmaniteTileVeilSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedVeil(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = ZussmaniteTileVeilSettings(isEnabled: true, style: .sheer, minComboCount: 4)
        let belowPlan = settings.resolvedVeil(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.veilDepth.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedVeilAdaptsToReduceMotion() {
        let settings = ZussmaniteTileVeilSettings(
            isEnabled: true,
            style: .dense,
            durationSeconds: 1.2,
            veilDepth: 8.5,
            opacity: 0.85,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedVeil(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .sheer)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.veilDepth, 8.5)
    }

    func testResolvedVeilHandlesNonFiniteAndNegativeZeroScale() {
        let settings = ZussmaniteTileVeilSettings(
            isEnabled: true,
            style: .veil,
            durationSeconds: 0.6,
            veilDepth: 8.0,
            opacity: 0.78,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedVeil(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.veilDepth, 16.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedVeil(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.veilDepth, 4.0, accuracy: 0.001)

        let nanPlan = settings.resolvedVeil(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.veilDepth, 8.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedVeil(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.veilDepth, 4.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: ZussmaniteTileVeilPreferences.storageKey)
        XCTAssertEqual(preferences.load(), ZussmaniteTileVeilSettings())

        let outOfRange = #"{"isEnabled":true,"style":"veil","durationSeconds":25,"veilDepth":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: ZussmaniteTileVeilPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .veil)
        XCTAssertEqual(loaded.durationSeconds, ZussmaniteTileVeilSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.veilDepth, ZussmaniteTileVeilSettings.minVeilDepth)
        XCTAssertEqual(loaded.opacity, ZussmaniteTileVeilSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, ZussmaniteTileVeilSettings.minAllowedComboCount)
    }
}
