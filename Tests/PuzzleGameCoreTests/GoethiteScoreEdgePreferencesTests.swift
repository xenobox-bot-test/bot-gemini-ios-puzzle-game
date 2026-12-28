import XCTest
@testable import PuzzleGameCore

final class GoethiteScoreEdgePreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: GoethiteScoreEdgePreferences!

    override func setUp() {
        super.setUp()
        suiteName = "GoethiteScoreEdgePreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = GoethiteScoreEdgePreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), GoethiteScoreEdgeSettings())

        let custom = GoethiteScoreEdgeSettings(
            isEnabled: true,
            style: .ochre,
            durationSeconds: 1.1,
            edgeThickness: 8.6,
            opacity: 0.9,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), GoethiteScoreEdgeSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = GoethiteScoreEdgeSettings(
            durationSeconds: .infinity,
            edgeThickness: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, GoethiteScoreEdgeSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.edgeThickness, GoethiteScoreEdgeSettings.minEdgeThickness)
        XCTAssertEqual(extreme.edgeThickness.sign, .plus)
        XCTAssertEqual(extreme.opacity, GoethiteScoreEdgeSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, GoethiteScoreEdgeSettings.maxAllowedComboCount)

        let nanValues = GoethiteScoreEdgeSettings(
            durationSeconds: .nan,
            edgeThickness: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, GoethiteScoreEdgeSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.edgeThickness, GoethiteScoreEdgeSettings.defaultEdgeThickness)
        XCTAssertEqual(nanValues.opacity, GoethiteScoreEdgeSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, GoethiteScoreEdgeSettings.minAllowedComboCount)
    }

    func testResolvedEdgeWhenDisabledOffOrBelowThreshold() {
        let disabled = GoethiteScoreEdgeSettings(isEnabled: false, style: .edge)
        XCTAssertFalse(disabled.resolvedEdge(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = GoethiteScoreEdgeSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedEdge(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = GoethiteScoreEdgeSettings(isEnabled: true, style: .soft, minComboCount: 4)
        let belowPlan = settings.resolvedEdge(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.edgeThickness.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedEdgeAdaptsToReduceMotion() {
        let settings = GoethiteScoreEdgeSettings(
            isEnabled: true,
            style: .ochre,
            durationSeconds: 1.14,
            edgeThickness: 7.6,
            opacity: 0.88,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedEdge(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .soft)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.edgeThickness, 7.6)
    }

    func testResolvedEdgeHandlesNonFiniteAndNegativeZeroScale() {
        let settings = GoethiteScoreEdgeSettings(
            isEnabled: true,
            style: .edge,
            durationSeconds: 0.52,
            edgeThickness: 5.8,
            opacity: 0.80,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedEdge(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.edgeThickness, 11.6, accuracy: 0.001)

        let negInfPlan = settings.resolvedEdge(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.edgeThickness, 2.9, accuracy: 0.001)

        let nanPlan = settings.resolvedEdge(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.edgeThickness, 5.8, accuracy: 0.001)

        let negZeroPlan = settings.resolvedEdge(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.edgeThickness, 2.9, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: GoethiteScoreEdgePreferences.storageKey)
        XCTAssertEqual(preferences.load(), GoethiteScoreEdgeSettings())

        let outOfRange = #"{"isEnabled":true,"style":"edge","durationSeconds":25,"edgeThickness":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: GoethiteScoreEdgePreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .edge)
        XCTAssertEqual(loaded.durationSeconds, GoethiteScoreEdgeSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.edgeThickness, GoethiteScoreEdgeSettings.minEdgeThickness)
        XCTAssertEqual(loaded.opacity, GoethiteScoreEdgeSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, GoethiteScoreEdgeSettings.minAllowedComboCount)
    }
}
