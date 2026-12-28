import XCTest
@testable import PuzzleGameCore

final class KermesiteTileShimmerPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: KermesiteTileShimmerPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "KermesiteTileShimmerPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = KermesiteTileShimmerPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), KermesiteTileShimmerSettings())

        let custom = KermesiteTileShimmerSettings(
            isEnabled: true,
            style: .prism,
            durationSeconds: 1.4,
            shimmerWidth: 4.5,
            opacity: 0.92,
            minComboCount: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), KermesiteTileShimmerSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = KermesiteTileShimmerSettings(
            durationSeconds: .infinity,
            shimmerWidth: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, KermesiteTileShimmerSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.shimmerWidth, KermesiteTileShimmerSettings.minShimmerWidth)
        XCTAssertEqual(extreme.shimmerWidth.sign, .plus)
        XCTAssertEqual(extreme.opacity, KermesiteTileShimmerSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, KermesiteTileShimmerSettings.maxAllowedComboCount)

        let nanValues = KermesiteTileShimmerSettings(
            durationSeconds: .nan,
            shimmerWidth: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, KermesiteTileShimmerSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.shimmerWidth, KermesiteTileShimmerSettings.defaultShimmerWidth)
        XCTAssertEqual(nanValues.opacity, KermesiteTileShimmerSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, KermesiteTileShimmerSettings.minAllowedComboCount)
    }

    func testResolvedShimmerWhenDisabledOffOrBelowThreshold() {
        let disabled = KermesiteTileShimmerSettings(isEnabled: false, style: .bright)
        XCTAssertFalse(disabled.resolvedShimmer(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = KermesiteTileShimmerSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedShimmer(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = KermesiteTileShimmerSettings(isEnabled: true, style: .soft, minComboCount: 4)
        let belowPlan = settings.resolvedShimmer(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.shimmerWidth.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedShimmerAdaptsToReduceMotion() {
        let settings = KermesiteTileShimmerSettings(
            isEnabled: true,
            style: .prism,
            durationSeconds: 1.2,
            shimmerWidth: 4.0,
            opacity: 0.85,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedShimmer(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .soft)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.shimmerWidth, 4.0)
    }

    func testResolvedShimmerHandlesNonFiniteAndNegativeZeroScale() {
        let settings = KermesiteTileShimmerSettings(
            isEnabled: true,
            style: .bright,
            durationSeconds: 0.68,
            shimmerWidth: 4.0,
            opacity: 0.8,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedShimmer(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.shimmerWidth, 8.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedShimmer(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.shimmerWidth, 2.0, accuracy: 0.001)

        let nanPlan = settings.resolvedShimmer(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.shimmerWidth, 4.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedShimmer(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.shimmerWidth, 2.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: KermesiteTileShimmerPreferences.storageKey)
        XCTAssertEqual(preferences.load(), KermesiteTileShimmerSettings())

        let outOfRange = #"{"isEnabled":true,"style":"bright","durationSeconds":25,"shimmerWidth":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: KermesiteTileShimmerPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .bright)
        XCTAssertEqual(loaded.durationSeconds, KermesiteTileShimmerSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.shimmerWidth, KermesiteTileShimmerSettings.minShimmerWidth)
        XCTAssertEqual(loaded.opacity, KermesiteTileShimmerSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, KermesiteTileShimmerSettings.minAllowedComboCount)
    }
}
