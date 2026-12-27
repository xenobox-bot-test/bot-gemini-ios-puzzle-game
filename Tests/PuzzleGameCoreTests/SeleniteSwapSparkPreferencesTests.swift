import XCTest
@testable import PuzzleGameCore

final class SeleniteSwapSparkPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: SeleniteSwapSparkPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "SeleniteSwapSparkPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = SeleniteSwapSparkPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), SeleniteSwapSparkSettings())

        let custom = SeleniteSwapSparkSettings(
            isEnabled: true,
            style: .stardust,
            sparkCount: 8,
            travelPoints: 24.0,
            fadeDurationMs: 260.0,
            brightness: 0.9,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), SeleniteSwapSparkSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = SeleniteSwapSparkSettings(
            sparkCount: 99,
            travelPoints: .infinity,
            fadeDurationMs: -.infinity,
            brightness: -0.0
        )
        XCTAssertEqual(extreme.sparkCount, SeleniteSwapSparkSettings.maxSparkCount)
        XCTAssertEqual(extreme.travelPoints, SeleniteSwapSparkSettings.maxTravelPoints)
        XCTAssertEqual(extreme.fadeDurationMs, SeleniteSwapSparkSettings.minFadeDurationMs)
        XCTAssertEqual(extreme.brightness, SeleniteSwapSparkSettings.minBrightness)
        XCTAssertEqual(extreme.brightness.sign, .plus)

        let nanValues = SeleniteSwapSparkSettings(
            sparkCount: 0,
            travelPoints: .nan,
            fadeDurationMs: .nan,
            brightness: .nan
        )
        XCTAssertEqual(nanValues.sparkCount, SeleniteSwapSparkSettings.minSparkCount)
        XCTAssertEqual(nanValues.travelPoints, SeleniteSwapSparkSettings.defaultTravelPoints)
        XCTAssertEqual(nanValues.fadeDurationMs, SeleniteSwapSparkSettings.defaultFadeDurationMs)
        XCTAssertEqual(nanValues.brightness, SeleniteSwapSparkSettings.defaultBrightness)
    }

    func testResolvedSparkPlanWhenDisabledOrOff() {
        let disabled = SeleniteSwapSparkSettings(isEnabled: false, style: .twin)
        XCTAssertFalse(disabled.resolvedSparkPlan(swapSpeedScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = SeleniteSwapSparkSettings(isEnabled: true, style: .off)
        let offPlan = offStyle.resolvedSparkPlan(swapSpeedScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(offPlan.isVisible)
        XCTAssertEqual(offPlan.travelPoints.sign, .plus)
    }

    func testResolvedSparkPlanAdaptsToReduceMotion() {
        let settings = SeleniteSwapSparkSettings(
            isEnabled: true,
            style: .stardust,
            sparkCount: 9,
            travelPoints: 30.0,
            fadeDurationMs: 280.0,
            brightness: 0.9,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedSparkPlan(swapSpeedScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .seam)
        XCTAssertEqual(plan.sparkCount, SeleniteSwapSparkSettings.minSparkCount)
        XCTAssertEqual(plan.travelPoints, SeleniteSwapSparkSettings.minTravelPoints)
        XCTAssertEqual(plan.fadeDurationMs, 110.0)
        XCTAssertEqual(plan.brightness, 0.5)
    }

    func testResolvedSparkPlanHandlesNonFiniteAndNegativeZeroScale() {
        let settings = SeleniteSwapSparkSettings(
            isEnabled: true,
            style: .twin,
            sparkCount: 6,
            travelPoints: 20.0,
            fadeDurationMs: 180.0,
            brightness: 0.8,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedSparkPlan(swapSpeedScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.travelPoints, 40.0, accuracy: 0.001)
        XCTAssertEqual(infPlan.brightness, 0.92, accuracy: 0.001)

        let nanPlan = settings.resolvedSparkPlan(swapSpeedScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.travelPoints, 20.0, accuracy: 0.001)
        XCTAssertEqual(nanPlan.brightness, 0.8, accuracy: 0.001)

        let negZeroPlan = settings.resolvedSparkPlan(swapSpeedScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.travelPoints, 10.0, accuracy: 0.001)
        XCTAssertEqual(negZeroPlan.brightness, 0.74, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: SeleniteSwapSparkPreferences.storageKey)
        XCTAssertEqual(preferences.load(), SeleniteSwapSparkSettings())

        let outOfRange = #"{"isEnabled":true,"style":"stardust","sparkCount":99,"travelPoints":-5,"fadeDurationMs":9999,"brightness":5,"respectsReduceMotion":true}"#
        defaults.set(Data(outOfRange.utf8), forKey: SeleniteSwapSparkPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .stardust)
        XCTAssertEqual(loaded.sparkCount, SeleniteSwapSparkSettings.maxSparkCount)
        XCTAssertEqual(loaded.travelPoints, SeleniteSwapSparkSettings.minTravelPoints)
        XCTAssertEqual(loaded.fadeDurationMs, SeleniteSwapSparkSettings.maxFadeDurationMs)
        XCTAssertEqual(loaded.brightness, SeleniteSwapSparkSettings.maxBrightness)
    }
}
