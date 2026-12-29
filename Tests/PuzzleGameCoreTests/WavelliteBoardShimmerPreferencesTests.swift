import XCTest
@testable import PuzzleGameCore

final class WavelliteBoardShimmerPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: WavelliteBoardShimmerPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "WavelliteBoardShimmerPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = WavelliteBoardShimmerPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), WavelliteBoardShimmerSettings())

        let custom = WavelliteBoardShimmerSettings(
            isEnabled: true,
            style: .jade,
            durationSeconds: 1.18,
            shimmerSpan: 8.8,
            opacity: 0.93,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), WavelliteBoardShimmerSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = WavelliteBoardShimmerSettings(
            durationSeconds: .infinity,
            shimmerSpan: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, WavelliteBoardShimmerSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.shimmerSpan, WavelliteBoardShimmerSettings.minShimmerSpan)
        XCTAssertEqual(extreme.shimmerSpan.sign, .plus)
        XCTAssertEqual(extreme.opacity, WavelliteBoardShimmerSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, WavelliteBoardShimmerSettings.maxAllowedComboCount)

        let nanValues = WavelliteBoardShimmerSettings(
            durationSeconds: .nan,
            shimmerSpan: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, WavelliteBoardShimmerSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.shimmerSpan, WavelliteBoardShimmerSettings.defaultShimmerSpan)
        XCTAssertEqual(nanValues.opacity, WavelliteBoardShimmerSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, WavelliteBoardShimmerSettings.minAllowedComboCount)
    }

    func testResolvedShimmerWhenDisabledOffOrBelowThreshold() {
        let disabled = WavelliteBoardShimmerSettings(isEnabled: false, style: .shimmer)
        XCTAssertFalse(disabled.resolvedShimmer(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = WavelliteBoardShimmerSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedShimmer(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = WavelliteBoardShimmerSettings(isEnabled: true, style: .soft, minComboCount: 4)
        let belowPlan = settings.resolvedShimmer(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.shimmerSpan.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedShimmerAdaptsToReduceMotion() {
        let settings = WavelliteBoardShimmerSettings(
            isEnabled: true,
            style: .jade,
            durationSeconds: 1.24,
            shimmerSpan: 8.2,
            opacity: 0.91,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedShimmer(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .soft)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.shimmerSpan, 8.2)
    }

    func testResolvedShimmerHandlesNonFiniteAndNegativeZeroScale() {
        let settings = WavelliteBoardShimmerSettings(
            isEnabled: true,
            style: .shimmer,
            durationSeconds: 0.54,
            shimmerSpan: 6.4,
            opacity: 0.87,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedShimmer(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.shimmerSpan, 12.8, accuracy: 0.001)

        let negInfPlan = settings.resolvedShimmer(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.shimmerSpan, 3.2, accuracy: 0.001)

        let nanPlan = settings.resolvedShimmer(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.shimmerSpan, 6.4, accuracy: 0.001)

        let negZeroPlan = settings.resolvedShimmer(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.shimmerSpan, 3.2, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: WavelliteBoardShimmerPreferences.storageKey)
        XCTAssertEqual(preferences.load(), WavelliteBoardShimmerSettings())

        let outOfRange = #"{"isEnabled":true,"style":"shimmer","durationSeconds":25,"shimmerSpan":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: WavelliteBoardShimmerPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .shimmer)
        XCTAssertEqual(loaded.durationSeconds, WavelliteBoardShimmerSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.shimmerSpan, WavelliteBoardShimmerSettings.minShimmerSpan)
        XCTAssertEqual(loaded.opacity, WavelliteBoardShimmerSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, WavelliteBoardShimmerSettings.minAllowedComboCount)
    }
}
