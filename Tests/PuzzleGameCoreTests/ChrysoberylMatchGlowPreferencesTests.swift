import XCTest
@testable import PuzzleGameCore

final class ChrysoberylMatchGlowPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: ChrysoberylMatchGlowPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "ChrysoberylMatchGlowPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = ChrysoberylMatchGlowPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), ChrysoberylMatchGlowSettings())

        let custom = ChrysoberylMatchGlowSettings(
            isEnabled: true,
            style: .halo,
            durationSeconds: 0.72,
            radiusPoints: 22.0,
            opacity: 0.9,
            minMatchLength: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), ChrysoberylMatchGlowSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = ChrysoberylMatchGlowSettings(
            durationSeconds: .infinity,
            radiusPoints: -0.0,
            opacity: -.infinity,
            minMatchLength: 99
        )
        XCTAssertEqual(extreme.durationSeconds, ChrysoberylMatchGlowSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.radiusPoints, ChrysoberylMatchGlowSettings.minRadiusPoints)
        XCTAssertEqual(extreme.radiusPoints.sign, .plus)
        XCTAssertEqual(extreme.opacity, ChrysoberylMatchGlowSettings.minOpacity)
        XCTAssertEqual(extreme.minMatchLength, ChrysoberylMatchGlowSettings.maxAllowedMatchLength)

        let nanValues = ChrysoberylMatchGlowSettings(
            durationSeconds: .nan,
            radiusPoints: .nan,
            opacity: .nan,
            minMatchLength: -2
        )
        XCTAssertEqual(nanValues.durationSeconds, ChrysoberylMatchGlowSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.radiusPoints, ChrysoberylMatchGlowSettings.defaultRadiusPoints)
        XCTAssertEqual(nanValues.opacity, ChrysoberylMatchGlowSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minMatchLength, ChrysoberylMatchGlowSettings.minAllowedMatchLength)
    }

    func testResolvedGlowWhenDisabledOffOrBelowThreshold() {
        let disabled = ChrysoberylMatchGlowSettings(isEnabled: false, style: .prism)
        XCTAssertFalse(disabled.resolvedGlow(matchLength: 4, radiusScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = ChrysoberylMatchGlowSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedGlow(matchLength: 4, radiusScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = ChrysoberylMatchGlowSettings(isEnabled: true, style: .honey, minMatchLength: 6)
        let belowPlan = settings.resolvedGlow(matchLength: 3, radiusScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
    }

    func testResolvedGlowAdaptsToReduceMotion() {
        let settings = ChrysoberylMatchGlowSettings(
            isEnabled: true,
            style: .halo,
            durationSeconds: 0.65,
            radiusPoints: 20.0,
            opacity: 0.85,
            minMatchLength: 3,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedGlow(matchLength: 4, radiusScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .honey)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.radiusPoints, 0.0)
    }

    func testResolvedGlowHandlesNonFiniteAndNegativeZeroScale() {
        let settings = ChrysoberylMatchGlowSettings(
            isEnabled: true,
            style: .prism,
            durationSeconds: 0.42,
            radiusPoints: 12.0,
            opacity: 0.78,
            minMatchLength: 3,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedGlow(matchLength: 4, radiusScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.radiusPoints, 24.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedGlow(matchLength: 4, radiusScale: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.radiusPoints, 12.0, accuracy: 0.001)

        let nanPlan = settings.resolvedGlow(matchLength: 4, radiusScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.radiusPoints, 12.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedGlow(matchLength: 4, radiusScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.radiusPoints, 6.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: ChrysoberylMatchGlowPreferences.storageKey)
        XCTAssertEqual(preferences.load(), ChrysoberylMatchGlowSettings())

        let outOfRange = #"{"isEnabled":true,"style":"prism","durationSeconds":99,"radiusPoints":-5,"opacity":4,"minMatchLength":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: ChrysoberylMatchGlowPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .prism)
        XCTAssertEqual(loaded.durationSeconds, ChrysoberylMatchGlowSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.radiusPoints, ChrysoberylMatchGlowSettings.minRadiusPoints)
        XCTAssertEqual(loaded.opacity, ChrysoberylMatchGlowSettings.maxOpacity)
        XCTAssertEqual(loaded.minMatchLength, ChrysoberylMatchGlowSettings.minAllowedMatchLength)
    }
}
