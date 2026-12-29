import XCTest
@testable import PuzzleGameCore

final class CreediteComboEdgePreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: CreediteComboEdgePreferences!

    override func setUp() {
        super.setUp()
        suiteName = "CreediteComboEdgePreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = CreediteComboEdgePreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), CreediteComboEdgeSettings())

        let custom = CreediteComboEdgeSettings(
            isEnabled: true,
            style: .peach,
            durationSeconds: 1.38,
            edgeWidth: 7.8,
            opacity: 0.94,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), CreediteComboEdgeSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = CreediteComboEdgeSettings(
            durationSeconds: .infinity,
            edgeWidth: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, CreediteComboEdgeSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.edgeWidth, CreediteComboEdgeSettings.minEdgeWidth)
        XCTAssertEqual(extreme.edgeWidth.sign, .plus)
        XCTAssertEqual(extreme.opacity, CreediteComboEdgeSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, CreediteComboEdgeSettings.maxAllowedComboCount)

        let nanValues = CreediteComboEdgeSettings(
            durationSeconds: .nan,
            edgeWidth: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, CreediteComboEdgeSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.edgeWidth, CreediteComboEdgeSettings.defaultEdgeWidth)
        XCTAssertEqual(nanValues.opacity, CreediteComboEdgeSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, CreediteComboEdgeSettings.minAllowedComboCount)
    }

    func testResolvedEdgeWhenDisabledOffOrBelowThreshold() {
        let disabled = CreediteComboEdgeSettings(isEnabled: false, style: .edge)
        XCTAssertFalse(disabled.resolvedEdge(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = CreediteComboEdgeSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedEdge(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = CreediteComboEdgeSettings(isEnabled: true, style: .crisp, minComboCount: 4)
        let belowPlan = settings.resolvedEdge(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.edgeWidth.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedEdgeAdaptsToReduceMotion() {
        let settings = CreediteComboEdgeSettings(
            isEnabled: true,
            style: .peach,
            durationSeconds: 1.4,
            edgeWidth: 7.0,
            opacity: 0.92,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedEdge(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .crisp)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.edgeWidth, 7.0)
    }

    func testResolvedEdgeHandlesNonFiniteAndNegativeZeroScale() {
        let settings = CreediteComboEdgeSettings(
            isEnabled: true,
            style: .edge,
            durationSeconds: 0.56,
            edgeWidth: 5.2,
            opacity: 0.89,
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
        defaults.set(Data("corrupt".utf8), forKey: CreediteComboEdgePreferences.storageKey)
        XCTAssertEqual(preferences.load(), CreediteComboEdgeSettings())

        let outOfRange = #"{"isEnabled":true,"style":"edge","durationSeconds":25,"edgeWidth":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: CreediteComboEdgePreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .edge)
        XCTAssertEqual(loaded.durationSeconds, CreediteComboEdgeSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.edgeWidth, CreediteComboEdgeSettings.minEdgeWidth)
        XCTAssertEqual(loaded.opacity, CreediteComboEdgeSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, CreediteComboEdgeSettings.minAllowedComboCount)
    }
}
