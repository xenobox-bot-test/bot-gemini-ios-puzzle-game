import XCTest
@testable import PuzzleGameCore

final class StilbiteTileBouncePreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: StilbiteTileBouncePreferences!

    override func setUp() {
        super.setUp()
        suiteName = "StilbiteTileBouncePreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = StilbiteTileBouncePreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), StilbiteTileBounceSettings())

        let custom = StilbiteTileBounceSettings(
            isEnabled: true,
            style: .crisp,
            durationSeconds: 0.56,
            bounceHeightPoints: 14.0,
            opacity: 0.94,
            minTileTier: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), StilbiteTileBounceSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = StilbiteTileBounceSettings(
            durationSeconds: .infinity,
            bounceHeightPoints: -0.0,
            opacity: -.infinity,
            minTileTier: 99
        )
        XCTAssertEqual(extreme.durationSeconds, StilbiteTileBounceSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.bounceHeightPoints, StilbiteTileBounceSettings.minBounceHeightPoints)
        XCTAssertEqual(extreme.bounceHeightPoints.sign, .plus)
        XCTAssertEqual(extreme.opacity, StilbiteTileBounceSettings.minOpacity)
        XCTAssertEqual(extreme.minTileTier, StilbiteTileBounceSettings.maxAllowedTileTier)

        let nanValues = StilbiteTileBounceSettings(
            durationSeconds: .nan,
            bounceHeightPoints: .nan,
            opacity: .nan,
            minTileTier: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, StilbiteTileBounceSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.bounceHeightPoints, StilbiteTileBounceSettings.defaultBounceHeightPoints)
        XCTAssertEqual(nanValues.opacity, StilbiteTileBounceSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minTileTier, StilbiteTileBounceSettings.minAllowedTileTier)
    }

    func testResolvedBounceWhenDisabledOffOrBelowThreshold() {
        let disabled = StilbiteTileBounceSettings(isEnabled: false, style: .spring)
        XCTAssertFalse(disabled.resolvedBounce(tileTier: 4, heightScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = StilbiteTileBounceSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedBounce(tileTier: 4, heightScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = StilbiteTileBounceSettings(isEnabled: true, style: .gentle, minTileTier: 5)
        let belowPlan = settings.resolvedBounce(tileTier: 2, heightScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
    }

    func testResolvedBounceAdaptsToReduceMotion() {
        let settings = StilbiteTileBounceSettings(
            isEnabled: true,
            style: .crisp,
            durationSeconds: 0.45,
            bounceHeightPoints: 12.0,
            opacity: 0.9,
            minTileTier: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedBounce(tileTier: 4, heightScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .gentle)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.bounceHeightPoints, 0.0)
    }

    func testResolvedBounceHandlesNonFiniteAndNegativeZeroScale() {
        let settings = StilbiteTileBounceSettings(
            isEnabled: true,
            style: .spring,
            durationSeconds: 0.34,
            bounceHeightPoints: 10.0,
            opacity: 0.88,
            minTileTier: 1,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedBounce(tileTier: 4, heightScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.bounceHeightPoints, 20.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedBounce(tileTier: 4, heightScale: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.bounceHeightPoints, 10.0, accuracy: 0.001)

        let nanPlan = settings.resolvedBounce(tileTier: 4, heightScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.bounceHeightPoints, 10.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedBounce(tileTier: 4, heightScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.bounceHeightPoints, 5.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: StilbiteTileBouncePreferences.storageKey)
        XCTAssertEqual(preferences.load(), StilbiteTileBounceSettings())

        let outOfRange = #"{"isEnabled":true,"style":"spring","durationSeconds":99,"bounceHeightPoints":-10,"opacity":4,"minTileTier":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: StilbiteTileBouncePreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .spring)
        XCTAssertEqual(loaded.durationSeconds, StilbiteTileBounceSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.bounceHeightPoints, StilbiteTileBounceSettings.minBounceHeightPoints)
        XCTAssertEqual(loaded.opacity, StilbiteTileBounceSettings.maxOpacity)
        XCTAssertEqual(loaded.minTileTier, StilbiteTileBounceSettings.minAllowedTileTier)
    }
}
