import XCTest
@testable import PuzzleGameCore

final class ForsteriteTileGlowPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: ForsteriteTileGlowPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "ForsteriteTileGlowPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = ForsteriteTileGlowPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), ForsteriteTileGlowSettings())

        let custom = ForsteriteTileGlowSettings(
            isEnabled: true,
            style: .radiant,
            durationSeconds: 1.1,
            blurRadius: 14.0,
            opacity: 0.92,
            minMatchedTiles: 5,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), ForsteriteTileGlowSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = ForsteriteTileGlowSettings(
            durationSeconds: .infinity,
            blurRadius: -0.0,
            opacity: -.infinity,
            minMatchedTiles: 999
        )
        XCTAssertEqual(extreme.durationSeconds, ForsteriteTileGlowSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.blurRadius, ForsteriteTileGlowSettings.minBlurRadius)
        XCTAssertEqual(extreme.blurRadius.sign, .plus)
        XCTAssertEqual(extreme.opacity, ForsteriteTileGlowSettings.minOpacity)
        XCTAssertEqual(extreme.minMatchedTiles, ForsteriteTileGlowSettings.maxAllowedMatchedTiles)

        let nanValues = ForsteriteTileGlowSettings(
            durationSeconds: .nan,
            blurRadius: .nan,
            opacity: .nan,
            minMatchedTiles: 0
        )
        XCTAssertEqual(nanValues.durationSeconds, ForsteriteTileGlowSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.blurRadius, ForsteriteTileGlowSettings.defaultBlurRadius)
        XCTAssertEqual(nanValues.opacity, ForsteriteTileGlowSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minMatchedTiles, ForsteriteTileGlowSettings.minAllowedMatchedTiles)
    }

    func testResolvedGlowWhenDisabledOffOrBelowThreshold() {
        let disabled = ForsteriteTileGlowSettings(isEnabled: false, style: .warm)
        XCTAssertFalse(disabled.resolvedGlow(matchedTiles: 6, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = ForsteriteTileGlowSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedGlow(matchedTiles: 6, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = ForsteriteTileGlowSettings(isEnabled: true, style: .subtle, minMatchedTiles: 4)
        let belowPlan = settings.resolvedGlow(matchedTiles: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.blurRadius.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedGlowAdaptsToReduceMotion() {
        let settings = ForsteriteTileGlowSettings(
            isEnabled: true,
            style: .radiant,
            durationSeconds: 1.3,
            blurRadius: 12.0,
            opacity: 0.75,
            minMatchedTiles: 3,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedGlow(matchedTiles: 5, scaleMultiplier: 1.8, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .subtle)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.blurRadius, 12.0)
    }

    func testResolvedGlowHandlesNonFiniteAndNegativeZeroScale() {
        let settings = ForsteriteTileGlowSettings(
            isEnabled: true,
            style: .warm,
            durationSeconds: 0.54,
            blurRadius: 10.0,
            opacity: 0.65,
            minMatchedTiles: 3,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedGlow(matchedTiles: 5, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.blurRadius, 20.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedGlow(matchedTiles: 5, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.blurRadius, 5.0, accuracy: 0.001)

        let nanPlan = settings.resolvedGlow(matchedTiles: 5, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.blurRadius, 10.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedGlow(matchedTiles: 5, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.blurRadius, 5.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: ForsteriteTileGlowPreferences.storageKey)
        XCTAssertEqual(preferences.load(), ForsteriteTileGlowSettings())

        let outOfRange = #"{"isEnabled":true,"style":"warm","durationSeconds":30,"blurRadius":0.2,"opacity":4,"minMatchedTiles":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: ForsteriteTileGlowPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .warm)
        XCTAssertEqual(loaded.durationSeconds, ForsteriteTileGlowSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.blurRadius, ForsteriteTileGlowSettings.minBlurRadius)
        XCTAssertEqual(loaded.opacity, ForsteriteTileGlowSettings.maxOpacity)
        XCTAssertEqual(loaded.minMatchedTiles, ForsteriteTileGlowSettings.minAllowedMatchedTiles)
    }
}
