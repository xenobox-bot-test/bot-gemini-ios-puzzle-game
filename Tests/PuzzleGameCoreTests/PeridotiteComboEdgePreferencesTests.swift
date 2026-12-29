import XCTest
@testable import PuzzleGameCore

final class PeridotiteComboEdgePreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: PeridotiteComboEdgePreferences!

    override func setUp() {
        super.setUp()
        suiteName = "PeridotiteComboEdgePreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = PeridotiteComboEdgePreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), PeridotiteComboEdgeSettings())

        let custom = PeridotiteComboEdgeSettings(
            isEnabled: true,
            style: .olive,
            durationSeconds: 1.16,
            edgeSpread: 9.2,
            opacity: 0.92,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), PeridotiteComboEdgeSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = PeridotiteComboEdgeSettings(
            durationSeconds: .infinity,
            edgeSpread: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, PeridotiteComboEdgeSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.edgeSpread, PeridotiteComboEdgeSettings.minEdgeSpread)
        XCTAssertEqual(extreme.edgeSpread.sign, .plus)
        XCTAssertEqual(extreme.opacity, PeridotiteComboEdgeSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, PeridotiteComboEdgeSettings.maxAllowedComboCount)

        let nanValues = PeridotiteComboEdgeSettings(
            durationSeconds: .nan,
            edgeSpread: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, PeridotiteComboEdgeSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.edgeSpread, PeridotiteComboEdgeSettings.defaultEdgeSpread)
        XCTAssertEqual(nanValues.opacity, PeridotiteComboEdgeSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, PeridotiteComboEdgeSettings.minAllowedComboCount)
    }

    func testResolvedEdgeWhenDisabledOffOrBelowThreshold() {
        let disabled = PeridotiteComboEdgeSettings(isEnabled: false, style: .edge)
        XCTAssertFalse(disabled.resolvedEdge(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = PeridotiteComboEdgeSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedEdge(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = PeridotiteComboEdgeSettings(isEnabled: true, style: .subtle, minComboCount: 4)
        let belowPlan = settings.resolvedEdge(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.edgeSpread.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedEdgeAdaptsToReduceMotion() {
        let settings = PeridotiteComboEdgeSettings(
            isEnabled: true,
            style: .olive,
            durationSeconds: 1.2,
            edgeSpread: 8.2,
            opacity: 0.9,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedEdge(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .subtle)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.edgeSpread, 8.2)
    }

    func testResolvedEdgeHandlesNonFiniteAndNegativeZeroScale() {
        let settings = PeridotiteComboEdgeSettings(
            isEnabled: true,
            style: .edge,
            durationSeconds: 0.56,
            edgeSpread: 6.2,
            opacity: 0.84,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedEdge(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.edgeSpread, 12.4, accuracy: 0.001)

        let negInfPlan = settings.resolvedEdge(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.edgeSpread, 3.1, accuracy: 0.001)

        let nanPlan = settings.resolvedEdge(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.edgeSpread, 6.2, accuracy: 0.001)

        let negZeroPlan = settings.resolvedEdge(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.edgeSpread, 3.1, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: PeridotiteComboEdgePreferences.storageKey)
        XCTAssertEqual(preferences.load(), PeridotiteComboEdgeSettings())

        let outOfRange = #"{"isEnabled":true,"style":"edge","durationSeconds":25,"edgeSpread":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: PeridotiteComboEdgePreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .edge)
        XCTAssertEqual(loaded.durationSeconds, PeridotiteComboEdgeSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.edgeSpread, PeridotiteComboEdgeSettings.minEdgeSpread)
        XCTAssertEqual(loaded.opacity, PeridotiteComboEdgeSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, PeridotiteComboEdgeSettings.minAllowedComboCount)
    }
}
