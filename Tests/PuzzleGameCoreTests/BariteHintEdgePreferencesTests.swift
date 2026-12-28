import XCTest
@testable import PuzzleGameCore

final class BariteHintEdgePreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: BariteHintEdgePreferences!

    override func setUp() {
        super.setUp()
        suiteName = "BariteHintEdgePreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = BariteHintEdgePreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), BariteHintEdgeSettings())

        let custom = BariteHintEdgeSettings(
            isEnabled: true,
            style: .beacon,
            durationSeconds: 0.9,
            strokeWidth: 4.0,
            opacity: 0.92,
            minHintCooldownSeconds: 8,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), BariteHintEdgeSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = BariteHintEdgeSettings(
            durationSeconds: .infinity,
            strokeWidth: -0.0,
            opacity: -.infinity,
            minHintCooldownSeconds: 999
        )
        XCTAssertEqual(extreme.durationSeconds, BariteHintEdgeSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.strokeWidth, BariteHintEdgeSettings.minStrokeWidth)
        XCTAssertEqual(extreme.strokeWidth.sign, .plus)
        XCTAssertEqual(extreme.opacity, BariteHintEdgeSettings.minOpacity)
        XCTAssertEqual(extreme.minHintCooldownSeconds, BariteHintEdgeSettings.maxAllowedHintCooldownSeconds)

        let nanValues = BariteHintEdgeSettings(
            durationSeconds: .nan,
            strokeWidth: .nan,
            opacity: .nan,
            minHintCooldownSeconds: -10
        )
        XCTAssertEqual(nanValues.durationSeconds, BariteHintEdgeSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.strokeWidth, BariteHintEdgeSettings.defaultStrokeWidth)
        XCTAssertEqual(nanValues.opacity, BariteHintEdgeSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minHintCooldownSeconds, BariteHintEdgeSettings.minAllowedHintCooldownSeconds)
    }

    func testResolvedEdgeWhenDisabledOffOrBelowThreshold() {
        let disabled = BariteHintEdgeSettings(isEnabled: false, style: .frame)
        XCTAssertFalse(disabled.resolvedEdge(elapsedCooldownSeconds: 6, strokeScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = BariteHintEdgeSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedEdge(elapsedCooldownSeconds: 6, strokeScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = BariteHintEdgeSettings(isEnabled: true, style: .hairline, minHintCooldownSeconds: 12)
        let belowPlan = settings.resolvedEdge(elapsedCooldownSeconds: 4, strokeScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
    }

    func testResolvedEdgeAdaptsToReduceMotion() {
        let settings = BariteHintEdgeSettings(
            isEnabled: true,
            style: .beacon,
            durationSeconds: 0.8,
            strokeWidth: 4.5,
            opacity: 0.85,
            minHintCooldownSeconds: 4,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedEdge(elapsedCooldownSeconds: 5, strokeScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .hairline)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.strokeWidth, 0.0)
    }

    func testResolvedEdgeHandlesNonFiniteAndNegativeZeroScale() {
        let settings = BariteHintEdgeSettings(
            isEnabled: true,
            style: .frame,
            durationSeconds: 0.55,
            strokeWidth: 4.0,
            opacity: 0.8,
            minHintCooldownSeconds: 4,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedEdge(elapsedCooldownSeconds: 5, strokeScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.strokeWidth, 8.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedEdge(elapsedCooldownSeconds: 5, strokeScale: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.strokeWidth, 4.0, accuracy: 0.001)

        let nanPlan = settings.resolvedEdge(elapsedCooldownSeconds: 5, strokeScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.strokeWidth, 4.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedEdge(elapsedCooldownSeconds: 5, strokeScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.strokeWidth, 2.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: BariteHintEdgePreferences.storageKey)
        XCTAssertEqual(preferences.load(), BariteHintEdgeSettings())

        let outOfRange = #"{"isEnabled":true,"style":"frame","durationSeconds":99,"strokeWidth":-3,"opacity":4,"minHintCooldownSeconds":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: BariteHintEdgePreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .frame)
        XCTAssertEqual(loaded.durationSeconds, BariteHintEdgeSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.strokeWidth, BariteHintEdgeSettings.minStrokeWidth)
        XCTAssertEqual(loaded.opacity, BariteHintEdgeSettings.maxOpacity)
        XCTAssertEqual(loaded.minHintCooldownSeconds, BariteHintEdgeSettings.minAllowedHintCooldownSeconds)
    }
}
