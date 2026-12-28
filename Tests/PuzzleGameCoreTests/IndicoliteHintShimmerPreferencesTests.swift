import XCTest
@testable import PuzzleGameCore

final class IndicoliteHintShimmerPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: IndicoliteHintShimmerPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "IndicoliteHintShimmerPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = IndicoliteHintShimmerPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), IndicoliteHintShimmerSettings())

        let custom = IndicoliteHintShimmerSettings(
            isEnabled: true,
            style: .prism,
            durationSeconds: 1.5,
            shimmerWidth: 22.0,
            opacity: 0.88,
            minIdleSeconds: 12,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), IndicoliteHintShimmerSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = IndicoliteHintShimmerSettings(
            durationSeconds: .infinity,
            shimmerWidth: -0.0,
            opacity: -.infinity,
            minIdleSeconds: 999
        )
        XCTAssertEqual(extreme.durationSeconds, IndicoliteHintShimmerSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.shimmerWidth, IndicoliteHintShimmerSettings.minShimmerWidth)
        XCTAssertEqual(extreme.shimmerWidth.sign, .plus)
        XCTAssertEqual(extreme.opacity, IndicoliteHintShimmerSettings.minOpacity)
        XCTAssertEqual(extreme.minIdleSeconds, IndicoliteHintShimmerSettings.maxAllowedIdleSeconds)

        let nanValues = IndicoliteHintShimmerSettings(
            durationSeconds: .nan,
            shimmerWidth: .nan,
            opacity: .nan,
            minIdleSeconds: -4
        )
        XCTAssertEqual(nanValues.durationSeconds, IndicoliteHintShimmerSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.shimmerWidth, IndicoliteHintShimmerSettings.defaultShimmerWidth)
        XCTAssertEqual(nanValues.opacity, IndicoliteHintShimmerSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minIdleSeconds, IndicoliteHintShimmerSettings.minAllowedIdleSeconds)
    }

    func testResolvedShimmerWhenDisabledOffOrBelowThreshold() {
        let disabled = IndicoliteHintShimmerSettings(isEnabled: false, style: .sweep)
        XCTAssertFalse(disabled.resolvedShimmer(idleSeconds: 10, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = IndicoliteHintShimmerSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedShimmer(idleSeconds: 10, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = IndicoliteHintShimmerSettings(isEnabled: true, style: .soft, minIdleSeconds: 8)
        let belowPlan = settings.resolvedShimmer(idleSeconds: 3, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.shimmerWidth.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedShimmerAdaptsToReduceMotion() {
        let settings = IndicoliteHintShimmerSettings(
            isEnabled: true,
            style: .prism,
            durationSeconds: 1.6,
            shimmerWidth: 20.0,
            opacity: 0.85,
            minIdleSeconds: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedShimmer(idleSeconds: 8, scaleMultiplier: 1.8, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .soft)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.shimmerWidth, 20.0)
    }

    func testResolvedShimmerHandlesNonFiniteAndNegativeZeroScale() {
        let settings = IndicoliteHintShimmerSettings(
            isEnabled: true,
            style: .sweep,
            durationSeconds: 0.85,
            shimmerWidth: 16.0,
            opacity: 0.7,
            minIdleSeconds: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedShimmer(idleSeconds: 6, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.shimmerWidth, 32.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedShimmer(idleSeconds: 6, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.shimmerWidth, 8.0, accuracy: 0.001)

        let nanPlan = settings.resolvedShimmer(idleSeconds: 6, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.shimmerWidth, 16.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedShimmer(idleSeconds: 6, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.shimmerWidth, 8.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: IndicoliteHintShimmerPreferences.storageKey)
        XCTAssertEqual(preferences.load(), IndicoliteHintShimmerSettings())

        let outOfRange = #"{"isEnabled":true,"style":"sweep","durationSeconds":40,"shimmerWidth":0.5,"opacity":3,"minIdleSeconds":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: IndicoliteHintShimmerPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .sweep)
        XCTAssertEqual(loaded.durationSeconds, IndicoliteHintShimmerSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.shimmerWidth, IndicoliteHintShimmerSettings.minShimmerWidth)
        XCTAssertEqual(loaded.opacity, IndicoliteHintShimmerSettings.maxOpacity)
        XCTAssertEqual(loaded.minIdleSeconds, IndicoliteHintShimmerSettings.minAllowedIdleSeconds)
    }
}
