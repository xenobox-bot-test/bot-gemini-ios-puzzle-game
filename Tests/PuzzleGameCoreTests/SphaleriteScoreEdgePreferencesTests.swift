import XCTest
@testable import PuzzleGameCore

final class SphaleriteScoreEdgePreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: SphaleriteScoreEdgePreferences!

    override func setUp() {
        super.setUp()
        suiteName = "SphaleriteScoreEdgePreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = SphaleriteScoreEdgePreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), SphaleriteScoreEdgeSettings())

        let custom = SphaleriteScoreEdgeSettings(
            isEnabled: true,
            style: .amber,
            durationSeconds: 1.06,
            edgeWidth: 8.0,
            opacity: 0.92,
            minComboCount: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), SphaleriteScoreEdgeSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = SphaleriteScoreEdgeSettings(
            durationSeconds: .infinity,
            edgeWidth: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, SphaleriteScoreEdgeSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.edgeWidth, SphaleriteScoreEdgeSettings.minEdgeWidth)
        XCTAssertEqual(extreme.edgeWidth.sign, .plus)
        XCTAssertEqual(extreme.opacity, SphaleriteScoreEdgeSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, SphaleriteScoreEdgeSettings.maxAllowedComboCount)

        let nanValues = SphaleriteScoreEdgeSettings(
            durationSeconds: .nan,
            edgeWidth: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, SphaleriteScoreEdgeSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.edgeWidth, SphaleriteScoreEdgeSettings.defaultEdgeWidth)
        XCTAssertEqual(nanValues.opacity, SphaleriteScoreEdgeSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, SphaleriteScoreEdgeSettings.minAllowedComboCount)
    }

    func testResolvedEdgeWhenDisabledOffOrBelowThreshold() {
        let disabled = SphaleriteScoreEdgeSettings(isEnabled: false, style: .edge)
        XCTAssertFalse(disabled.resolvedEdge(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = SphaleriteScoreEdgeSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedEdge(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = SphaleriteScoreEdgeSettings(isEnabled: true, style: .fine, minComboCount: 4)
        let belowPlan = settings.resolvedEdge(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.edgeWidth.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedEdgeAdaptsToReduceMotion() {
        let settings = SphaleriteScoreEdgeSettings(
            isEnabled: true,
            style: .amber,
            durationSeconds: 1.1,
            edgeWidth: 7.2,
            opacity: 0.89,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedEdge(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .fine)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.edgeWidth, 7.2)
    }

    func testResolvedEdgeHandlesNonFiniteAndNegativeZeroScale() {
        let settings = SphaleriteScoreEdgeSettings(
            isEnabled: true,
            style: .edge,
            durationSeconds: 0.48,
            edgeWidth: 5.2,
            opacity: 0.84,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedEdge(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.edgeWidth, 10.4, accuracy: 0.001)

        let negInfPlan = settings.resolvedEdge(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.edgeWidth, 2.6, accuracy: 0.001)

        let nanPlan = settings.resolvedEdge(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.edgeWidth, 5.2, accuracy: 0.001)

        let negZeroPlan = settings.resolvedEdge(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.edgeWidth, 2.6, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: SphaleriteScoreEdgePreferences.storageKey)
        XCTAssertEqual(preferences.load(), SphaleriteScoreEdgeSettings())

        let outOfRange = #"{"isEnabled":true,"style":"edge","durationSeconds":25,"edgeWidth":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: SphaleriteScoreEdgePreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .edge)
        XCTAssertEqual(loaded.durationSeconds, SphaleriteScoreEdgeSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.edgeWidth, SphaleriteScoreEdgeSettings.minEdgeWidth)
        XCTAssertEqual(loaded.opacity, SphaleriteScoreEdgeSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, SphaleriteScoreEdgeSettings.minAllowedComboCount)
    }
}
