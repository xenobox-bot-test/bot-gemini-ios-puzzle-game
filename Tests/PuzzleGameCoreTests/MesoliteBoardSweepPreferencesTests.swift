import XCTest
@testable import PuzzleGameCore

final class MesoliteBoardSweepPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: MesoliteBoardSweepPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "MesoliteBoardSweepPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = MesoliteBoardSweepPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), MesoliteBoardSweepSettings())

        let custom = MesoliteBoardSweepSettings(
            isEnabled: true,
            style: .prism,
            durationSeconds: 1.0,
            bandWidthPoints: 54.0,
            opacity: 0.84,
            minComboCount: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), MesoliteBoardSweepSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = MesoliteBoardSweepSettings(
            durationSeconds: .infinity,
            bandWidthPoints: -0.0,
            opacity: -.infinity,
            minComboCount: 99
        )
        XCTAssertEqual(extreme.durationSeconds, MesoliteBoardSweepSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.bandWidthPoints, MesoliteBoardSweepSettings.minBandWidthPoints)
        XCTAssertEqual(extreme.bandWidthPoints.sign, .plus)
        XCTAssertEqual(extreme.opacity, MesoliteBoardSweepSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, MesoliteBoardSweepSettings.maxAllowedComboCount)

        let nanValues = MesoliteBoardSweepSettings(
            durationSeconds: .nan,
            bandWidthPoints: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, MesoliteBoardSweepSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.bandWidthPoints, MesoliteBoardSweepSettings.defaultBandWidthPoints)
        XCTAssertEqual(nanValues.opacity, MesoliteBoardSweepSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, MesoliteBoardSweepSettings.minAllowedComboCount)
    }

    func testResolvedSweepWhenDisabledOffOrBelowThreshold() {
        let disabled = MesoliteBoardSweepSettings(isEnabled: false, style: .diagonal)
        XCTAssertFalse(disabled.resolvedSweep(comboCount: 5, widthScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = MesoliteBoardSweepSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedSweep(comboCount: 5, widthScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = MesoliteBoardSweepSettings(isEnabled: true, style: .soft, minComboCount: 6)
        let belowPlan = settings.resolvedSweep(comboCount: 3, widthScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
    }

    func testResolvedSweepAdaptsToReduceMotion() {
        let settings = MesoliteBoardSweepSettings(
            isEnabled: true,
            style: .prism,
            durationSeconds: 0.85,
            bandWidthPoints: 48.0,
            opacity: 0.78,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedSweep(comboCount: 4, widthScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .soft)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.bandWidthPoints, 0.0)
    }

    func testResolvedSweepHandlesNonFiniteAndNegativeZeroScale() {
        let settings = MesoliteBoardSweepSettings(
            isEnabled: true,
            style: .diagonal,
            durationSeconds: 0.62,
            bandWidthPoints: 36.0,
            opacity: 0.68,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedSweep(comboCount: 4, widthScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.bandWidthPoints, 72.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedSweep(comboCount: 4, widthScale: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.bandWidthPoints, 36.0, accuracy: 0.001)

        let nanPlan = settings.resolvedSweep(comboCount: 4, widthScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.bandWidthPoints, 36.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedSweep(comboCount: 4, widthScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.bandWidthPoints, 18.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: MesoliteBoardSweepPreferences.storageKey)
        XCTAssertEqual(preferences.load(), MesoliteBoardSweepSettings())

        let outOfRange = #"{"isEnabled":true,"style":"diagonal","durationSeconds":99,"bandWidthPoints":-10,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: MesoliteBoardSweepPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .diagonal)
        XCTAssertEqual(loaded.durationSeconds, MesoliteBoardSweepSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.bandWidthPoints, MesoliteBoardSweepSettings.minBandWidthPoints)
        XCTAssertEqual(loaded.opacity, MesoliteBoardSweepSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, MesoliteBoardSweepSettings.minAllowedComboCount)
    }
}
