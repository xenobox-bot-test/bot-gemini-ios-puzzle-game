import XCTest
@testable import PuzzleGameCore

final class ChromiteMatchEdgePreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: ChromiteMatchEdgePreferences!

    override func setUp() {
        super.setUp()
        suiteName = "ChromiteMatchEdgePreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = ChromiteMatchEdgePreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), ChromiteMatchEdgeSettings())

        let custom = ChromiteMatchEdgeSettings(
            isEnabled: true,
            style: .crisp,
            durationSeconds: 1.3,
            edgeWidth: 10.5,
            opacity: 0.92,
            minComboCount: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), ChromiteMatchEdgeSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = ChromiteMatchEdgeSettings(
            durationSeconds: .infinity,
            edgeWidth: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, ChromiteMatchEdgeSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.edgeWidth, ChromiteMatchEdgeSettings.minEdgeWidth)
        XCTAssertEqual(extreme.edgeWidth.sign, .plus)
        XCTAssertEqual(extreme.opacity, ChromiteMatchEdgeSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, ChromiteMatchEdgeSettings.maxAllowedComboCount)

        let nanValues = ChromiteMatchEdgeSettings(
            durationSeconds: .nan,
            edgeWidth: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, ChromiteMatchEdgeSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.edgeWidth, ChromiteMatchEdgeSettings.defaultEdgeWidth)
        XCTAssertEqual(nanValues.opacity, ChromiteMatchEdgeSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, ChromiteMatchEdgeSettings.minAllowedComboCount)
    }

    func testResolvedEdgeWhenDisabledOffOrBelowThreshold() {
        let disabled = ChromiteMatchEdgeSettings(isEnabled: false, style: .edge)
        XCTAssertFalse(disabled.resolvedEdge(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = ChromiteMatchEdgeSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedEdge(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = ChromiteMatchEdgeSettings(isEnabled: true, style: .subtle, minComboCount: 4)
        let belowPlan = settings.resolvedEdge(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.edgeWidth.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedEdgeAdaptsToReduceMotion() {
        let settings = ChromiteMatchEdgeSettings(
            isEnabled: true,
            style: .crisp,
            durationSeconds: 1.25,
            edgeWidth: 8.5,
            opacity: 0.88,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedEdge(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .subtle)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.edgeWidth, 8.5)
    }

    func testResolvedEdgeHandlesNonFiniteAndNegativeZeroScale() {
        let settings = ChromiteMatchEdgeSettings(
            isEnabled: true,
            style: .edge,
            durationSeconds: 0.66,
            edgeWidth: 6.0,
            opacity: 0.84,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedEdge(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.edgeWidth, 12.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedEdge(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.edgeWidth, 3.0, accuracy: 0.001)

        let nanPlan = settings.resolvedEdge(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.edgeWidth, 6.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedEdge(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.edgeWidth, 3.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: ChromiteMatchEdgePreferences.storageKey)
        XCTAssertEqual(preferences.load(), ChromiteMatchEdgeSettings())

        let outOfRange = #"{"isEnabled":true,"style":"edge","durationSeconds":25,"edgeWidth":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: ChromiteMatchEdgePreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .edge)
        XCTAssertEqual(loaded.durationSeconds, ChromiteMatchEdgeSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.edgeWidth, ChromiteMatchEdgeSettings.minEdgeWidth)
        XCTAssertEqual(loaded.opacity, ChromiteMatchEdgeSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, ChromiteMatchEdgeSettings.minAllowedComboCount)
    }
}
