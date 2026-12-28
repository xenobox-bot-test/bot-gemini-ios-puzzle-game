import XCTest
@testable import PuzzleGameCore

final class GalenaMoveHaloPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: GalenaMoveHaloPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "GalenaMoveHaloPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = GalenaMoveHaloPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), GalenaMoveHaloSettings())

        let custom = GalenaMoveHaloSettings(
            isEnabled: true,
            style: .flare,
            durationSeconds: 0.62,
            radiusPoints: 18.0,
            opacity: 0.9,
            minMoveStreak: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), GalenaMoveHaloSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = GalenaMoveHaloSettings(
            durationSeconds: .infinity,
            radiusPoints: -0.0,
            opacity: -.infinity,
            minMoveStreak: 99
        )
        XCTAssertEqual(extreme.durationSeconds, GalenaMoveHaloSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.radiusPoints, GalenaMoveHaloSettings.minRadiusPoints)
        XCTAssertEqual(extreme.radiusPoints.sign, .plus)
        XCTAssertEqual(extreme.opacity, GalenaMoveHaloSettings.minOpacity)
        XCTAssertEqual(extreme.minMoveStreak, GalenaMoveHaloSettings.maxAllowedMoveStreak)

        let nanValues = GalenaMoveHaloSettings(
            durationSeconds: .nan,
            radiusPoints: .nan,
            opacity: .nan,
            minMoveStreak: -2
        )
        XCTAssertEqual(nanValues.durationSeconds, GalenaMoveHaloSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.radiusPoints, GalenaMoveHaloSettings.defaultRadiusPoints)
        XCTAssertEqual(nanValues.opacity, GalenaMoveHaloSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minMoveStreak, GalenaMoveHaloSettings.minAllowedMoveStreak)
    }

    func testResolvedHaloWhenDisabledOffOrBelowThreshold() {
        let disabled = GalenaMoveHaloSettings(isEnabled: false, style: .ring)
        XCTAssertFalse(disabled.resolvedHalo(moveStreak: 4, radiusScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = GalenaMoveHaloSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedHalo(moveStreak: 4, radiusScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = GalenaMoveHaloSettings(isEnabled: true, style: .thin, minMoveStreak: 5)
        let belowPlan = settings.resolvedHalo(moveStreak: 2, radiusScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
    }

    func testResolvedHaloAdaptsToReduceMotion() {
        let settings = GalenaMoveHaloSettings(
            isEnabled: true,
            style: .flare,
            durationSeconds: 0.5,
            radiusPoints: 20.0,
            opacity: 0.8,
            minMoveStreak: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedHalo(moveStreak: 3, radiusScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .thin)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.radiusPoints, 0.0)
    }

    func testResolvedHaloHandlesNonFiniteAndNegativeZeroScale() {
        let settings = GalenaMoveHaloSettings(
            isEnabled: true,
            style: .ring,
            durationSeconds: 0.36,
            radiusPoints: 10.0,
            opacity: 0.74,
            minMoveStreak: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedHalo(moveStreak: 3, radiusScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.radiusPoints, 20.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedHalo(moveStreak: 3, radiusScale: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.radiusPoints, 10.0, accuracy: 0.001)

        let nanPlan = settings.resolvedHalo(moveStreak: 3, radiusScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.radiusPoints, 10.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedHalo(moveStreak: 3, radiusScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.radiusPoints, 5.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: GalenaMoveHaloPreferences.storageKey)
        XCTAssertEqual(preferences.load(), GalenaMoveHaloSettings())

        let outOfRange = #"{"isEnabled":true,"style":"ring","durationSeconds":99,"radiusPoints":-5,"opacity":4,"minMoveStreak":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: GalenaMoveHaloPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .ring)
        XCTAssertEqual(loaded.durationSeconds, GalenaMoveHaloSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.radiusPoints, GalenaMoveHaloSettings.minRadiusPoints)
        XCTAssertEqual(loaded.opacity, GalenaMoveHaloSettings.maxOpacity)
        XCTAssertEqual(loaded.minMoveStreak, GalenaMoveHaloSettings.minAllowedMoveStreak)
    }
}
