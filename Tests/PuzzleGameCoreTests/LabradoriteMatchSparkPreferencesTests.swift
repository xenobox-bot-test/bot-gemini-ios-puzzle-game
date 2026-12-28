import XCTest
@testable import PuzzleGameCore

final class LabradoriteMatchSparkPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: LabradoriteMatchSparkPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "LabradoriteMatchSparkPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = LabradoriteMatchSparkPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), LabradoriteMatchSparkSettings())

        let custom = LabradoriteMatchSparkSettings(
            isEnabled: true,
            style: .aurora,
            durationSeconds: 0.92,
            spreadPoints: 40.0,
            opacity: 0.9,
            minMatchCount: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), LabradoriteMatchSparkSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = LabradoriteMatchSparkSettings(
            durationSeconds: .infinity,
            spreadPoints: -0.0,
            opacity: -.infinity,
            minMatchCount: 99
        )
        XCTAssertEqual(extreme.durationSeconds, LabradoriteMatchSparkSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.spreadPoints, LabradoriteMatchSparkSettings.minSpreadPoints)
        XCTAssertEqual(extreme.spreadPoints.sign, .plus)
        XCTAssertEqual(extreme.opacity, LabradoriteMatchSparkSettings.minOpacity)
        XCTAssertEqual(extreme.minMatchCount, LabradoriteMatchSparkSettings.maxAllowedMatchCount)

        let nanValues = LabradoriteMatchSparkSettings(
            durationSeconds: .nan,
            spreadPoints: .nan,
            opacity: .nan,
            minMatchCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, LabradoriteMatchSparkSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.spreadPoints, LabradoriteMatchSparkSettings.defaultSpreadPoints)
        XCTAssertEqual(nanValues.opacity, LabradoriteMatchSparkSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minMatchCount, LabradoriteMatchSparkSettings.minAllowedMatchCount)
    }

    func testResolvedSparkWhenDisabledOffOrBelowThreshold() {
        let disabled = LabradoriteMatchSparkSettings(isEnabled: false, style: .arc)
        XCTAssertFalse(disabled.resolvedSpark(matchCount: 5, spreadScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = LabradoriteMatchSparkSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedSpark(matchCount: 5, spreadScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = LabradoriteMatchSparkSettings(isEnabled: true, style: .fleck, minMatchCount: 4)
        let belowPlan = settings.resolvedSpark(matchCount: 2, spreadScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
    }

    func testResolvedSparkAdaptsToReduceMotion() {
        let settings = LabradoriteMatchSparkSettings(
            isEnabled: true,
            style: .aurora,
            durationSeconds: 0.8,
            spreadPoints: 28.0,
            opacity: 0.82,
            minMatchCount: 3,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedSpark(matchCount: 4, spreadScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .fleck)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.spreadPoints, 28.0, accuracy: 0.001)
    }

    func testResolvedSparkHandlesNonFiniteAndNegativeZeroScale() {
        let settings = LabradoriteMatchSparkSettings(
            isEnabled: true,
            style: .arc,
            durationSeconds: 0.54,
            spreadPoints: 24.0,
            opacity: 0.78,
            minMatchCount: 3,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedSpark(matchCount: 4, spreadScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.spreadPoints, 48.0, accuracy: 0.001)

        let nanPlan = settings.resolvedSpark(matchCount: 4, spreadScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.spreadPoints, 24.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedSpark(matchCount: 4, spreadScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.spreadPoints, 12.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: LabradoriteMatchSparkPreferences.storageKey)
        XCTAssertEqual(preferences.load(), LabradoriteMatchSparkSettings())

        let outOfRange = #"{"isEnabled":true,"style":"arc","durationSeconds":99,"spreadPoints":-5,"opacity":4,"minMatchCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: LabradoriteMatchSparkPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .arc)
        XCTAssertEqual(loaded.durationSeconds, LabradoriteMatchSparkSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.spreadPoints, LabradoriteMatchSparkSettings.minSpreadPoints)
        XCTAssertEqual(loaded.opacity, LabradoriteMatchSparkSettings.maxOpacity)
        XCTAssertEqual(loaded.minMatchCount, LabradoriteMatchSparkSettings.minAllowedMatchCount)
    }
}
