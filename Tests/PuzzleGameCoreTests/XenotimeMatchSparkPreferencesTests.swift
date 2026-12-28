import XCTest
@testable import PuzzleGameCore

final class XenotimeMatchSparkPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: XenotimeMatchSparkPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "XenotimeMatchSparkPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = XenotimeMatchSparkPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), XenotimeMatchSparkSettings())

        let custom = XenotimeMatchSparkSettings(
            isEnabled: true,
            style: .burst,
            durationSeconds: 0.72,
            spreadPoints: 32.0,
            opacity: 0.9,
            minMatchSize: 5,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), XenotimeMatchSparkSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = XenotimeMatchSparkSettings(
            durationSeconds: .infinity,
            spreadPoints: -0.0,
            opacity: -.infinity,
            minMatchSize: 99
        )
        XCTAssertEqual(extreme.durationSeconds, XenotimeMatchSparkSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.spreadPoints, XenotimeMatchSparkSettings.minSpreadPoints)
        XCTAssertEqual(extreme.spreadPoints.sign, .plus)
        XCTAssertEqual(extreme.opacity, XenotimeMatchSparkSettings.minOpacity)
        XCTAssertEqual(extreme.minMatchSize, XenotimeMatchSparkSettings.maxAllowedMatchSize)

        let nanValues = XenotimeMatchSparkSettings(
            durationSeconds: .nan,
            spreadPoints: .nan,
            opacity: .nan,
            minMatchSize: -1
        )
        XCTAssertEqual(nanValues.durationSeconds, XenotimeMatchSparkSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.spreadPoints, XenotimeMatchSparkSettings.defaultSpreadPoints)
        XCTAssertEqual(nanValues.opacity, XenotimeMatchSparkSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minMatchSize, XenotimeMatchSparkSettings.minAllowedMatchSize)
    }

    func testResolvedSparkWhenDisabledOffOrBelowThreshold() {
        let disabled = XenotimeMatchSparkSettings(isEnabled: false, style: .flare)
        XCTAssertFalse(disabled.resolvedSpark(matchSize: 4, spreadScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = XenotimeMatchSparkSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedSpark(matchSize: 4, spreadScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = XenotimeMatchSparkSettings(isEnabled: true, style: .soft, minMatchSize: 5)
        let belowPlan = settings.resolvedSpark(matchSize: 3, spreadScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
    }

    func testResolvedSparkAdaptsToReduceMotion() {
        let settings = XenotimeMatchSparkSettings(
            isEnabled: true,
            style: .burst,
            durationSeconds: 0.6,
            spreadPoints: 24.0,
            opacity: 0.88,
            minMatchSize: 3,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedSpark(matchSize: 4, spreadScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .soft)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.spreadPoints, 0.0)
    }

    func testResolvedSparkHandlesNonFiniteAndNegativeZeroScale() {
        let settings = XenotimeMatchSparkSettings(
            isEnabled: true,
            style: .flare,
            durationSeconds: 0.42,
            spreadPoints: 16.0,
            opacity: 0.78,
            minMatchSize: 3,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedSpark(matchSize: 4, spreadScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.spreadPoints, 32.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedSpark(matchSize: 4, spreadScale: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.spreadPoints, 16.0, accuracy: 0.001)

        let nanPlan = settings.resolvedSpark(matchSize: 4, spreadScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.spreadPoints, 16.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedSpark(matchSize: 4, spreadScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.spreadPoints, 8.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: XenotimeMatchSparkPreferences.storageKey)
        XCTAssertEqual(preferences.load(), XenotimeMatchSparkSettings())

        let outOfRange = #"{"isEnabled":true,"style":"flare","durationSeconds":99,"spreadPoints":-10,"opacity":4,"minMatchSize":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: XenotimeMatchSparkPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .flare)
        XCTAssertEqual(loaded.durationSeconds, XenotimeMatchSparkSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.spreadPoints, XenotimeMatchSparkSettings.minSpreadPoints)
        XCTAssertEqual(loaded.opacity, XenotimeMatchSparkSettings.maxOpacity)
        XCTAssertEqual(loaded.minMatchSize, XenotimeMatchSparkSettings.minAllowedMatchSize)
    }
}
