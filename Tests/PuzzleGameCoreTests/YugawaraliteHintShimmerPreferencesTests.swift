import XCTest
@testable import PuzzleGameCore

final class YugawaraliteHintShimmerPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: YugawaraliteHintShimmerPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "YugawaraliteHintShimmerPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = YugawaraliteHintShimmerPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), YugawaraliteHintShimmerSettings())

        let custom = YugawaraliteHintShimmerSettings(
            isEnabled: true,
            style: .bright,
            durationSeconds: 1.15,
            shimmerWidth: 8.5,
            opacity: 0.92,
            minComboCount: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), YugawaraliteHintShimmerSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = YugawaraliteHintShimmerSettings(
            durationSeconds: .infinity,
            shimmerWidth: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, YugawaraliteHintShimmerSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.shimmerWidth, YugawaraliteHintShimmerSettings.minShimmerWidth)
        XCTAssertEqual(extreme.shimmerWidth.sign, .plus)
        XCTAssertEqual(extreme.opacity, YugawaraliteHintShimmerSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, YugawaraliteHintShimmerSettings.maxAllowedComboCount)

        let nanValues = YugawaraliteHintShimmerSettings(
            durationSeconds: .nan,
            shimmerWidth: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, YugawaraliteHintShimmerSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.shimmerWidth, YugawaraliteHintShimmerSettings.defaultShimmerWidth)
        XCTAssertEqual(nanValues.opacity, YugawaraliteHintShimmerSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, YugawaraliteHintShimmerSettings.minAllowedComboCount)
    }

    func testResolvedShimmerWhenDisabledOffOrBelowThreshold() {
        let disabled = YugawaraliteHintShimmerSettings(isEnabled: false, style: .shimmer)
        XCTAssertFalse(disabled.resolvedShimmer(comboCount: 6, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = YugawaraliteHintShimmerSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedShimmer(comboCount: 6, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = YugawaraliteHintShimmerSettings(isEnabled: true, style: .calm, minComboCount: 5)
        let belowPlan = settings.resolvedShimmer(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.shimmerWidth.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedShimmerAdaptsToReduceMotion() {
        let settings = YugawaraliteHintShimmerSettings(
            isEnabled: true,
            style: .bright,
            durationSeconds: 1.2,
            shimmerWidth: 7.5,
            opacity: 0.85,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedShimmer(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .calm)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.shimmerWidth, 7.5)
    }

    func testResolvedShimmerHandlesNonFiniteAndNegativeZeroScale() {
        let settings = YugawaraliteHintShimmerSettings(
            isEnabled: true,
            style: .shimmer,
            durationSeconds: 0.58,
            shimmerWidth: 6.0,
            opacity: 0.84,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedShimmer(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.shimmerWidth, 12.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedShimmer(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.shimmerWidth, 3.0, accuracy: 0.001)

        let nanPlan = settings.resolvedShimmer(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.shimmerWidth, 6.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedShimmer(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.shimmerWidth, 3.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: YugawaraliteHintShimmerPreferences.storageKey)
        XCTAssertEqual(preferences.load(), YugawaraliteHintShimmerSettings())

        let outOfRange = #"{"isEnabled":true,"style":"shimmer","durationSeconds":25,"shimmerWidth":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: YugawaraliteHintShimmerPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .shimmer)
        XCTAssertEqual(loaded.durationSeconds, YugawaraliteHintShimmerSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.shimmerWidth, YugawaraliteHintShimmerSettings.minShimmerWidth)
        XCTAssertEqual(loaded.opacity, YugawaraliteHintShimmerSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, YugawaraliteHintShimmerSettings.minAllowedComboCount)
    }
}
