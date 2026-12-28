import XCTest
@testable import PuzzleGameCore

final class DescloiziteMatchRingPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: DescloiziteMatchRingPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "DescloiziteMatchRingPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = DescloiziteMatchRingPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), DescloiziteMatchRingSettings())

        let custom = DescloiziteMatchRingSettings(
            isEnabled: true,
            style: .burst,
            durationSeconds: 1.2,
            ringRadius: 24.0,
            opacity: 0.9,
            minMatchedTiles: 5,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), DescloiziteMatchRingSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = DescloiziteMatchRingSettings(
            durationSeconds: .infinity,
            ringRadius: -0.0,
            opacity: -.infinity,
            minMatchedTiles: 999
        )
        XCTAssertEqual(extreme.durationSeconds, DescloiziteMatchRingSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.ringRadius, DescloiziteMatchRingSettings.minRingRadius)
        XCTAssertEqual(extreme.ringRadius.sign, .plus)
        XCTAssertEqual(extreme.opacity, DescloiziteMatchRingSettings.minOpacity)
        XCTAssertEqual(extreme.minMatchedTiles, DescloiziteMatchRingSettings.maxAllowedMatchedTiles)

        let nanValues = DescloiziteMatchRingSettings(
            durationSeconds: .nan,
            ringRadius: .nan,
            opacity: .nan,
            minMatchedTiles: 0
        )
        XCTAssertEqual(nanValues.durationSeconds, DescloiziteMatchRingSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.ringRadius, DescloiziteMatchRingSettings.defaultRingRadius)
        XCTAssertEqual(nanValues.opacity, DescloiziteMatchRingSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minMatchedTiles, DescloiziteMatchRingSettings.minAllowedMatchedTiles)
    }

    func testResolvedRingWhenDisabledOffOrBelowThreshold() {
        let disabled = DescloiziteMatchRingSettings(isEnabled: false, style: .double)
        XCTAssertFalse(disabled.resolvedRing(matchedTiles: 6, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = DescloiziteMatchRingSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedRing(matchedTiles: 6, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = DescloiziteMatchRingSettings(isEnabled: true, style: .thin, minMatchedTiles: 4)
        let belowPlan = settings.resolvedRing(matchedTiles: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.ringRadius.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedRingAdaptsToReduceMotion() {
        let settings = DescloiziteMatchRingSettings(
            isEnabled: true,
            style: .burst,
            durationSeconds: 1.3,
            ringRadius: 20.0,
            opacity: 0.85,
            minMatchedTiles: 3,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedRing(matchedTiles: 5, scaleMultiplier: 1.6, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .thin)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.ringRadius, 20.0)
    }

    func testResolvedRingHandlesNonFiniteAndNegativeZeroScale() {
        let settings = DescloiziteMatchRingSettings(
            isEnabled: true,
            style: .double,
            durationSeconds: 0.58,
            ringRadius: 16.0,
            opacity: 0.78,
            minMatchedTiles: 3,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedRing(matchedTiles: 5, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.ringRadius, 32.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedRing(matchedTiles: 5, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.ringRadius, 8.0, accuracy: 0.001)

        let nanPlan = settings.resolvedRing(matchedTiles: 5, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.ringRadius, 16.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedRing(matchedTiles: 5, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.ringRadius, 8.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: DescloiziteMatchRingPreferences.storageKey)
        XCTAssertEqual(preferences.load(), DescloiziteMatchRingSettings())

        let outOfRange = #"{"isEnabled":true,"style":"double","durationSeconds":25,"ringRadius":0.5,"opacity":4,"minMatchedTiles":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: DescloiziteMatchRingPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .double)
        XCTAssertEqual(loaded.durationSeconds, DescloiziteMatchRingSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.ringRadius, DescloiziteMatchRingSettings.minRingRadius)
        XCTAssertEqual(loaded.opacity, DescloiziteMatchRingSettings.maxOpacity)
        XCTAssertEqual(loaded.minMatchedTiles, DescloiziteMatchRingSettings.minAllowedMatchedTiles)
    }
}
