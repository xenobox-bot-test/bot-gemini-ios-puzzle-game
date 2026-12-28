import XCTest
@testable import PuzzleGameCore

final class RoscoeliteTileLiftPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: RoscoeliteTileLiftPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "RoscoeliteTileLiftPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = RoscoeliteTileLiftPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), RoscoeliteTileLiftSettings())

        let custom = RoscoeliteTileLiftSettings(
            isEnabled: true,
            style: .pop,
            durationSeconds: 0.9,
            liftOffset: 10.0,
            opacity: 0.92,
            minMatchedTiles: 5,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), RoscoeliteTileLiftSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = RoscoeliteTileLiftSettings(
            durationSeconds: .infinity,
            liftOffset: -0.0,
            opacity: -.infinity,
            minMatchedTiles: 999
        )
        XCTAssertEqual(extreme.durationSeconds, RoscoeliteTileLiftSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.liftOffset, RoscoeliteTileLiftSettings.minLiftOffset)
        XCTAssertEqual(extreme.liftOffset.sign, .plus)
        XCTAssertEqual(extreme.opacity, RoscoeliteTileLiftSettings.minOpacity)
        XCTAssertEqual(extreme.minMatchedTiles, RoscoeliteTileLiftSettings.maxAllowedMatchedTiles)

        let nanValues = RoscoeliteTileLiftSettings(
            durationSeconds: .nan,
            liftOffset: .nan,
            opacity: .nan,
            minMatchedTiles: 0
        )
        XCTAssertEqual(nanValues.durationSeconds, RoscoeliteTileLiftSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.liftOffset, RoscoeliteTileLiftSettings.defaultLiftOffset)
        XCTAssertEqual(nanValues.opacity, RoscoeliteTileLiftSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minMatchedTiles, RoscoeliteTileLiftSettings.minAllowedMatchedTiles)
    }

    func testResolvedLiftWhenDisabledOffOrBelowThreshold() {
        let disabled = RoscoeliteTileLiftSettings(isEnabled: false, style: .spring)
        XCTAssertFalse(disabled.resolvedLift(matchedTiles: 6, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = RoscoeliteTileLiftSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedLift(matchedTiles: 6, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = RoscoeliteTileLiftSettings(isEnabled: true, style: .gentle, minMatchedTiles: 4)
        let belowPlan = settings.resolvedLift(matchedTiles: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.liftOffset.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedLiftAdaptsToReduceMotion() {
        let settings = RoscoeliteTileLiftSettings(
            isEnabled: true,
            style: .pop,
            durationSeconds: 1.2,
            liftOffset: 10.0,
            opacity: 0.85,
            minMatchedTiles: 3,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedLift(matchedTiles: 5, scaleMultiplier: 1.6, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .gentle)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.liftOffset, 0.0)
    }

    func testResolvedLiftHandlesNonFiniteAndNegativeZeroScale() {
        let settings = RoscoeliteTileLiftSettings(
            isEnabled: true,
            style: .spring,
            durationSeconds: 0.42,
            liftOffset: 8.0,
            opacity: 0.84,
            minMatchedTiles: 3,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedLift(matchedTiles: 5, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.liftOffset, 16.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedLift(matchedTiles: 5, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.liftOffset, 4.0, accuracy: 0.001)

        let nanPlan = settings.resolvedLift(matchedTiles: 5, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.liftOffset, 8.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedLift(matchedTiles: 5, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.liftOffset, 4.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: RoscoeliteTileLiftPreferences.storageKey)
        XCTAssertEqual(preferences.load(), RoscoeliteTileLiftSettings())

        let outOfRange = #"{"isEnabled":true,"style":"spring","durationSeconds":20,"liftOffset":0.2,"opacity":4,"minMatchedTiles":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: RoscoeliteTileLiftPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .spring)
        XCTAssertEqual(loaded.durationSeconds, RoscoeliteTileLiftSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.liftOffset, RoscoeliteTileLiftSettings.minLiftOffset)
        XCTAssertEqual(loaded.opacity, RoscoeliteTileLiftSettings.maxOpacity)
        XCTAssertEqual(loaded.minMatchedTiles, RoscoeliteTileLiftSettings.minAllowedMatchedTiles)
    }
}
