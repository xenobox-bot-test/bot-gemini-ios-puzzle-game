import XCTest
@testable import PuzzleGameCore

final class CacoxeniteTileVeilPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: CacoxeniteTileVeilPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "CacoxeniteTileVeilPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = CacoxeniteTileVeilPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), CacoxeniteTileVeilSettings())

        let custom = CacoxeniteTileVeilSettings(
            isEnabled: true,
            style: .amber,
            durationSeconds: 1.28,
            veilDepth: 8.6,
            opacity: 0.91,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), CacoxeniteTileVeilSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = CacoxeniteTileVeilSettings(
            durationSeconds: .infinity,
            veilDepth: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, CacoxeniteTileVeilSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.veilDepth, CacoxeniteTileVeilSettings.minVeilDepth)
        XCTAssertEqual(extreme.veilDepth.sign, .plus)
        XCTAssertEqual(extreme.opacity, CacoxeniteTileVeilSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, CacoxeniteTileVeilSettings.maxAllowedComboCount)

        let nanValues = CacoxeniteTileVeilSettings(
            durationSeconds: .nan,
            veilDepth: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, CacoxeniteTileVeilSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.veilDepth, CacoxeniteTileVeilSettings.defaultVeilDepth)
        XCTAssertEqual(nanValues.opacity, CacoxeniteTileVeilSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, CacoxeniteTileVeilSettings.minAllowedComboCount)
    }

    func testResolvedVeilWhenDisabledOffOrBelowThreshold() {
        let disabled = CacoxeniteTileVeilSettings(isEnabled: false, style: .veil)
        XCTAssertFalse(disabled.resolvedVeil(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = CacoxeniteTileVeilSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedVeil(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = CacoxeniteTileVeilSettings(isEnabled: true, style: .subtle, minComboCount: 4)
        let belowPlan = settings.resolvedVeil(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.veilDepth.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedVeilAdaptsToReduceMotion() {
        let settings = CacoxeniteTileVeilSettings(
            isEnabled: true,
            style: .amber,
            durationSeconds: 1.3,
            veilDepth: 8.2,
            opacity: 0.9,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedVeil(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .subtle)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.veilDepth, 8.2)
    }

    func testResolvedVeilHandlesNonFiniteAndNegativeZeroScale() {
        let settings = CacoxeniteTileVeilSettings(
            isEnabled: true,
            style: .veil,
            durationSeconds: 0.54,
            veilDepth: 6.4,
            opacity: 0.85,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedVeil(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.veilDepth, 12.8, accuracy: 0.001)

        let negInfPlan = settings.resolvedVeil(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.veilDepth, 3.2, accuracy: 0.001)

        let nanPlan = settings.resolvedVeil(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.veilDepth, 6.4, accuracy: 0.001)

        let negZeroPlan = settings.resolvedVeil(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.veilDepth, 3.2, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: CacoxeniteTileVeilPreferences.storageKey)
        XCTAssertEqual(preferences.load(), CacoxeniteTileVeilSettings())

        let outOfRange = #"{"isEnabled":true,"style":"veil","durationSeconds":25,"veilDepth":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: CacoxeniteTileVeilPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .veil)
        XCTAssertEqual(loaded.durationSeconds, CacoxeniteTileVeilSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.veilDepth, CacoxeniteTileVeilSettings.minVeilDepth)
        XCTAssertEqual(loaded.opacity, CacoxeniteTileVeilSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, CacoxeniteTileVeilSettings.minAllowedComboCount)
    }
}
