import XCTest
@testable import PuzzleGameCore

final class MilleriteTileVeilPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: MilleriteTileVeilPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "MilleriteTileVeilPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = MilleriteTileVeilPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), MilleriteTileVeilSettings())

        let custom = MilleriteTileVeilSettings(
            isEnabled: true,
            style: .brass,
            durationSeconds: 1.0,
            veilDepth: 7.8,
            opacity: 0.86,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), MilleriteTileVeilSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = MilleriteTileVeilSettings(
            durationSeconds: .infinity,
            veilDepth: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, MilleriteTileVeilSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.veilDepth, MilleriteTileVeilSettings.minVeilDepth)
        XCTAssertEqual(extreme.veilDepth.sign, .plus)
        XCTAssertEqual(extreme.opacity, MilleriteTileVeilSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, MilleriteTileVeilSettings.maxAllowedComboCount)

        let nanValues = MilleriteTileVeilSettings(
            durationSeconds: .nan,
            veilDepth: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, MilleriteTileVeilSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.veilDepth, MilleriteTileVeilSettings.defaultVeilDepth)
        XCTAssertEqual(nanValues.opacity, MilleriteTileVeilSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, MilleriteTileVeilSettings.minAllowedComboCount)
    }

    func testResolvedVeilWhenDisabledOffOrBelowThreshold() {
        let disabled = MilleriteTileVeilSettings(isEnabled: false, style: .veil)
        XCTAssertFalse(disabled.resolvedVeil(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = MilleriteTileVeilSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedVeil(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = MilleriteTileVeilSettings(isEnabled: true, style: .fine, minComboCount: 4)
        let belowPlan = settings.resolvedVeil(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.veilDepth.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedVeilAdaptsToReduceMotion() {
        let settings = MilleriteTileVeilSettings(
            isEnabled: true,
            style: .brass,
            durationSeconds: 1.04,
            veilDepth: 6.8,
            opacity: 0.84,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedVeil(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .fine)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.veilDepth, 6.8)
    }

    func testResolvedVeilHandlesNonFiniteAndNegativeZeroScale() {
        let settings = MilleriteTileVeilSettings(
            isEnabled: true,
            style: .veil,
            durationSeconds: 0.46,
            veilDepth: 5.0,
            opacity: 0.76,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedVeil(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.veilDepth, 10.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedVeil(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.veilDepth, 2.5, accuracy: 0.001)

        let nanPlan = settings.resolvedVeil(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.veilDepth, 5.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedVeil(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.veilDepth, 2.5, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: MilleriteTileVeilPreferences.storageKey)
        XCTAssertEqual(preferences.load(), MilleriteTileVeilSettings())

        let outOfRange = #"{"isEnabled":true,"style":"veil","durationSeconds":25,"veilDepth":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: MilleriteTileVeilPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .veil)
        XCTAssertEqual(loaded.durationSeconds, MilleriteTileVeilSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.veilDepth, MilleriteTileVeilSettings.minVeilDepth)
        XCTAssertEqual(loaded.opacity, MilleriteTileVeilSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, MilleriteTileVeilSettings.minAllowedComboCount)
    }
}
