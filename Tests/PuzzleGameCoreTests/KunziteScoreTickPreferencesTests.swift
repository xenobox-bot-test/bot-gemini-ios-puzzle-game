import XCTest
@testable import PuzzleGameCore

final class KunziteScoreTickPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: KunziteScoreTickPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "KunziteScoreTickPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = KunziteScoreTickPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), KunziteScoreTickSettings())

        let custom = KunziteScoreTickSettings(
            isEnabled: true,
            style: .odometer,
            stepIntervalMs: 40.0,
            maxDurationMs: 600.0,
            emphasisScale: 1.25,
            respectsReduceMotion: false,
            triggersSoftTick: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), KunziteScoreTickSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = KunziteScoreTickSettings(
            stepIntervalMs: .infinity,
            maxDurationMs: -.infinity,
            emphasisScale: -0.0
        )
        XCTAssertEqual(extreme.stepIntervalMs, KunziteScoreTickSettings.maxStepIntervalMs)
        XCTAssertEqual(extreme.maxDurationMs, KunziteScoreTickSettings.minMaxDurationMs)
        XCTAssertEqual(extreme.emphasisScale, KunziteScoreTickSettings.minEmphasisScale)
        XCTAssertEqual(extreme.emphasisScale.sign, .plus)

        let nanValues = KunziteScoreTickSettings(
            stepIntervalMs: .nan,
            maxDurationMs: .nan,
            emphasisScale: .nan
        )
        XCTAssertEqual(nanValues.stepIntervalMs, KunziteScoreTickSettings.defaultStepIntervalMs)
        XCTAssertEqual(nanValues.maxDurationMs, KunziteScoreTickSettings.defaultMaxDurationMs)
        XCTAssertEqual(nanValues.emphasisScale, KunziteScoreTickSettings.defaultEmphasisScale)
    }

    func testResolvedTickPlanWhenDisabledInstantOrZeroDelta() {
        let disabled = KunziteScoreTickSettings(isEnabled: false, style: .roll)
        XCTAssertEqual(disabled.resolvedTickPlan(scoreDelta: 50, tempoScale: 1.0, isReduceMotionEnabled: false).style, .instant)

        let instant = KunziteScoreTickSettings(isEnabled: true, style: .instant)
        XCTAssertEqual(instant.resolvedTickPlan(scoreDelta: 50, tempoScale: 1.0, isReduceMotionEnabled: false).stepCount, 1)

        let zeroPlan = KunziteScoreTickSettings().resolvedTickPlan(scoreDelta: 0, tempoScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertEqual(zeroPlan.style, .instant)
        XCTAssertEqual(zeroPlan.stepIntervalMs.sign, .plus)
    }

    func testResolvedTickPlanAdaptsToReduceMotion() {
        let settings = KunziteScoreTickSettings(
            isEnabled: true,
            style: .odometer,
            stepIntervalMs: 32.0,
            maxDurationMs: 500.0,
            emphasisScale: 1.2,
            respectsReduceMotion: true,
            triggersSoftTick: true
        )
        let plan = settings.resolvedTickPlan(scoreDelta: 100, tempoScale: 1.0, isReduceMotionEnabled: true)
        XCTAssertEqual(plan.style, .instant)
        XCTAssertEqual(plan.stepCount, 1)
        XCTAssertEqual(plan.totalDurationMs, 0.0)
        XCTAssertEqual(plan.emphasisScale, 1.0)
        XCTAssertTrue(plan.triggersSoftTick)
    }

    func testResolvedTickPlanHandlesNonFiniteAndNegativeZeroTempo() {
        let settings = KunziteScoreTickSettings(
            isEnabled: true,
            style: .stepBurst,
            stepIntervalMs: 40.0,
            maxDurationMs: 480.0,
            emphasisScale: 1.15,
            respectsReduceMotion: false,
            triggersSoftTick: true
        )
        let infPlan = settings.resolvedTickPlan(scoreDelta: 50, tempoScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.stepIntervalMs, 20.0, accuracy: 0.001)
        XCTAssertEqual(infPlan.stepCount, 10)
        XCTAssertEqual(infPlan.totalDurationMs, 200.0, accuracy: 0.001)

        let nanPlan = settings.resolvedTickPlan(scoreDelta: 50, tempoScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.stepIntervalMs, 40.0, accuracy: 0.001)
        XCTAssertEqual(nanPlan.stepCount, 10)

        let negZeroPlan = settings.resolvedTickPlan(scoreDelta: 50, tempoScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.stepIntervalMs, 80.0, accuracy: 0.001)
        XCTAssertEqual(negZeroPlan.stepCount, 6)
        XCTAssertEqual(negZeroPlan.totalDurationMs, 480.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: KunziteScoreTickPreferences.storageKey)
        XCTAssertEqual(preferences.load(), KunziteScoreTickSettings())

        let outOfRange = #"{"isEnabled":true,"style":"odometer","stepIntervalMs":999,"maxDurationMs":-5,"emphasisScale":5,"respectsReduceMotion":true,"triggersSoftTick":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: KunziteScoreTickPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .odometer)
        XCTAssertEqual(loaded.stepIntervalMs, KunziteScoreTickSettings.maxStepIntervalMs)
        XCTAssertEqual(loaded.maxDurationMs, KunziteScoreTickSettings.minMaxDurationMs)
        XCTAssertEqual(loaded.emphasisScale, KunziteScoreTickSettings.maxEmphasisScale)
    }
}
