import XCTest
@testable import PuzzleGameCore

final class LeuciteComboEdgePreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: LeuciteComboEdgePreferences!

    override func setUp() {
        super.setUp()
        suiteName = "LeuciteComboEdgePreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = LeuciteComboEdgePreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), LeuciteComboEdgeSettings())

        let custom = LeuciteComboEdgeSettings(
            isEnabled: true,
            style: .quartz,
            durationSeconds: 1.16,
            edgeRadius: 9.2,
            opacity: 0.92,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), LeuciteComboEdgeSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = LeuciteComboEdgeSettings(
            durationSeconds: .infinity,
            edgeRadius: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, LeuciteComboEdgeSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.edgeRadius, LeuciteComboEdgeSettings.minEdgeRadius)
        XCTAssertEqual(extreme.edgeRadius.sign, .plus)
        XCTAssertEqual(extreme.opacity, LeuciteComboEdgeSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, LeuciteComboEdgeSettings.maxAllowedComboCount)

        let nanValues = LeuciteComboEdgeSettings(
            durationSeconds: .nan,
            edgeRadius: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, LeuciteComboEdgeSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.edgeRadius, LeuciteComboEdgeSettings.defaultEdgeRadius)
        XCTAssertEqual(nanValues.opacity, LeuciteComboEdgeSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, LeuciteComboEdgeSettings.minAllowedComboCount)
    }

    func testResolvedEdgeWhenDisabledOffOrBelowThreshold() {
        let disabled = LeuciteComboEdgeSettings(isEnabled: false, style: .edge)
        XCTAssertFalse(disabled.resolvedEdge(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = LeuciteComboEdgeSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedEdge(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = LeuciteComboEdgeSettings(isEnabled: true, style: .subtle, minComboCount: 4)
        let belowPlan = settings.resolvedEdge(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.edgeRadius.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedEdgeAdaptsToReduceMotion() {
        let settings = LeuciteComboEdgeSettings(
            isEnabled: true,
            style: .quartz,
            durationSeconds: 1.2,
            edgeRadius: 8.2,
            opacity: 0.9,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedEdge(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .subtle)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.edgeRadius, 8.2)
    }

    func testResolvedEdgeHandlesNonFiniteAndNegativeZeroScale() {
        let settings = LeuciteComboEdgeSettings(
            isEnabled: true,
            style: .edge,
            durationSeconds: 0.56,
            edgeRadius: 6.2,
            opacity: 0.84,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedEdge(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.edgeRadius, 12.4, accuracy: 0.001)

        let negInfPlan = settings.resolvedEdge(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.edgeRadius, 3.1, accuracy: 0.001)

        let nanPlan = settings.resolvedEdge(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.edgeRadius, 6.2, accuracy: 0.001)

        let negZeroPlan = settings.resolvedEdge(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.edgeRadius, 3.1, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: LeuciteComboEdgePreferences.storageKey)
        XCTAssertEqual(preferences.load(), LeuciteComboEdgeSettings())

        let outOfRange = #"{"isEnabled":true,"style":"edge","durationSeconds":25,"edgeRadius":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: LeuciteComboEdgePreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .edge)
        XCTAssertEqual(loaded.durationSeconds, LeuciteComboEdgeSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.edgeRadius, LeuciteComboEdgeSettings.minEdgeRadius)
        XCTAssertEqual(loaded.opacity, LeuciteComboEdgeSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, LeuciteComboEdgeSettings.minAllowedComboCount)
    }
}
