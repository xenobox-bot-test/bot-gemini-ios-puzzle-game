import XCTest
@testable import PuzzleGameCore

final class PyrrhotiteTileEdgePreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: PyrrhotiteTileEdgePreferences!

    override func setUp() {
        super.setUp()
        suiteName = "PyrrhotiteTileEdgePreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = PyrrhotiteTileEdgePreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), PyrrhotiteTileEdgeSettings())

        let custom = PyrrhotiteTileEdgeSettings(
            isEnabled: true,
            style: .bronze,
            durationSeconds: 1.08,
            edgeWidth: 8.4,
            opacity: 0.94,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), PyrrhotiteTileEdgeSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = PyrrhotiteTileEdgeSettings(
            durationSeconds: .infinity,
            edgeWidth: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, PyrrhotiteTileEdgeSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.edgeWidth, PyrrhotiteTileEdgeSettings.minEdgeWidth)
        XCTAssertEqual(extreme.edgeWidth.sign, .plus)
        XCTAssertEqual(extreme.opacity, PyrrhotiteTileEdgeSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, PyrrhotiteTileEdgeSettings.maxAllowedComboCount)

        let nanValues = PyrrhotiteTileEdgeSettings(
            durationSeconds: .nan,
            edgeWidth: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, PyrrhotiteTileEdgeSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.edgeWidth, PyrrhotiteTileEdgeSettings.defaultEdgeWidth)
        XCTAssertEqual(nanValues.opacity, PyrrhotiteTileEdgeSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, PyrrhotiteTileEdgeSettings.minAllowedComboCount)
    }

    func testResolvedEdgeWhenDisabledOffOrBelowThreshold() {
        let disabled = PyrrhotiteTileEdgeSettings(isEnabled: false, style: .edge)
        XCTAssertFalse(disabled.resolvedEdge(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = PyrrhotiteTileEdgeSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedEdge(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = PyrrhotiteTileEdgeSettings(isEnabled: true, style: .crisp, minComboCount: 4)
        let belowPlan = settings.resolvedEdge(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.edgeWidth.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedEdgeAdaptsToReduceMotion() {
        let settings = PyrrhotiteTileEdgeSettings(
            isEnabled: true,
            style: .bronze,
            durationSeconds: 1.1,
            edgeWidth: 7.4,
            opacity: 0.9,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedEdge(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .crisp)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.edgeWidth, 7.4)
    }

    func testResolvedEdgeHandlesNonFiniteAndNegativeZeroScale() {
        let settings = PyrrhotiteTileEdgeSettings(
            isEnabled: true,
            style: .edge,
            durationSeconds: 0.48,
            edgeWidth: 5.6,
            opacity: 0.86,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedEdge(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.edgeWidth, 11.2, accuracy: 0.001)

        let negInfPlan = settings.resolvedEdge(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.edgeWidth, 2.8, accuracy: 0.001)

        let nanPlan = settings.resolvedEdge(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.edgeWidth, 5.6, accuracy: 0.001)

        let negZeroPlan = settings.resolvedEdge(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.edgeWidth, 2.8, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: PyrrhotiteTileEdgePreferences.storageKey)
        XCTAssertEqual(preferences.load(), PyrrhotiteTileEdgeSettings())

        let outOfRange = #"{"isEnabled":true,"style":"edge","durationSeconds":25,"edgeWidth":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: PyrrhotiteTileEdgePreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .edge)
        XCTAssertEqual(loaded.durationSeconds, PyrrhotiteTileEdgeSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.edgeWidth, PyrrhotiteTileEdgeSettings.minEdgeWidth)
        XCTAssertEqual(loaded.opacity, PyrrhotiteTileEdgeSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, PyrrhotiteTileEdgeSettings.minAllowedComboCount)
    }
}
