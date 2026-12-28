import XCTest
@testable import PuzzleGameCore

final class ZoisiteTileFrostPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: ZoisiteTileFrostPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "ZoisiteTileFrostPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = ZoisiteTileFrostPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), ZoisiteTileFrostSettings())

        let custom = ZoisiteTileFrostSettings(
            isEnabled: true,
            style: .crystal,
            durationSeconds: 1.0,
            frostRatio: 0.82,
            opacity: 0.9,
            minFreezeTurns: 2,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), ZoisiteTileFrostSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = ZoisiteTileFrostSettings(
            durationSeconds: .infinity,
            frostRatio: -0.0,
            opacity: -.infinity,
            minFreezeTurns: 50
        )
        XCTAssertEqual(extreme.durationSeconds, ZoisiteTileFrostSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.frostRatio, ZoisiteTileFrostSettings.minFrostRatio)
        XCTAssertEqual(extreme.frostRatio.sign, .plus)
        XCTAssertEqual(extreme.opacity, ZoisiteTileFrostSettings.minOpacity)
        XCTAssertEqual(extreme.minFreezeTurns, ZoisiteTileFrostSettings.maxAllowedFreezeTurns)

        let nanValues = ZoisiteTileFrostSettings(
            durationSeconds: .nan,
            frostRatio: .nan,
            opacity: .nan,
            minFreezeTurns: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, ZoisiteTileFrostSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.frostRatio, ZoisiteTileFrostSettings.defaultFrostRatio)
        XCTAssertEqual(nanValues.opacity, ZoisiteTileFrostSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minFreezeTurns, ZoisiteTileFrostSettings.minAllowedFreezeTurns)
    }

    func testResolvedFrostWhenDisabledOffOrBelowThreshold() {
        let disabled = ZoisiteTileFrostSettings(isEnabled: false, style: .rime)
        XCTAssertFalse(disabled.resolvedFrost(freezeTurns: 3, frostScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = ZoisiteTileFrostSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedFrost(freezeTurns: 3, frostScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = ZoisiteTileFrostSettings(isEnabled: true, style: .mist, minFreezeTurns: 5)
        let belowPlan = settings.resolvedFrost(freezeTurns: 2, frostScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
    }

    func testResolvedFrostAdaptsToReduceMotion() {
        let settings = ZoisiteTileFrostSettings(
            isEnabled: true,
            style: .crystal,
            durationSeconds: 0.9,
            frostRatio: 0.8,
            opacity: 0.85,
            minFreezeTurns: 1,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedFrost(freezeTurns: 2, frostScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .mist)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.frostRatio, 0.0)
    }

    func testResolvedFrostHandlesNonFiniteAndNegativeZeroScale() {
        let settings = ZoisiteTileFrostSettings(
            isEnabled: true,
            style: .rime,
            durationSeconds: 0.58,
            frostRatio: 0.4,
            opacity: 0.74,
            minFreezeTurns: 1,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedFrost(freezeTurns: 2, frostScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.frostRatio, 0.8, accuracy: 0.001)

        let negInfPlan = settings.resolvedFrost(freezeTurns: 2, frostScale: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.frostRatio, 0.4, accuracy: 0.001)

        let nanPlan = settings.resolvedFrost(freezeTurns: 2, frostScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.frostRatio, 0.4, accuracy: 0.001)

        let negZeroPlan = settings.resolvedFrost(freezeTurns: 2, frostScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.frostRatio, 0.2, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: ZoisiteTileFrostPreferences.storageKey)
        XCTAssertEqual(preferences.load(), ZoisiteTileFrostSettings())

        let outOfRange = #"{"isEnabled":true,"style":"rime","durationSeconds":99,"frostRatio":-1,"opacity":4,"minFreezeTurns":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: ZoisiteTileFrostPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .rime)
        XCTAssertEqual(loaded.durationSeconds, ZoisiteTileFrostSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.frostRatio, ZoisiteTileFrostSettings.minFrostRatio)
        XCTAssertEqual(loaded.opacity, ZoisiteTileFrostSettings.maxOpacity)
        XCTAssertEqual(loaded.minFreezeTurns, ZoisiteTileFrostSettings.minAllowedFreezeTurns)
    }
}
