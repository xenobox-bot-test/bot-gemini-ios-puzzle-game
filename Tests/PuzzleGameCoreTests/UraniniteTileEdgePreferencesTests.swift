import XCTest
@testable import PuzzleGameCore

final class UraniniteTileEdgePreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: UraniniteTileEdgePreferences!

    override func setUp() {
        super.setUp()
        suiteName = "UraniniteTileEdgePreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = UraniniteTileEdgePreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), UraniniteTileEdgeSettings())

        let custom = UraniniteTileEdgeSettings(
            isEnabled: true,
            style: .pitch,
            durationSeconds: 1.09,
            edgeWidth: 7.4,
            opacity: 0.91,
            minComboCount: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), UraniniteTileEdgeSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = UraniniteTileEdgeSettings(
            durationSeconds: .infinity,
            edgeWidth: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, UraniniteTileEdgeSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.edgeWidth, UraniniteTileEdgeSettings.minEdgeWidth)
        XCTAssertEqual(extreme.edgeWidth.sign, .plus)
        XCTAssertEqual(extreme.opacity, UraniniteTileEdgeSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, UraniniteTileEdgeSettings.maxAllowedComboCount)

        let nanValues = UraniniteTileEdgeSettings(
            durationSeconds: .nan,
            edgeWidth: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, UraniniteTileEdgeSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.edgeWidth, UraniniteTileEdgeSettings.defaultEdgeWidth)
        XCTAssertEqual(nanValues.opacity, UraniniteTileEdgeSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, UraniniteTileEdgeSettings.minAllowedComboCount)
    }

    func testResolvedEdgeWhenDisabledOffOrBelowThreshold() {
        let disabled = UraniniteTileEdgeSettings(isEnabled: false, style: .edge)
        XCTAssertFalse(disabled.resolvedEdge(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = UraniniteTileEdgeSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedEdge(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = UraniniteTileEdgeSettings(isEnabled: true, style: .thin, minComboCount: 4)
        let belowPlan = settings.resolvedEdge(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.edgeWidth.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedEdgeAdaptsToReduceMotion() {
        let settings = UraniniteTileEdgeSettings(
            isEnabled: true,
            style: .pitch,
            durationSeconds: 1.12,
            edgeWidth: 6.8,
            opacity: 0.89,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedEdge(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .thin)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.edgeWidth, 6.8)
    }

    func testResolvedEdgeHandlesNonFiniteAndNegativeZeroScale() {
        let settings = UraniniteTileEdgeSettings(
            isEnabled: true,
            style: .edge,
            durationSeconds: 0.47,
            edgeWidth: 5.0,
            opacity: 0.84,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedEdge(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.edgeWidth, 10.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedEdge(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.edgeWidth, 2.5, accuracy: 0.001)

        let nanPlan = settings.resolvedEdge(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.edgeWidth, 5.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedEdge(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.edgeWidth, 2.5, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: UraniniteTileEdgePreferences.storageKey)
        XCTAssertEqual(preferences.load(), UraniniteTileEdgeSettings())

        let outOfRange = #"{"isEnabled":true,"style":"edge","durationSeconds":25,"edgeWidth":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: UraniniteTileEdgePreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .edge)
        XCTAssertEqual(loaded.durationSeconds, UraniniteTileEdgeSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.edgeWidth, UraniniteTileEdgeSettings.minEdgeWidth)
        XCTAssertEqual(loaded.opacity, UraniniteTileEdgeSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, UraniniteTileEdgeSettings.minAllowedComboCount)
    }
}
