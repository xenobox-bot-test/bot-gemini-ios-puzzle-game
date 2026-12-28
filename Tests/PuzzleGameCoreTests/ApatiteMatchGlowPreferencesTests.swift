import XCTest
@testable import PuzzleGameCore

final class ApatiteMatchGlowPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: ApatiteMatchGlowPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "ApatiteMatchGlowPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = ApatiteMatchGlowPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), ApatiteMatchGlowSettings())

        let custom = ApatiteMatchGlowSettings(
            isEnabled: true,
            style: .prism,
            durationSeconds: 0.95,
            radiusPoints: 40.0,
            opacity: 0.9,
            minMatchSize: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), ApatiteMatchGlowSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = ApatiteMatchGlowSettings(
            durationSeconds: .infinity,
            radiusPoints: -0.0,
            opacity: -.infinity,
            minMatchSize: 99
        )
        XCTAssertEqual(extreme.durationSeconds, ApatiteMatchGlowSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.radiusPoints, ApatiteMatchGlowSettings.minRadiusPoints)
        XCTAssertEqual(extreme.radiusPoints.sign, .plus)
        XCTAssertEqual(extreme.opacity, ApatiteMatchGlowSettings.minOpacity)
        XCTAssertEqual(extreme.minMatchSize, ApatiteMatchGlowSettings.maxAllowedMatchSize)

        let nanValues = ApatiteMatchGlowSettings(
            durationSeconds: .nan,
            radiusPoints: .nan,
            opacity: .nan,
            minMatchSize: -5
        )
        XCTAssertEqual(nanValues.durationSeconds, ApatiteMatchGlowSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.radiusPoints, ApatiteMatchGlowSettings.defaultRadiusPoints)
        XCTAssertEqual(nanValues.opacity, ApatiteMatchGlowSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minMatchSize, ApatiteMatchGlowSettings.minAllowedMatchSize)
    }

    func testResolvedGlowWhenDisabledOffOrBelowThreshold() {
        let disabled = ApatiteMatchGlowSettings(isEnabled: false, style: .bloom)
        XCTAssertFalse(disabled.resolvedGlow(matchSize: 5, intensityScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = ApatiteMatchGlowSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedGlow(matchSize: 5, intensityScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = ApatiteMatchGlowSettings(isEnabled: true, style: .halo, minMatchSize: 4)
        let belowPlan = settings.resolvedGlow(matchSize: 3, intensityScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
    }

    func testResolvedGlowAdaptsToReduceMotion() {
        let settings = ApatiteMatchGlowSettings(
            isEnabled: true,
            style: .prism,
            durationSeconds: 0.85,
            radiusPoints: 30.0,
            opacity: 0.82,
            minMatchSize: 3,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedGlow(matchSize: 4, intensityScale: 1.6, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .halo)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.radiusPoints, 30.0, accuracy: 0.001)
    }

    func testResolvedGlowHandlesNonFiniteAndNegativeZeroScale() {
        let settings = ApatiteMatchGlowSettings(
            isEnabled: true,
            style: .bloom,
            durationSeconds: 0.52,
            radiusPoints: 20.0,
            opacity: 0.78,
            minMatchSize: 3,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedGlow(matchSize: 4, intensityScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.radiusPoints, 40.0, accuracy: 0.001)

        let nanPlan = settings.resolvedGlow(matchSize: 4, intensityScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.radiusPoints, 20.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedGlow(matchSize: 4, intensityScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.radiusPoints, 10.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: ApatiteMatchGlowPreferences.storageKey)
        XCTAssertEqual(preferences.load(), ApatiteMatchGlowSettings())

        let outOfRange = #"{"isEnabled":true,"style":"bloom","durationSeconds":99,"radiusPoints":-5,"opacity":4,"minMatchSize":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: ApatiteMatchGlowPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .bloom)
        XCTAssertEqual(loaded.durationSeconds, ApatiteMatchGlowSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.radiusPoints, ApatiteMatchGlowSettings.minRadiusPoints)
        XCTAssertEqual(loaded.opacity, ApatiteMatchGlowSettings.maxOpacity)
        XCTAssertEqual(loaded.minMatchSize, ApatiteMatchGlowSettings.minAllowedMatchSize)
    }
}
