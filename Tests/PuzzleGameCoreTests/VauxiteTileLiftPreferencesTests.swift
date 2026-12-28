import XCTest
@testable import PuzzleGameCore

final class VauxiteTileLiftPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: VauxiteTileLiftPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "VauxiteTileLiftPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = VauxiteTileLiftPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), VauxiteTileLiftSettings())

        let custom = VauxiteTileLiftSettings(
            isEnabled: true,
            style: .crisp,
            durationSeconds: 0.45,
            liftPoints: 12.0,
            opacity: 0.92,
            minTileTier: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), VauxiteTileLiftSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = VauxiteTileLiftSettings(
            durationSeconds: .infinity,
            liftPoints: -0.0,
            opacity: -.infinity,
            minTileTier: 99
        )
        XCTAssertEqual(extreme.durationSeconds, VauxiteTileLiftSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.liftPoints, VauxiteTileLiftSettings.minLiftPoints)
        XCTAssertEqual(extreme.liftPoints.sign, .plus)
        XCTAssertEqual(extreme.opacity, VauxiteTileLiftSettings.minOpacity)
        XCTAssertEqual(extreme.minTileTier, VauxiteTileLiftSettings.maxAllowedTileTier)

        let nanValues = VauxiteTileLiftSettings(
            durationSeconds: .nan,
            liftPoints: .nan,
            opacity: .nan,
            minTileTier: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, VauxiteTileLiftSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.liftPoints, VauxiteTileLiftSettings.defaultLiftPoints)
        XCTAssertEqual(nanValues.opacity, VauxiteTileLiftSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minTileTier, VauxiteTileLiftSettings.minAllowedTileTier)
    }

    func testResolvedLiftWhenDisabledOffOrBelowThreshold() {
        let disabled = VauxiteTileLiftSettings(isEnabled: false, style: .buoyant)
        XCTAssertFalse(disabled.resolvedLift(tileTier: 4, liftScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = VauxiteTileLiftSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedLift(tileTier: 4, liftScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = VauxiteTileLiftSettings(isEnabled: true, style: .gentle, minTileTier: 5)
        let belowPlan = settings.resolvedLift(tileTier: 2, liftScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
    }

    func testResolvedLiftAdaptsToReduceMotion() {
        let settings = VauxiteTileLiftSettings(
            isEnabled: true,
            style: .crisp,
            durationSeconds: 0.4,
            liftPoints: 10.0,
            opacity: 0.9,
            minTileTier: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedLift(tileTier: 4, liftScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .gentle)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.liftPoints, 0.0)
    }

    func testResolvedLiftHandlesNonFiniteAndNegativeZeroScale() {
        let settings = VauxiteTileLiftSettings(
            isEnabled: true,
            style: .buoyant,
            durationSeconds: 0.3,
            liftPoints: 8.0,
            opacity: 0.85,
            minTileTier: 1,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedLift(tileTier: 4, liftScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.liftPoints, 16.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedLift(tileTier: 4, liftScale: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.liftPoints, 8.0, accuracy: 0.001)

        let nanPlan = settings.resolvedLift(tileTier: 4, liftScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.liftPoints, 8.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedLift(tileTier: 4, liftScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.liftPoints, 4.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: VauxiteTileLiftPreferences.storageKey)
        XCTAssertEqual(preferences.load(), VauxiteTileLiftSettings())

        let outOfRange = #"{"isEnabled":true,"style":"buoyant","durationSeconds":99,"liftPoints":-10,"opacity":4,"minTileTier":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: VauxiteTileLiftPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .buoyant)
        XCTAssertEqual(loaded.durationSeconds, VauxiteTileLiftSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.liftPoints, VauxiteTileLiftSettings.minLiftPoints)
        XCTAssertEqual(loaded.opacity, VauxiteTileLiftSettings.maxOpacity)
        XCTAssertEqual(loaded.minTileTier, VauxiteTileLiftSettings.minAllowedTileTier)
    }
}
