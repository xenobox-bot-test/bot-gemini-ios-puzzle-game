import XCTest
@testable import PuzzleGameCore

final class CarnelianChainSparkPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: CarnelianChainSparkPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "CarnelianChainSparkPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = CarnelianChainSparkPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), CarnelianChainSparkSettings())

        let custom = CarnelianChainSparkSettings(
            isEnabled: true,
            style: .comet,
            density: 1.5,
            durationMs: 360.0,
            fadeExponent: 1.8,
            minChainLength: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), CarnelianChainSparkSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = CarnelianChainSparkSettings(
            density: .infinity,
            durationMs: -.infinity,
            fadeExponent: -0.0,
            minChainLength: 99
        )
        XCTAssertEqual(extreme.density, CarnelianChainSparkSettings.maxDensity)
        XCTAssertEqual(extreme.durationMs, CarnelianChainSparkSettings.minDurationMs)
        XCTAssertEqual(extreme.fadeExponent, CarnelianChainSparkSettings.minFadeExponent)
        XCTAssertEqual(extreme.fadeExponent.sign, .plus)
        XCTAssertEqual(extreme.minChainLength, CarnelianChainSparkSettings.maxAllowedChainLength)

        let nanValues = CarnelianChainSparkSettings(
            density: .nan,
            durationMs: .nan,
            fadeExponent: .nan,
            minChainLength: 0
        )
        XCTAssertEqual(nanValues.density, CarnelianChainSparkSettings.defaultDensity)
        XCTAssertEqual(nanValues.durationMs, CarnelianChainSparkSettings.defaultDurationMs)
        XCTAssertEqual(nanValues.fadeExponent, CarnelianChainSparkSettings.defaultFadeExponent)
        XCTAssertEqual(nanValues.minChainLength, CarnelianChainSparkSettings.minAllowedChainLength)
    }

    func testResolvedSparkChainWhenDisabledOffOrBelowMin() {
        let disabled = CarnelianChainSparkSettings(isEnabled: false, style: .arc)
        XCTAssertFalse(disabled.resolvedSparkChain(chainLength: 4, speedMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = CarnelianChainSparkSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedSparkChain(chainLength: 4, speedMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = CarnelianChainSparkSettings(isEnabled: true, style: .trail, minChainLength: 3)
        let belowPlan = settings.resolvedSparkChain(chainLength: 2, speedMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationMs.sign, .plus)
    }

    func testResolvedSparkChainAdaptsToReduceMotion() {
        let settings = CarnelianChainSparkSettings(
            isEnabled: true,
            style: .comet,
            density: 2.0,
            durationMs: 400.0,
            fadeExponent: 2.0,
            minChainLength: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedSparkChain(chainLength: 5, speedMultiplier: 1.0, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .trail)
        XCTAssertEqual(plan.sparkCount, 2)
        XCTAssertEqual(plan.durationMs, 140.0)
        XCTAssertEqual(plan.fadeExponent, 1.0)
    }

    func testResolvedSparkChainHandlesNonFiniteAndNegativeZeroSpeed() {
        let settings = CarnelianChainSparkSettings(
            isEnabled: true,
            style: .arc,
            density: 1.0,
            durationMs: 300.0,
            fadeExponent: 1.4,
            minChainLength: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedSparkChain(chainLength: 4, speedMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.sparkCount, 8)
        XCTAssertEqual(infPlan.durationMs, 120.0, accuracy: 0.001)

        let nanPlan = settings.resolvedSparkChain(chainLength: 4, speedMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.durationMs, 300.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedSparkChain(chainLength: 4, speedMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.durationMs, 600.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: CarnelianChainSparkPreferences.storageKey)
        XCTAssertEqual(preferences.load(), CarnelianChainSparkSettings())

        let outOfRange = #"{"isEnabled":true,"style":"comet","density":99,"durationMs":-10,"fadeExponent":9,"minChainLength":99,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: CarnelianChainSparkPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .comet)
        XCTAssertEqual(loaded.density, CarnelianChainSparkSettings.maxDensity)
        XCTAssertEqual(loaded.durationMs, CarnelianChainSparkSettings.minDurationMs)
        XCTAssertEqual(loaded.fadeExponent, CarnelianChainSparkSettings.maxFadeExponent)
        XCTAssertEqual(loaded.minChainLength, CarnelianChainSparkSettings.maxAllowedChainLength)
    }
}
