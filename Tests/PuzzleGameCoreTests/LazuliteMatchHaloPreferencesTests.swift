import XCTest
@testable import PuzzleGameCore

final class LazuliteMatchHaloPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: LazuliteMatchHaloPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "LazuliteMatchHaloPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = LazuliteMatchHaloPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), LazuliteMatchHaloSettings())

        let custom = LazuliteMatchHaloSettings(
            isEnabled: true,
            style: .corona,
            durationSeconds: 1.3,
            haloRadius: 28.0,
            opacity: 0.9,
            minMatchedTiles: 5,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), LazuliteMatchHaloSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = LazuliteMatchHaloSettings(
            durationSeconds: .infinity,
            haloRadius: -0.0,
            opacity: -.infinity,
            minMatchedTiles: 999
        )
        XCTAssertEqual(extreme.durationSeconds, LazuliteMatchHaloSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.haloRadius, LazuliteMatchHaloSettings.minHaloRadius)
        XCTAssertEqual(extreme.haloRadius.sign, .plus)
        XCTAssertEqual(extreme.opacity, LazuliteMatchHaloSettings.minOpacity)
        XCTAssertEqual(extreme.minMatchedTiles, LazuliteMatchHaloSettings.maxAllowedMatchedTiles)

        let nanValues = LazuliteMatchHaloSettings(
            durationSeconds: .nan,
            haloRadius: .nan,
            opacity: .nan,
            minMatchedTiles: 0
        )
        XCTAssertEqual(nanValues.durationSeconds, LazuliteMatchHaloSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.haloRadius, LazuliteMatchHaloSettings.defaultHaloRadius)
        XCTAssertEqual(nanValues.opacity, LazuliteMatchHaloSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minMatchedTiles, LazuliteMatchHaloSettings.minAllowedMatchedTiles)
    }

    func testResolvedHaloWhenDisabledOffOrBelowThreshold() {
        let disabled = LazuliteMatchHaloSettings(isEnabled: false, style: .ring)
        XCTAssertFalse(disabled.resolvedHalo(matchedTiles: 6, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = LazuliteMatchHaloSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedHalo(matchedTiles: 6, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = LazuliteMatchHaloSettings(isEnabled: true, style: .subtle, minMatchedTiles: 4)
        let belowPlan = settings.resolvedHalo(matchedTiles: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.haloRadius.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedHaloAdaptsToReduceMotion() {
        let settings = LazuliteMatchHaloSettings(
            isEnabled: true,
            style: .corona,
            durationSeconds: 1.2,
            haloRadius: 20.0,
            opacity: 0.8,
            minMatchedTiles: 3,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedHalo(matchedTiles: 5, scaleMultiplier: 1.6, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .subtle)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.haloRadius, 20.0)
    }

    func testResolvedHaloHandlesNonFiniteAndNegativeZeroScale() {
        let settings = LazuliteMatchHaloSettings(
            isEnabled: true,
            style: .ring,
            durationSeconds: 0.6,
            haloRadius: 18.0,
            opacity: 0.74,
            minMatchedTiles: 3,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedHalo(matchedTiles: 5, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.haloRadius, 36.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedHalo(matchedTiles: 5, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.haloRadius, 9.0, accuracy: 0.001)

        let nanPlan = settings.resolvedHalo(matchedTiles: 5, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.haloRadius, 18.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedHalo(matchedTiles: 5, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.haloRadius, 9.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: LazuliteMatchHaloPreferences.storageKey)
        XCTAssertEqual(preferences.load(), LazuliteMatchHaloSettings())

        let outOfRange = #"{"isEnabled":true,"style":"ring","durationSeconds":20,"haloRadius":0.5,"opacity":5,"minMatchedTiles":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: LazuliteMatchHaloPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .ring)
        XCTAssertEqual(loaded.durationSeconds, LazuliteMatchHaloSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.haloRadius, LazuliteMatchHaloSettings.minHaloRadius)
        XCTAssertEqual(loaded.opacity, LazuliteMatchHaloSettings.maxOpacity)
        XCTAssertEqual(loaded.minMatchedTiles, LazuliteMatchHaloSettings.minAllowedMatchedTiles)
    }
}
