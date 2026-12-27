import XCTest
@testable import PuzzleGameCore

final class EudialyteMatchFlarePreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: EudialyteMatchFlarePreferences!

    override func setUp() {
        super.setUp()
        suiteName = "EudialyteMatchFlarePreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = EudialyteMatchFlarePreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), EudialyteMatchFlareSettings())

        let custom = EudialyteMatchFlareSettings(
            isEnabled: true,
            style: .radial,
            durationSeconds: 0.9,
            radiusPoints: 48.0,
            opacity: 0.78,
            minMatchSize: 5,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), EudialyteMatchFlareSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = EudialyteMatchFlareSettings(
            durationSeconds: .infinity,
            radiusPoints: -0.0,
            opacity: -.infinity,
            minMatchSize: 99
        )
        XCTAssertEqual(extreme.durationSeconds, EudialyteMatchFlareSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.radiusPoints, EudialyteMatchFlareSettings.minRadiusPoints)
        XCTAssertEqual(extreme.radiusPoints.sign, .plus)
        XCTAssertEqual(extreme.opacity, EudialyteMatchFlareSettings.minOpacity)
        XCTAssertEqual(extreme.minMatchSize, EudialyteMatchFlareSettings.maxAllowedMatchSize)

        let nanValues = EudialyteMatchFlareSettings(
            durationSeconds: .nan,
            radiusPoints: .nan,
            opacity: .nan,
            minMatchSize: -2
        )
        XCTAssertEqual(nanValues.durationSeconds, EudialyteMatchFlareSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.radiusPoints, EudialyteMatchFlareSettings.defaultRadiusPoints)
        XCTAssertEqual(nanValues.opacity, EudialyteMatchFlareSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minMatchSize, EudialyteMatchFlareSettings.minAllowedMatchSize)
    }

    func testResolvedFlareWhenDisabledOffOrBelowThreshold() {
        let disabled = EudialyteMatchFlareSettings(isEnabled: false, style: .star)
        XCTAssertFalse(disabled.resolvedFlare(matchSize: 6, flareScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = EudialyteMatchFlareSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedFlare(matchSize: 6, flareScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = EudialyteMatchFlareSettings(isEnabled: true, style: .flash, minMatchSize: 4)
        let belowPlan = settings.resolvedFlare(matchSize: 3, flareScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
    }

    func testResolvedFlareAdaptsToReduceMotion() {
        let settings = EudialyteMatchFlareSettings(
            isEnabled: true,
            style: .radial,
            durationSeconds: 0.7,
            radiusPoints: 34.0,
            opacity: 0.9,
            minMatchSize: 3,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedFlare(matchSize: 4, flareScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .flash)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.radiusPoints, 34.0, accuracy: 0.001)
    }

    func testResolvedFlareHandlesNonFiniteAndNegativeZeroScale() {
        let settings = EudialyteMatchFlareSettings(
            isEnabled: true,
            style: .star,
            durationSeconds: 0.5,
            radiusPoints: 24.0,
            opacity: 0.86,
            minMatchSize: 3,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedFlare(matchSize: 4, flareScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.radiusPoints, 48.0, accuracy: 0.001)

        let nanPlan = settings.resolvedFlare(matchSize: 4, flareScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.radiusPoints, 24.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedFlare(matchSize: 4, flareScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.radiusPoints, 12.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: EudialyteMatchFlarePreferences.storageKey)
        XCTAssertEqual(preferences.load(), EudialyteMatchFlareSettings())

        let outOfRange = #"{"isEnabled":true,"style":"star","durationSeconds":99,"radiusPoints":-5,"opacity":4,"minMatchSize":-2,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: EudialyteMatchFlarePreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .star)
        XCTAssertEqual(loaded.durationSeconds, EudialyteMatchFlareSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.radiusPoints, EudialyteMatchFlareSettings.minRadiusPoints)
        XCTAssertEqual(loaded.opacity, EudialyteMatchFlareSettings.maxOpacity)
        XCTAssertEqual(loaded.minMatchSize, EudialyteMatchFlareSettings.minAllowedMatchSize)
    }
}
