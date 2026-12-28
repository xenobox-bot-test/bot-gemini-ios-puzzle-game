import XCTest
@testable import PuzzleGameCore

final class BixbiteMatchFlarePreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: BixbiteMatchFlarePreferences!

    override func setUp() {
        super.setUp()
        suiteName = "BixbiteMatchFlarePreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = BixbiteMatchFlarePreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), BixbiteMatchFlareSettings())

        let custom = BixbiteMatchFlareSettings(
            isEnabled: true,
            style: .crown,
            durationSeconds: 0.9,
            radiusPoints: 38.0,
            opacity: 0.92,
            minMatchSize: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), BixbiteMatchFlareSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = BixbiteMatchFlareSettings(
            durationSeconds: .infinity,
            radiusPoints: -0.0,
            opacity: -.infinity,
            minMatchSize: 99
        )
        XCTAssertEqual(extreme.durationSeconds, BixbiteMatchFlareSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.radiusPoints, BixbiteMatchFlareSettings.minRadiusPoints)
        XCTAssertEqual(extreme.radiusPoints.sign, .plus)
        XCTAssertEqual(extreme.opacity, BixbiteMatchFlareSettings.minOpacity)
        XCTAssertEqual(extreme.minMatchSize, BixbiteMatchFlareSettings.maxAllowedMatchSize)

        let nanValues = BixbiteMatchFlareSettings(
            durationSeconds: .nan,
            radiusPoints: .nan,
            opacity: .nan,
            minMatchSize: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, BixbiteMatchFlareSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.radiusPoints, BixbiteMatchFlareSettings.defaultRadiusPoints)
        XCTAssertEqual(nanValues.opacity, BixbiteMatchFlareSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minMatchSize, BixbiteMatchFlareSettings.minAllowedMatchSize)
    }

    func testResolvedFlareWhenDisabledOffOrBelowThreshold() {
        let disabled = BixbiteMatchFlareSettings(isEnabled: false, style: .bloom)
        XCTAssertFalse(disabled.resolvedFlare(matchSize: 5, radiusScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = BixbiteMatchFlareSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedFlare(matchSize: 5, radiusScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = BixbiteMatchFlareSettings(isEnabled: true, style: .spark, minMatchSize: 4)
        let belowPlan = settings.resolvedFlare(matchSize: 2, radiusScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
    }

    func testResolvedFlareAdaptsToReduceMotion() {
        let settings = BixbiteMatchFlareSettings(
            isEnabled: true,
            style: .crown,
            durationSeconds: 0.85,
            radiusPoints: 28.0,
            opacity: 0.84,
            minMatchSize: 3,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedFlare(matchSize: 4, radiusScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .spark)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.radiusPoints, 28.0, accuracy: 0.001)
    }

    func testResolvedFlareHandlesNonFiniteAndNegativeZeroScale() {
        let settings = BixbiteMatchFlareSettings(
            isEnabled: true,
            style: .bloom,
            durationSeconds: 0.5,
            radiusPoints: 24.0,
            opacity: 0.8,
            minMatchSize: 3,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedFlare(matchSize: 4, radiusScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.radiusPoints, 48.0, accuracy: 0.001)

        let nanPlan = settings.resolvedFlare(matchSize: 4, radiusScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.radiusPoints, 24.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedFlare(matchSize: 4, radiusScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.radiusPoints, 12.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: BixbiteMatchFlarePreferences.storageKey)
        XCTAssertEqual(preferences.load(), BixbiteMatchFlareSettings())

        let outOfRange = #"{"isEnabled":true,"style":"bloom","durationSeconds":99,"radiusPoints":-5,"opacity":4,"minMatchSize":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: BixbiteMatchFlarePreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .bloom)
        XCTAssertEqual(loaded.durationSeconds, BixbiteMatchFlareSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.radiusPoints, BixbiteMatchFlareSettings.minRadiusPoints)
        XCTAssertEqual(loaded.opacity, BixbiteMatchFlareSettings.maxOpacity)
        XCTAssertEqual(loaded.minMatchSize, BixbiteMatchFlareSettings.minAllowedMatchSize)
    }
}
