import XCTest
@testable import PuzzleGameCore

final class BenitoiteStarBurstPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: BenitoiteStarBurstPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "BenitoiteStarBurstPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = BenitoiteStarBurstPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), BenitoiteStarBurstSettings())

        let custom = BenitoiteStarBurstSettings(
            isEnabled: true,
            style: .nova,
            durationSeconds: 1.1,
            radiusPoints: 48.0,
            opacity: 0.92,
            rayCount: 12,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), BenitoiteStarBurstSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = BenitoiteStarBurstSettings(
            durationSeconds: .infinity,
            radiusPoints: -0.0,
            opacity: -.infinity,
            rayCount: 99
        )
        XCTAssertEqual(extreme.durationSeconds, BenitoiteStarBurstSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.radiusPoints, BenitoiteStarBurstSettings.minRadiusPoints)
        XCTAssertEqual(extreme.radiusPoints.sign, .plus)
        XCTAssertEqual(extreme.opacity, BenitoiteStarBurstSettings.minOpacity)
        XCTAssertEqual(extreme.rayCount, BenitoiteStarBurstSettings.maxAllowedRayCount)

        let nanValues = BenitoiteStarBurstSettings(
            durationSeconds: .nan,
            radiusPoints: .nan,
            opacity: .nan,
            rayCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, BenitoiteStarBurstSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.radiusPoints, BenitoiteStarBurstSettings.defaultRadiusPoints)
        XCTAssertEqual(nanValues.opacity, BenitoiteStarBurstSettings.defaultOpacity)
        XCTAssertEqual(nanValues.rayCount, BenitoiteStarBurstSettings.minAllowedRayCount)
    }

    func testResolvedBurstWhenDisabledOrOff() {
        let disabled = BenitoiteStarBurstSettings(isEnabled: false, style: .nova)
        let disabledPlan = disabled.resolvedBurst(burstScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(disabledPlan.isVisible)
        XCTAssertEqual(disabledPlan.rayCount, 0)
        XCTAssertEqual(disabledPlan.durationSeconds.sign, .plus)

        let offStyle = BenitoiteStarBurstSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedBurst(burstScale: 1.0, isReduceMotionEnabled: false).isVisible)
    }

    func testResolvedBurstAdaptsToReduceMotion() {
        let settings = BenitoiteStarBurstSettings(
            isEnabled: true,
            style: .nova,
            durationSeconds: 0.9,
            radiusPoints: 40.0,
            opacity: 0.9,
            rayCount: 10,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedBurst(burstScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .sparkle)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.radiusPoints, 0.0)
        XCTAssertEqual(plan.rayCount, BenitoiteStarBurstSettings.minAllowedRayCount)
    }

    func testResolvedBurstHandlesNonFiniteAndNegativeZeroScale() {
        let settings = BenitoiteStarBurstSettings(
            isEnabled: true,
            style: .radial,
            durationSeconds: 0.65,
            radiusPoints: 24.0,
            opacity: 0.88,
            rayCount: 8,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedBurst(burstScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.radiusPoints, 48.0, accuracy: 0.001)

        let nanPlan = settings.resolvedBurst(burstScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.radiusPoints, 24.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedBurst(burstScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.radiusPoints, 12.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: BenitoiteStarBurstPreferences.storageKey)
        XCTAssertEqual(preferences.load(), BenitoiteStarBurstSettings())

        let outOfRange = #"{"isEnabled":true,"style":"nova","durationSeconds":99,"radiusPoints":-5,"opacity":4,"rayCount":-3,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: BenitoiteStarBurstPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .nova)
        XCTAssertEqual(loaded.durationSeconds, BenitoiteStarBurstSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.radiusPoints, BenitoiteStarBurstSettings.minRadiusPoints)
        XCTAssertEqual(loaded.opacity, BenitoiteStarBurstSettings.maxOpacity)
        XCTAssertEqual(loaded.rayCount, BenitoiteStarBurstSettings.minAllowedRayCount)
    }
}
