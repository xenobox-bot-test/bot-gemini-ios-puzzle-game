import XCTest
@testable import PuzzleGameCore

final class HeulanditeBoardTiltPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: HeulanditeBoardTiltPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "HeulanditeBoardTiltPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = HeulanditeBoardTiltPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), HeulanditeBoardTiltSettings())

        let custom = HeulanditeBoardTiltSettings(
            isEnabled: true,
            style: .dynamic,
            durationSeconds: 0.9,
            tiltDegrees: 7.5,
            opacity: 0.9,
            minMoveCount: 5,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), HeulanditeBoardTiltSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = HeulanditeBoardTiltSettings(
            durationSeconds: .infinity,
            tiltDegrees: -0.0,
            opacity: -.infinity,
            minMoveCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, HeulanditeBoardTiltSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.tiltDegrees, HeulanditeBoardTiltSettings.minTiltDegrees)
        XCTAssertEqual(extreme.tiltDegrees.sign, .plus)
        XCTAssertEqual(extreme.opacity, HeulanditeBoardTiltSettings.minOpacity)
        XCTAssertEqual(extreme.minMoveCount, HeulanditeBoardTiltSettings.maxAllowedMoveCount)

        let nanValues = HeulanditeBoardTiltSettings(
            durationSeconds: .nan,
            tiltDegrees: .nan,
            opacity: .nan,
            minMoveCount: -2
        )
        XCTAssertEqual(nanValues.durationSeconds, HeulanditeBoardTiltSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.tiltDegrees, HeulanditeBoardTiltSettings.defaultTiltDegrees)
        XCTAssertEqual(nanValues.opacity, HeulanditeBoardTiltSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minMoveCount, HeulanditeBoardTiltSettings.minAllowedMoveCount)
    }

    func testResolvedTiltWhenDisabledOffOrBelowThreshold() {
        let disabled = HeulanditeBoardTiltSettings(isEnabled: false, style: .lean)
        XCTAssertFalse(disabled.resolvedTilt(moveCount: 10, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = HeulanditeBoardTiltSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedTilt(moveCount: 10, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = HeulanditeBoardTiltSettings(isEnabled: true, style: .gentle, minMoveCount: 5)
        let belowPlan = settings.resolvedTilt(moveCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.tiltDegrees.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedTiltAdaptsToReduceMotion() {
        let settings = HeulanditeBoardTiltSettings(
            isEnabled: true,
            style: .dynamic,
            durationSeconds: 1.2,
            tiltDegrees: 8.0,
            opacity: 0.85,
            minMoveCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedTilt(moveCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .gentle)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.tiltDegrees, 0.0)
    }

    func testResolvedTiltHandlesNonFiniteAndNegativeZeroScale() {
        let settings = HeulanditeBoardTiltSettings(
            isEnabled: true,
            style: .lean,
            durationSeconds: 0.48,
            tiltDegrees: 6.0,
            opacity: 0.76,
            minMoveCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedTilt(moveCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.tiltDegrees, 12.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedTilt(moveCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.tiltDegrees, 3.0, accuracy: 0.001)

        let nanPlan = settings.resolvedTilt(moveCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.tiltDegrees, 6.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedTilt(moveCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.tiltDegrees, 3.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: HeulanditeBoardTiltPreferences.storageKey)
        XCTAssertEqual(preferences.load(), HeulanditeBoardTiltSettings())

        let outOfRange = #"{"isEnabled":true,"style":"lean","durationSeconds":25,"tiltDegrees":0.1,"opacity":4,"minMoveCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: HeulanditeBoardTiltPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .lean)
        XCTAssertEqual(loaded.durationSeconds, HeulanditeBoardTiltSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.tiltDegrees, HeulanditeBoardTiltSettings.minTiltDegrees)
        XCTAssertEqual(loaded.opacity, HeulanditeBoardTiltSettings.maxOpacity)
        XCTAssertEqual(loaded.minMoveCount, HeulanditeBoardTiltSettings.minAllowedMoveCount)
    }
}
