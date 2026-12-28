import XCTest
@testable import PuzzleGameCore

final class AntleriteHintEdgePreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: AntleriteHintEdgePreferences!

    override func setUp() {
        super.setUp()
        suiteName = "AntleriteHintEdgePreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = AntleriteHintEdgePreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), AntleriteHintEdgeSettings())

        let custom = AntleriteHintEdgeSettings(
            isEnabled: true,
            style: .vivid,
            durationSeconds: 1.1,
            edgeWidth: 8.5,
            opacity: 0.9,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), AntleriteHintEdgeSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = AntleriteHintEdgeSettings(
            durationSeconds: .infinity,
            edgeWidth: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, AntleriteHintEdgeSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.edgeWidth, AntleriteHintEdgeSettings.minEdgeWidth)
        XCTAssertEqual(extreme.edgeWidth.sign, .plus)
        XCTAssertEqual(extreme.opacity, AntleriteHintEdgeSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, AntleriteHintEdgeSettings.maxAllowedComboCount)

        let nanValues = AntleriteHintEdgeSettings(
            durationSeconds: .nan,
            edgeWidth: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, AntleriteHintEdgeSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.edgeWidth, AntleriteHintEdgeSettings.defaultEdgeWidth)
        XCTAssertEqual(nanValues.opacity, AntleriteHintEdgeSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, AntleriteHintEdgeSettings.minAllowedComboCount)
    }

    func testResolvedEdgeWhenDisabledOffOrBelowThreshold() {
        let disabled = AntleriteHintEdgeSettings(isEnabled: false, style: .crisp)
        XCTAssertFalse(disabled.resolvedEdge(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = AntleriteHintEdgeSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedEdge(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = AntleriteHintEdgeSettings(isEnabled: true, style: .subtle, minComboCount: 4)
        let belowPlan = settings.resolvedEdge(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.edgeWidth.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedEdgeAdaptsToReduceMotion() {
        let settings = AntleriteHintEdgeSettings(
            isEnabled: true,
            style: .vivid,
            durationSeconds: 1.15,
            edgeWidth: 7.5,
            opacity: 0.85,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedEdge(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .subtle)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.edgeWidth, 7.5)
    }

    func testResolvedEdgeHandlesNonFiniteAndNegativeZeroScale() {
        let settings = AntleriteHintEdgeSettings(
            isEnabled: true,
            style: .crisp,
            durationSeconds: 0.56,
            edgeWidth: 6.0,
            opacity: 0.78,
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
        defaults.set(Data("corrupt".utf8), forKey: AntleriteHintEdgePreferences.storageKey)
        XCTAssertEqual(preferences.load(), AntleriteHintEdgeSettings())

        let outOfRange = #"{"isEnabled":true,"style":"crisp","durationSeconds":25,"edgeWidth":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: AntleriteHintEdgePreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .crisp)
        XCTAssertEqual(loaded.durationSeconds, AntleriteHintEdgeSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.edgeWidth, AntleriteHintEdgeSettings.minEdgeWidth)
        XCTAssertEqual(loaded.opacity, AntleriteHintEdgeSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, AntleriteHintEdgeSettings.minAllowedComboCount)
    }
}
