import XCTest
@testable import PuzzleGameCore

final class JasperComboFlashPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: JasperComboFlashPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "JasperComboFlashPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = JasperComboFlashPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), JasperComboFlashSettings())

        let custom = JasperComboFlashSettings(
            isEnabled: true,
            style: .cornerBurst,
            minComboCount: 4,
            peakOpacity: 0.6,
            durationMs: 240.0,
            edgeWidthPoints: 10.0,
            respectsReduceMotion: false,
            dimsWithLowBattery: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), JasperComboFlashSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = JasperComboFlashSettings(
            minComboCount: 99,
            peakOpacity: .infinity,
            durationMs: -.infinity,
            edgeWidthPoints: -0.0
        )
        XCTAssertEqual(extreme.minComboCount, JasperComboFlashSettings.maxAllowedComboCount)
        XCTAssertEqual(extreme.peakOpacity, JasperComboFlashSettings.maxPeakOpacity)
        XCTAssertEqual(extreme.durationMs, JasperComboFlashSettings.minDurationMs)
        XCTAssertEqual(extreme.edgeWidthPoints, JasperComboFlashSettings.minEdgeWidthPoints)
        XCTAssertEqual(extreme.edgeWidthPoints.sign, .plus)

        let nanValues = JasperComboFlashSettings(
            minComboCount: 0,
            peakOpacity: .nan,
            durationMs: .nan,
            edgeWidthPoints: .nan
        )
        XCTAssertEqual(nanValues.minComboCount, JasperComboFlashSettings.minAllowedComboCount)
        XCTAssertEqual(nanValues.peakOpacity, JasperComboFlashSettings.defaultPeakOpacity)
        XCTAssertEqual(nanValues.durationMs, JasperComboFlashSettings.defaultDurationMs)
        XCTAssertEqual(nanValues.edgeWidthPoints, JasperComboFlashSettings.defaultEdgeWidthPoints)
    }

    func testResolvedFlashWhenDisabledOffOrBelowThreshold() {
        let disabled = JasperComboFlashSettings(isEnabled: false, style: .frame)
        XCTAssertFalse(
            disabled.resolvedFlash(
                comboCount: 5,
                intensityScale: 1.0,
                isReduceMotionEnabled: false,
                isLowPowerModeEnabled: false
            ).isVisible
        )

        let offStyle = JasperComboFlashSettings(isEnabled: true, style: .off)
        XCTAssertFalse(
            offStyle.resolvedFlash(
                comboCount: 5,
                intensityScale: 1.0,
                isReduceMotionEnabled: false,
                isLowPowerModeEnabled: false
            ).isVisible
        )

        let normal = JasperComboFlashSettings(isEnabled: true, style: .frame, minComboCount: 4)
        let belowPlan = normal.resolvedFlash(
            comboCount: 3,
            intensityScale: 1.0,
            isReduceMotionEnabled: false,
            isLowPowerModeEnabled: false
        )
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedFlashAdaptsToReduceMotionAndLowPower() {
        let settings = JasperComboFlashSettings(
            isEnabled: true,
            style: .softWash,
            minComboCount: 3,
            peakOpacity: 0.8,
            durationMs: 320.0,
            edgeWidthPoints: 8.0,
            respectsReduceMotion: true,
            dimsWithLowBattery: true
        )
        let plan = settings.resolvedFlash(
            comboCount: 5,
            intensityScale: 1.0,
            isReduceMotionEnabled: true,
            isLowPowerModeEnabled: true
        )
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .frame)
        XCTAssertEqual(plan.opacity, 0.25, accuracy: 0.001)
        XCTAssertEqual(plan.durationMs, 130.0)
    }

    func testResolvedFlashHandlesNonFiniteAndNegativeZeroScale() {
        let settings = JasperComboFlashSettings(
            isEnabled: true,
            style: .frame,
            minComboCount: 3,
            peakOpacity: 0.4,
            durationMs: 200.0,
            edgeWidthPoints: 6.0,
            respectsReduceMotion: false,
            dimsWithLowBattery: false
        )
        let infPlan = settings.resolvedFlash(
            comboCount: 3,
            intensityScale: .infinity,
            isReduceMotionEnabled: false,
            isLowPowerModeEnabled: false
        )
        XCTAssertEqual(infPlan.opacity, 0.8, accuracy: 0.001)

        let nanPlan = settings.resolvedFlash(
            comboCount: 3,
            intensityScale: .nan,
            isReduceMotionEnabled: false,
            isLowPowerModeEnabled: false
        )
        XCTAssertEqual(nanPlan.opacity, 0.4, accuracy: 0.001)

        let negZeroPlan = settings.resolvedFlash(
            comboCount: 3,
            intensityScale: -0.0,
            isReduceMotionEnabled: false,
            isLowPowerModeEnabled: false
        )
        XCTAssertEqual(negZeroPlan.opacity, 0.1, accuracy: 0.001)
    }
}
