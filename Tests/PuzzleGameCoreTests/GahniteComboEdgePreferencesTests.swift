import XCTest
@testable import PuzzleGameCore

final class GahniteComboEdgePreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: GahniteComboEdgePreferences!

    override func setUp() {
        super.setUp()
        suiteName = "GahniteComboEdgePreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = GahniteComboEdgePreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), GahniteComboEdgeSettings())

        let custom = GahniteComboEdgeSettings(
            isEnabled: true,
            style: .flare,
            durationSeconds: 1.5,
            edgeWidth: 4.5,
            opacity: 0.9,
            minComboCount: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), GahniteComboEdgeSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = GahniteComboEdgeSettings(
            durationSeconds: .infinity,
            edgeWidth: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, GahniteComboEdgeSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.edgeWidth, GahniteComboEdgeSettings.minEdgeWidth)
        XCTAssertEqual(extreme.edgeWidth.sign, .plus)
        XCTAssertEqual(extreme.opacity, GahniteComboEdgeSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, GahniteComboEdgeSettings.maxAllowedComboCount)

        let nanValues = GahniteComboEdgeSettings(
            durationSeconds: .nan,
            edgeWidth: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, GahniteComboEdgeSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.edgeWidth, GahniteComboEdgeSettings.defaultEdgeWidth)
        XCTAssertEqual(nanValues.opacity, GahniteComboEdgeSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, GahniteComboEdgeSettings.minAllowedComboCount)
    }

    func testResolvedEdgeWhenDisabledOffOrBelowThreshold() {
        let disabled = GahniteComboEdgeSettings(isEnabled: false, style: .crisp)
        XCTAssertFalse(disabled.resolvedEdge(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = GahniteComboEdgeSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedEdge(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = GahniteComboEdgeSettings(isEnabled: true, style: .hairline, minComboCount: 4)
        let belowPlan = settings.resolvedEdge(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.edgeWidth.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedEdgeAdaptsToReduceMotion() {
        let settings = GahniteComboEdgeSettings(
            isEnabled: true,
            style: .flare,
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
        let settings = GahniteComboEdgeSettings(
            isEnabled: true,
            style: .crisp,
            durationSeconds: 0.7,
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
        defaults.set(Data("corrupt".utf8), forKey: GahniteComboEdgePreferences.storageKey)
        XCTAssertEqual(preferences.load(), GahniteComboEdgeSettings())

        let outOfRange = #"{"isEnabled":true,"style":"crisp","durationSeconds":25,"edgeWidth":0.1,"opacity":3,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: GahniteComboEdgePreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .crisp)
        XCTAssertEqual(loaded.durationSeconds, GahniteComboEdgeSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.edgeWidth, GahniteComboEdgeSettings.minEdgeWidth)
        XCTAssertEqual(loaded.opacity, GahniteComboEdgeSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, GahniteComboEdgeSettings.minAllowedComboCount)
    }
}
