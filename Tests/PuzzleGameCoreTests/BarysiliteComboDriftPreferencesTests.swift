import XCTest
@testable import PuzzleGameCore

final class BarysiliteComboDriftPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: BarysiliteComboDriftPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "BarysiliteComboDriftPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = BarysiliteComboDriftPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), BarysiliteComboDriftSettings())

        let custom = BarysiliteComboDriftSettings(
            isEnabled: true,
            style: .float,
            durationSeconds: 1.0,
            driftPoints: 28.0,
            opacity: 0.9,
            minComboCount: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), BarysiliteComboDriftSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = BarysiliteComboDriftSettings(
            durationSeconds: .infinity,
            driftPoints: -0.0,
            opacity: -.infinity,
            minComboCount: 99
        )
        XCTAssertEqual(extreme.durationSeconds, BarysiliteComboDriftSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.driftPoints, BarysiliteComboDriftSettings.minDriftPoints)
        XCTAssertEqual(extreme.driftPoints.sign, .plus)
        XCTAssertEqual(extreme.opacity, BarysiliteComboDriftSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, BarysiliteComboDriftSettings.maxAllowedComboCount)

        let nanValues = BarysiliteComboDriftSettings(
            durationSeconds: .nan,
            driftPoints: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, BarysiliteComboDriftSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.driftPoints, BarysiliteComboDriftSettings.defaultDriftPoints)
        XCTAssertEqual(nanValues.opacity, BarysiliteComboDriftSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, BarysiliteComboDriftSettings.minAllowedComboCount)
    }

    func testResolvedDriftWhenDisabledOffOrBelowThreshold() {
        let disabled = BarysiliteComboDriftSettings(isEnabled: false, style: .arc)
        XCTAssertFalse(disabled.resolvedDrift(comboCount: 5, driftScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = BarysiliteComboDriftSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedDrift(comboCount: 5, driftScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = BarysiliteComboDriftSettings(isEnabled: true, style: .gentle, minComboCount: 6)
        let belowPlan = settings.resolvedDrift(comboCount: 3, driftScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
    }

    func testResolvedDriftAdaptsToReduceMotion() {
        let settings = BarysiliteComboDriftSettings(
            isEnabled: true,
            style: .float,
            durationSeconds: 0.85,
            driftPoints: 24.0,
            opacity: 0.84,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedDrift(comboCount: 4, driftScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .gentle)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.driftPoints, 0.0)
    }

    func testResolvedDriftHandlesNonFiniteAndNegativeZeroScale() {
        let settings = BarysiliteComboDriftSettings(
            isEnabled: true,
            style: .arc,
            durationSeconds: 0.62,
            driftPoints: 16.0,
            opacity: 0.78,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedDrift(comboCount: 4, driftScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.driftPoints, 32.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedDrift(comboCount: 4, driftScale: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.driftPoints, 16.0, accuracy: 0.001)

        let nanPlan = settings.resolvedDrift(comboCount: 4, driftScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.driftPoints, 16.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedDrift(comboCount: 4, driftScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.driftPoints, 8.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: BarysiliteComboDriftPreferences.storageKey)
        XCTAssertEqual(preferences.load(), BarysiliteComboDriftSettings())

        let outOfRange = #"{"isEnabled":true,"style":"arc","durationSeconds":99,"driftPoints":-10,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: BarysiliteComboDriftPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .arc)
        XCTAssertEqual(loaded.durationSeconds, BarysiliteComboDriftSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.driftPoints, BarysiliteComboDriftSettings.minDriftPoints)
        XCTAssertEqual(loaded.opacity, BarysiliteComboDriftSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, BarysiliteComboDriftSettings.minAllowedComboCount)
    }
}
