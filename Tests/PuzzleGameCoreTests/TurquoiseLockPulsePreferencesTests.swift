import XCTest
@testable import PuzzleGameCore

final class TurquoiseLockPulsePreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: TurquoiseLockPulsePreferences!

    override func setUp() {
        super.setUp()
        suiteName = "TurquoiseLockPulsePreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = TurquoiseLockPulsePreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), TurquoiseLockPulseSettings())

        let custom = TurquoiseLockPulseSettings(
            isEnabled: true,
            style: .chimeGlow,
            durationMs: 300.0,
            scaleMultiplier: 1.2,
            strokeWidthPoints: 3.5,
            repeatCount: 2,
            respectsReduceMotion: false,
            triggersSubtleHaptic: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), TurquoiseLockPulseSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = TurquoiseLockPulseSettings(
            durationMs: .infinity,
            scaleMultiplier: -.infinity,
            strokeWidthPoints: -0.0,
            repeatCount: 10
        )
        XCTAssertEqual(extreme.durationMs, TurquoiseLockPulseSettings.maxDurationMs)
        XCTAssertEqual(extreme.scaleMultiplier, TurquoiseLockPulseSettings.minScaleMultiplier)
        XCTAssertEqual(extreme.strokeWidthPoints, TurquoiseLockPulseSettings.minStrokeWidthPoints)
        XCTAssertEqual(extreme.strokeWidthPoints.sign, .plus)
        XCTAssertEqual(extreme.repeatCount, TurquoiseLockPulseSettings.maxRepeatCount)

        let nanValues = TurquoiseLockPulseSettings(
            durationMs: .nan,
            scaleMultiplier: .nan,
            strokeWidthPoints: .nan,
            repeatCount: 0
        )
        XCTAssertEqual(nanValues.durationMs, TurquoiseLockPulseSettings.defaultDurationMs)
        XCTAssertEqual(nanValues.scaleMultiplier, TurquoiseLockPulseSettings.defaultScaleMultiplier)
        XCTAssertEqual(nanValues.strokeWidthPoints, TurquoiseLockPulseSettings.defaultStrokeWidthPoints)
        XCTAssertEqual(nanValues.repeatCount, TurquoiseLockPulseSettings.minRepeatCount)
    }

    func testResolvedPulseWhenDisabledOffOrNoLockedTiles() {
        let disabled = TurquoiseLockPulseSettings(isEnabled: false, style: .ring)
        XCTAssertFalse(disabled.resolvedPulse(lockedTileCount: 2, deviceScale: 2.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = TurquoiseLockPulseSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedPulse(lockedTileCount: 2, deviceScale: 2.0, isReduceMotionEnabled: false).isVisible)

        let zeroTiles = TurquoiseLockPulseSettings(isEnabled: true, style: .ring)
        let plan = zeroTiles.resolvedPulse(lockedTileCount: 0, deviceScale: 3.0, isReduceMotionEnabled: false)
        XCTAssertFalse(plan.isVisible)
        XCTAssertEqual(plan.durationMs, 0.0)
        XCTAssertEqual(plan.durationMs.sign, .plus)
    }

    func testResolvedPulseAdaptsToReduceMotion() {
        let settings = TurquoiseLockPulseSettings(
            isEnabled: true,
            style: .ring,
            durationMs: 360.0,
            scaleMultiplier: 1.25,
            strokeWidthPoints: 2.33,
            repeatCount: 3,
            respectsReduceMotion: true,
            triggersSubtleHaptic: true
        )
        let plan = settings.resolvedPulse(lockedTileCount: 3, deviceScale: 2.0, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .border)
        XCTAssertEqual(plan.durationMs, 150.0)
        XCTAssertEqual(plan.scaleMultiplier, 1.0)
        XCTAssertEqual(plan.repeatCount, 1)
        XCTAssertEqual(plan.strokeWidthPoints, 2.5)
        XCTAssertTrue(plan.triggersSubtleHaptic)
    }

    func testResolvedPulseHandlesInfiniteAndNegativeZeroDeviceScale() {
        let settings = TurquoiseLockPulseSettings(
            isEnabled: true,
            style: .ring,
            durationMs: 200.0,
            scaleMultiplier: 1.15,
            strokeWidthPoints: 2.1,
            repeatCount: 2,
            respectsReduceMotion: false,
            triggersSubtleHaptic: true
        )
        let infPlan = settings.resolvedPulse(lockedTileCount: 3, deviceScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertTrue(infPlan.isVisible)
        XCTAssertEqual(infPlan.durationMs, 220.0, accuracy: 0.001)
        XCTAssertEqual(infPlan.strokeWidthPoints, 2.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedPulse(lockedTileCount: 1, deviceScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertTrue(negZeroPlan.isVisible)
        XCTAssertEqual(negZeroPlan.strokeWidthPoints, 2.0, accuracy: 0.001)
    }
}
