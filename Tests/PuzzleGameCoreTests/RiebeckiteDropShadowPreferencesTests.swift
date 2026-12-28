import XCTest
@testable import PuzzleGameCore

final class RiebeckiteDropShadowPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: RiebeckiteDropShadowPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "RiebeckiteDropShadowPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = RiebeckiteDropShadowPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), RiebeckiteDropShadowSettings())

        let custom = RiebeckiteDropShadowSettings(
            isEnabled: true,
            style: .deep,
            durationSeconds: 0.72,
            shadowRadius: 14.0,
            opacity: 0.65,
            minElevationTier: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), RiebeckiteDropShadowSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = RiebeckiteDropShadowSettings(
            durationSeconds: .infinity,
            shadowRadius: -0.0,
            opacity: -.infinity,
            minElevationTier: 99
        )
        XCTAssertEqual(extreme.durationSeconds, RiebeckiteDropShadowSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.shadowRadius, RiebeckiteDropShadowSettings.minShadowRadius)
        XCTAssertEqual(extreme.shadowRadius.sign, .plus)
        XCTAssertEqual(extreme.opacity, RiebeckiteDropShadowSettings.minOpacity)
        XCTAssertEqual(extreme.minElevationTier, RiebeckiteDropShadowSettings.maxAllowedElevationTier)

        let nanValues = RiebeckiteDropShadowSettings(
            durationSeconds: .nan,
            shadowRadius: .nan,
            opacity: .nan,
            minElevationTier: -2
        )
        XCTAssertEqual(nanValues.durationSeconds, RiebeckiteDropShadowSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.shadowRadius, RiebeckiteDropShadowSettings.defaultShadowRadius)
        XCTAssertEqual(nanValues.opacity, RiebeckiteDropShadowSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minElevationTier, RiebeckiteDropShadowSettings.minAllowedElevationTier)
    }

    func testResolvedShadowWhenDisabledOffOrBelowThreshold() {
        let disabled = RiebeckiteDropShadowSettings(isEnabled: false, style: .crisp)
        XCTAssertFalse(disabled.resolvedShadow(elevationTier: 3, radiusScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = RiebeckiteDropShadowSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedShadow(elevationTier: 3, radiusScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = RiebeckiteDropShadowSettings(isEnabled: true, style: .soft, minElevationTier: 5)
        let belowPlan = settings.resolvedShadow(elevationTier: 2, radiusScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.shadowRadius.sign, .plus)
    }

    func testResolvedShadowAdaptsToReduceMotion() {
        let settings = RiebeckiteDropShadowSettings(
            isEnabled: true,
            style: .deep,
            durationSeconds: 0.8,
            shadowRadius: 12.0,
            opacity: 0.55,
            minElevationTier: 1,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedShadow(elevationTier: 3, radiusScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .soft)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.shadowRadius, 12.0, accuracy: 0.001)
    }

    func testResolvedShadowHandlesNonFiniteAndNegativeZeroScale() {
        let settings = RiebeckiteDropShadowSettings(
            isEnabled: true,
            style: .crisp,
            durationSeconds: 0.4,
            shadowRadius: 8.0,
            opacity: 0.45,
            minElevationTier: 1,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedShadow(elevationTier: 2, radiusScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.shadowRadius, 16.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedShadow(elevationTier: 2, radiusScale: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.shadowRadius, 4.0, accuracy: 0.001)

        let nanPlan = settings.resolvedShadow(elevationTier: 2, radiusScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.shadowRadius, 8.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedShadow(elevationTier: 2, radiusScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.shadowRadius, 4.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: RiebeckiteDropShadowPreferences.storageKey)
        XCTAssertEqual(preferences.load(), RiebeckiteDropShadowSettings())

        let outOfRange = #"{"isEnabled":true,"style":"crisp","durationSeconds":35,"shadowRadius":-4,"opacity":3,"minElevationTier":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: RiebeckiteDropShadowPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .crisp)
        XCTAssertEqual(loaded.durationSeconds, RiebeckiteDropShadowSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.shadowRadius, RiebeckiteDropShadowSettings.minShadowRadius)
        XCTAssertEqual(loaded.opacity, RiebeckiteDropShadowSettings.maxOpacity)
        XCTAssertEqual(loaded.minElevationTier, RiebeckiteDropShadowSettings.minAllowedElevationTier)
    }
}
