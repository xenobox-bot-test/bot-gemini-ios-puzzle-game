import XCTest
@testable import PuzzleGameCore

final class FerberiteHintEdgePreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: FerberiteHintEdgePreferences!

    override func setUp() {
        super.setUp()
        suiteName = "FerberiteHintEdgePreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = FerberiteHintEdgePreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), FerberiteHintEdgeSettings())

        let custom = FerberiteHintEdgeSettings(
            isEnabled: true,
            style: .iron,
            durationSeconds: 1.1,
            edgeWidth: 7.4,
            opacity: 0.91,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), FerberiteHintEdgeSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = FerberiteHintEdgeSettings(
            durationSeconds: .infinity,
            edgeWidth: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, FerberiteHintEdgeSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.edgeWidth, FerberiteHintEdgeSettings.minEdgeWidth)
        XCTAssertEqual(extreme.edgeWidth.sign, .plus)
        XCTAssertEqual(extreme.opacity, FerberiteHintEdgeSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, FerberiteHintEdgeSettings.maxAllowedComboCount)

        let nanValues = FerberiteHintEdgeSettings(
            durationSeconds: .nan,
            edgeWidth: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, FerberiteHintEdgeSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.edgeWidth, FerberiteHintEdgeSettings.defaultEdgeWidth)
        XCTAssertEqual(nanValues.opacity, FerberiteHintEdgeSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, FerberiteHintEdgeSettings.minAllowedComboCount)
    }

    func testResolvedEdgeWhenDisabledOffOrBelowThreshold() {
        let disabled = FerberiteHintEdgeSettings(isEnabled: false, style: .edge)
        XCTAssertFalse(disabled.resolvedEdge(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = FerberiteHintEdgeSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedEdge(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = FerberiteHintEdgeSettings(isEnabled: true, style: .fine, minComboCount: 4)
        let belowPlan = settings.resolvedEdge(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.edgeWidth.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedEdgeAdaptsToReduceMotion() {
        let settings = FerberiteHintEdgeSettings(
            isEnabled: true,
            style: .iron,
            durationSeconds: 1.15,
            edgeWidth: 6.6,
            opacity: 0.89,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedEdge(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .fine)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.edgeWidth, 6.6)
    }

    func testResolvedEdgeHandlesNonFiniteAndNegativeZeroScale() {
        let settings = FerberiteHintEdgeSettings(
            isEnabled: true,
            style: .edge,
            durationSeconds: 0.49,
            edgeWidth: 4.8,
            opacity: 0.83,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedEdge(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.edgeWidth, 9.6, accuracy: 0.001)

        let negInfPlan = settings.resolvedEdge(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.edgeWidth, 2.4, accuracy: 0.001)

        let nanPlan = settings.resolvedEdge(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.edgeWidth, 4.8, accuracy: 0.001)

        let negZeroPlan = settings.resolvedEdge(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.edgeWidth, 2.4, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: FerberiteHintEdgePreferences.storageKey)
        XCTAssertEqual(preferences.load(), FerberiteHintEdgeSettings())

        let outOfRange = #"{"isEnabled":true,"style":"edge","durationSeconds":25,"edgeWidth":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: FerberiteHintEdgePreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .edge)
        XCTAssertEqual(loaded.durationSeconds, FerberiteHintEdgeSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.edgeWidth, FerberiteHintEdgeSettings.minEdgeWidth)
        XCTAssertEqual(loaded.opacity, FerberiteHintEdgeSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, FerberiteHintEdgeSettings.minAllowedComboCount)
    }
}
