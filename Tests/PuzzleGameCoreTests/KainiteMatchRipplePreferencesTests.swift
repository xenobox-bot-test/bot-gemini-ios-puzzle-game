import XCTest
@testable import PuzzleGameCore

final class KainiteMatchRipplePreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: KainiteMatchRipplePreferences!

    override func setUp() {
        super.setUp()
        suiteName = "KainiteMatchRipplePreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = KainiteMatchRipplePreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), KainiteMatchRippleSettings())

        let custom = KainiteMatchRippleSettings(
            isEnabled: true,
            style: .echo,
            durationSeconds: 0.9,
            spreadPoints: 36.0,
            opacity: 0.88,
            minMatchCount: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), KainiteMatchRippleSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = KainiteMatchRippleSettings(
            durationSeconds: .infinity,
            spreadPoints: -0.0,
            opacity: -.infinity,
            minMatchCount: 99
        )
        XCTAssertEqual(extreme.durationSeconds, KainiteMatchRippleSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.spreadPoints, KainiteMatchRippleSettings.minSpreadPoints)
        XCTAssertEqual(extreme.spreadPoints.sign, .plus)
        XCTAssertEqual(extreme.opacity, KainiteMatchRippleSettings.minOpacity)
        XCTAssertEqual(extreme.minMatchCount, KainiteMatchRippleSettings.maxAllowedMatchCount)

        let nanValues = KainiteMatchRippleSettings(
            durationSeconds: .nan,
            spreadPoints: .nan,
            opacity: .nan,
            minMatchCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, KainiteMatchRippleSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.spreadPoints, KainiteMatchRippleSettings.defaultSpreadPoints)
        XCTAssertEqual(nanValues.opacity, KainiteMatchRippleSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minMatchCount, KainiteMatchRippleSettings.minAllowedMatchCount)
    }

    func testResolvedRippleWhenDisabledOffOrBelowThreshold() {
        let disabled = KainiteMatchRippleSettings(isEnabled: false, style: .swell)
        XCTAssertFalse(disabled.resolvedRipple(matchCount: 5, spreadScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = KainiteMatchRippleSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedRipple(matchCount: 5, spreadScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = KainiteMatchRippleSettings(isEnabled: true, style: .ring, minMatchCount: 4)
        let belowPlan = settings.resolvedRipple(matchCount: 2, spreadScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
    }

    func testResolvedRippleAdaptsToReduceMotion() {
        let settings = KainiteMatchRippleSettings(
            isEnabled: true,
            style: .echo,
            durationSeconds: 0.78,
            spreadPoints: 28.0,
            opacity: 0.82,
            minMatchCount: 3,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedRipple(matchCount: 4, spreadScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .ring)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.spreadPoints, 28.0, accuracy: 0.001)
    }

    func testResolvedRippleHandlesNonFiniteAndNegativeZeroScale() {
        let settings = KainiteMatchRippleSettings(
            isEnabled: true,
            style: .swell,
            durationSeconds: 0.5,
            spreadPoints: 24.0,
            opacity: 0.76,
            minMatchCount: 3,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedRipple(matchCount: 4, spreadScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.spreadPoints, 48.0, accuracy: 0.001)

        let nanPlan = settings.resolvedRipple(matchCount: 4, spreadScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.spreadPoints, 24.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedRipple(matchCount: 4, spreadScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.spreadPoints, 12.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: KainiteMatchRipplePreferences.storageKey)
        XCTAssertEqual(preferences.load(), KainiteMatchRippleSettings())

        let outOfRange = #"{"isEnabled":true,"style":"swell","durationSeconds":99,"spreadPoints":-5,"opacity":4,"minMatchCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: KainiteMatchRipplePreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .swell)
        XCTAssertEqual(loaded.durationSeconds, KainiteMatchRippleSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.spreadPoints, KainiteMatchRippleSettings.minSpreadPoints)
        XCTAssertEqual(loaded.opacity, KainiteMatchRippleSettings.maxOpacity)
        XCTAssertEqual(loaded.minMatchCount, KainiteMatchRippleSettings.minAllowedMatchCount)
    }
}
