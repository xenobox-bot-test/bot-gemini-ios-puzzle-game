import XCTest
@testable import PuzzleGameCore

final class TremoliteTileDriftPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: TremoliteTileDriftPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "TremoliteTileDriftPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = TremoliteTileDriftPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), TremoliteTileDriftSettings())

        let custom = TremoliteTileDriftSettings(
            isEnabled: true,
            style: .float,
            durationSeconds: 2.1,
            driftPoints: 8.5,
            opacity: 0.9,
            minIdleSeconds: 10,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), TremoliteTileDriftSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = TremoliteTileDriftSettings(
            durationSeconds: .infinity,
            driftPoints: -0.0,
            opacity: -.infinity,
            minIdleSeconds: 999
        )
        XCTAssertEqual(extreme.durationSeconds, TremoliteTileDriftSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.driftPoints, TremoliteTileDriftSettings.minDriftPoints)
        XCTAssertEqual(extreme.driftPoints.sign, .plus)
        XCTAssertEqual(extreme.opacity, TremoliteTileDriftSettings.minOpacity)
        XCTAssertEqual(extreme.minIdleSeconds, TremoliteTileDriftSettings.maxAllowedIdleSeconds)

        let nanValues = TremoliteTileDriftSettings(
            durationSeconds: .nan,
            driftPoints: .nan,
            opacity: .nan,
            minIdleSeconds: -4
        )
        XCTAssertEqual(nanValues.durationSeconds, TremoliteTileDriftSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.driftPoints, TremoliteTileDriftSettings.defaultDriftPoints)
        XCTAssertEqual(nanValues.opacity, TremoliteTileDriftSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minIdleSeconds, TremoliteTileDriftSettings.minAllowedIdleSeconds)
    }

    func testResolvedDriftWhenDisabledOffOrBelowThreshold() {
        let disabled = TremoliteTileDriftSettings(isEnabled: false, style: .sway)
        XCTAssertFalse(disabled.resolvedDrift(idleSeconds: 10, driftScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = TremoliteTileDriftSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedDrift(idleSeconds: 10, driftScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = TremoliteTileDriftSettings(isEnabled: true, style: .gentle, minIdleSeconds: 8)
        let belowPlan = settings.resolvedDrift(idleSeconds: 3, driftScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.driftPoints.sign, .plus)
    }

    func testResolvedDriftAdaptsToReduceMotion() {
        let settings = TremoliteTileDriftSettings(
            isEnabled: true,
            style: .float,
            durationSeconds: 1.8,
            driftPoints: 6.0,
            opacity: 0.85,
            minIdleSeconds: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedDrift(idleSeconds: 6, driftScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .gentle)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.driftPoints, 0.0)
    }

    func testResolvedDriftHandlesNonFiniteAndNegativeZeroScale() {
        let settings = TremoliteTileDriftSettings(
            isEnabled: true,
            style: .sway,
            durationSeconds: 1.2,
            driftPoints: 6.0,
            opacity: 0.82,
            minIdleSeconds: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedDrift(idleSeconds: 5, driftScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.driftPoints, 12.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedDrift(idleSeconds: 5, driftScale: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.driftPoints, 3.0, accuracy: 0.001)

        let nanPlan = settings.resolvedDrift(idleSeconds: 5, driftScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.driftPoints, 6.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedDrift(idleSeconds: 5, driftScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.driftPoints, 3.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("broken".utf8), forKey: TremoliteTileDriftPreferences.storageKey)
        XCTAssertEqual(preferences.load(), TremoliteTileDriftSettings())

        let outOfRange = #"{"isEnabled":true,"style":"sway","durationSeconds":80,"driftPoints":-2,"opacity":4,"minIdleSeconds":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: TremoliteTileDriftPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .sway)
        XCTAssertEqual(loaded.durationSeconds, TremoliteTileDriftSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.driftPoints, TremoliteTileDriftSettings.minDriftPoints)
        XCTAssertEqual(loaded.opacity, TremoliteTileDriftSettings.maxOpacity)
        XCTAssertEqual(loaded.minIdleSeconds, TremoliteTileDriftSettings.minAllowedIdleSeconds)
    }
}
