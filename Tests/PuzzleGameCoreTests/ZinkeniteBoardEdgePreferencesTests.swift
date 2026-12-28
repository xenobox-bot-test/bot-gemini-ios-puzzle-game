import XCTest
@testable import PuzzleGameCore

final class ZinkeniteBoardEdgePreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: ZinkeniteBoardEdgePreferences!

    override func setUp() {
        super.setUp()
        suiteName = "ZinkeniteBoardEdgePreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = ZinkeniteBoardEdgePreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), ZinkeniteBoardEdgeSettings())

        let custom = ZinkeniteBoardEdgeSettings(
            isEnabled: true,
            style: .bold,
            durationSeconds: 1.4,
            edgeWidth: 4.5,
            opacity: 0.92,
            minComboCount: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), ZinkeniteBoardEdgeSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = ZinkeniteBoardEdgeSettings(
            durationSeconds: .infinity,
            edgeWidth: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, ZinkeniteBoardEdgeSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.edgeWidth, ZinkeniteBoardEdgeSettings.minEdgeWidth)
        XCTAssertEqual(extreme.edgeWidth.sign, .plus)
        XCTAssertEqual(extreme.opacity, ZinkeniteBoardEdgeSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, ZinkeniteBoardEdgeSettings.maxAllowedComboCount)

        let nanValues = ZinkeniteBoardEdgeSettings(
            durationSeconds: .nan,
            edgeWidth: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, ZinkeniteBoardEdgeSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.edgeWidth, ZinkeniteBoardEdgeSettings.defaultEdgeWidth)
        XCTAssertEqual(nanValues.opacity, ZinkeniteBoardEdgeSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, ZinkeniteBoardEdgeSettings.minAllowedComboCount)
    }

    func testResolvedEdgeWhenDisabledOffOrBelowThreshold() {
        let disabled = ZinkeniteBoardEdgeSettings(isEnabled: false, style: .crisp)
        XCTAssertFalse(disabled.resolvedEdge(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = ZinkeniteBoardEdgeSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedEdge(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = ZinkeniteBoardEdgeSettings(isEnabled: true, style: .hairline, minComboCount: 4)
        let belowPlan = settings.resolvedEdge(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.edgeWidth.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedEdgeAdaptsToReduceMotion() {
        let settings = ZinkeniteBoardEdgeSettings(
            isEnabled: true,
            style: .bold,
            durationSeconds: 1.2,
            edgeWidth: 4.0,
            opacity: 0.85,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedEdge(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .hairline)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.edgeWidth, 4.0)
    }

    func testResolvedEdgeHandlesNonFiniteAndNegativeZeroScale() {
        let settings = ZinkeniteBoardEdgeSettings(
            isEnabled: true,
            style: .crisp,
            durationSeconds: 0.68,
            edgeWidth: 4.0,
            opacity: 0.8,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedEdge(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.edgeWidth, 8.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedEdge(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.edgeWidth, 2.0, accuracy: 0.001)

        let nanPlan = settings.resolvedEdge(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.edgeWidth, 4.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedEdge(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.edgeWidth, 2.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: ZinkeniteBoardEdgePreferences.storageKey)
        XCTAssertEqual(preferences.load(), ZinkeniteBoardEdgeSettings())

        let outOfRange = #"{"isEnabled":true,"style":"crisp","durationSeconds":25,"edgeWidth":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: ZinkeniteBoardEdgePreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .crisp)
        XCTAssertEqual(loaded.durationSeconds, ZinkeniteBoardEdgeSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.edgeWidth, ZinkeniteBoardEdgeSettings.minEdgeWidth)
        XCTAssertEqual(loaded.opacity, ZinkeniteBoardEdgeSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, ZinkeniteBoardEdgeSettings.minAllowedComboCount)
    }
}
