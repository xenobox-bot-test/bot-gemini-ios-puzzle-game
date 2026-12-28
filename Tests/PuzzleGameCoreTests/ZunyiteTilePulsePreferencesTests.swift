import XCTest
@testable import PuzzleGameCore

final class ZunyiteTilePulsePreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: ZunyiteTilePulsePreferences!

    override func setUp() {
        super.setUp()
        suiteName = "ZunyiteTilePulsePreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = ZunyiteTilePulsePreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), ZunyiteTilePulseSettings())

        let custom = ZunyiteTilePulseSettings(
            isEnabled: true,
            style: .surge,
            durationSeconds: 0.72,
            scaleBoost: 1.24,
            opacity: 0.92,
            minTileTier: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), ZunyiteTilePulseSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = ZunyiteTilePulseSettings(
            durationSeconds: .infinity,
            scaleBoost: -0.0,
            opacity: -.infinity,
            minTileTier: 99
        )
        XCTAssertEqual(extreme.durationSeconds, ZunyiteTilePulseSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.scaleBoost, ZunyiteTilePulseSettings.minScaleBoost)
        XCTAssertEqual(extreme.scaleBoost.sign, .plus)
        XCTAssertEqual(extreme.opacity, ZunyiteTilePulseSettings.minOpacity)
        XCTAssertEqual(extreme.minTileTier, ZunyiteTilePulseSettings.maxAllowedTileTier)

        let nanValues = ZunyiteTilePulseSettings(
            durationSeconds: .nan,
            scaleBoost: .nan,
            opacity: .nan,
            minTileTier: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, ZunyiteTilePulseSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.scaleBoost, ZunyiteTilePulseSettings.defaultScaleBoost)
        XCTAssertEqual(nanValues.opacity, ZunyiteTilePulseSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minTileTier, ZunyiteTilePulseSettings.minAllowedTileTier)
    }

    func testResolvedPulseWhenDisabledOffOrBelowThreshold() {
        let disabled = ZunyiteTilePulseSettings(isEnabled: false, style: .halo)
        XCTAssertFalse(disabled.resolvedPulse(tileTier: 4, pulseMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = ZunyiteTilePulseSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedPulse(tileTier: 4, pulseMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = ZunyiteTilePulseSettings(isEnabled: true, style: .steady, minTileTier: 5)
        let belowPlan = settings.resolvedPulse(tileTier: 2, pulseMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
    }

    func testResolvedPulseAdaptsToReduceMotion() {
        let settings = ZunyiteTilePulseSettings(
            isEnabled: true,
            style: .surge,
            durationSeconds: 0.6,
            scaleBoost: 1.2,
            opacity: 0.88,
            minTileTier: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedPulse(tileTier: 4, pulseMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .steady)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.scaleBoost, 1.0)
    }

    func testResolvedPulseHandlesNonFiniteAndNegativeZeroMultiplier() {
        let settings = ZunyiteTilePulseSettings(
            isEnabled: true,
            style: .halo,
            durationSeconds: 0.36,
            scaleBoost: 1.2,
            opacity: 0.86,
            minTileTier: 1,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedPulse(tileTier: 4, pulseMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.scaleBoost, 1.4, accuracy: 0.001)

        let negInfPlan = settings.resolvedPulse(tileTier: 4, pulseMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.scaleBoost, 1.2, accuracy: 0.001)

        let nanPlan = settings.resolvedPulse(tileTier: 4, pulseMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.scaleBoost, 1.2, accuracy: 0.001)

        let negZeroPlan = settings.resolvedPulse(tileTier: 4, pulseMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.scaleBoost, 1.1, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: ZunyiteTilePulsePreferences.storageKey)
        XCTAssertEqual(preferences.load(), ZunyiteTilePulseSettings())

        let outOfRange = #"{"isEnabled":true,"style":"halo","durationSeconds":99,"scaleBoost":0.1,"opacity":4,"minTileTier":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: ZunyiteTilePulsePreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .halo)
        XCTAssertEqual(loaded.durationSeconds, ZunyiteTilePulseSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.scaleBoost, ZunyiteTilePulseSettings.minScaleBoost)
        XCTAssertEqual(loaded.opacity, ZunyiteTilePulseSettings.maxOpacity)
        XCTAssertEqual(loaded.minTileTier, ZunyiteTilePulseSettings.minAllowedTileTier)
    }
}
