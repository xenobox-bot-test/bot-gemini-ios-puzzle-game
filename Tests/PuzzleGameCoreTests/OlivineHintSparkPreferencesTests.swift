import XCTest
@testable import PuzzleGameCore

final class OlivineHintSparkPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: OlivineHintSparkPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "OlivineHintSparkPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = OlivineHintSparkPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), OlivineHintSparkSettings())

        let custom = OlivineHintSparkSettings(
            isEnabled: true,
            style: .burst,
            durationSeconds: 0.9,
            brightness: 0.85,
            opacity: 0.92,
            minHintDelaySeconds: 6,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), OlivineHintSparkSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = OlivineHintSparkSettings(
            durationSeconds: .infinity,
            brightness: -0.0,
            opacity: -.infinity,
            minHintDelaySeconds: 99
        )
        XCTAssertEqual(extreme.durationSeconds, OlivineHintSparkSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.brightness, OlivineHintSparkSettings.minBrightness)
        XCTAssertEqual(extreme.brightness.sign, .plus)
        XCTAssertEqual(extreme.opacity, OlivineHintSparkSettings.minOpacity)
        XCTAssertEqual(extreme.minHintDelaySeconds, OlivineHintSparkSettings.maxAllowedHintDelaySeconds)

        let nanValues = OlivineHintSparkSettings(
            durationSeconds: .nan,
            brightness: .nan,
            opacity: .nan,
            minHintDelaySeconds: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, OlivineHintSparkSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.brightness, OlivineHintSparkSettings.defaultBrightness)
        XCTAssertEqual(nanValues.opacity, OlivineHintSparkSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minHintDelaySeconds, OlivineHintSparkSettings.minAllowedHintDelaySeconds)
    }

    func testResolvedSparkWhenDisabledOffOrBelowThreshold() {
        let disabled = OlivineHintSparkSettings(isEnabled: false, style: .star)
        XCTAssertFalse(disabled.resolvedSpark(hintDelaySeconds: 5, brightnessScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = OlivineHintSparkSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedSpark(hintDelaySeconds: 5, brightnessScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = OlivineHintSparkSettings(isEnabled: true, style: .glint, minHintDelaySeconds: 10)
        let belowPlan = settings.resolvedSpark(hintDelaySeconds: 3, brightnessScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
    }

    func testResolvedSparkAdaptsToReduceMotion() {
        let settings = OlivineHintSparkSettings(
            isEnabled: true,
            style: .burst,
            durationSeconds: 0.8,
            brightness: 0.9,
            opacity: 0.86,
            minHintDelaySeconds: 3,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedSpark(hintDelaySeconds: 5, brightnessScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .glint)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.brightness, 0.0)
    }

    func testResolvedSparkHandlesNonFiniteAndNegativeZeroScale() {
        let settings = OlivineHintSparkSettings(
            isEnabled: true,
            style: .star,
            durationSeconds: 0.5,
            brightness: 0.4,
            opacity: 0.8,
            minHintDelaySeconds: 3,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedSpark(hintDelaySeconds: 4, brightnessScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.brightness, 0.8, accuracy: 0.001)

        let negInfPlan = settings.resolvedSpark(hintDelaySeconds: 4, brightnessScale: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.brightness, 0.4, accuracy: 0.001)

        let nanPlan = settings.resolvedSpark(hintDelaySeconds: 4, brightnessScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.brightness, 0.4, accuracy: 0.001)

        let negZeroPlan = settings.resolvedSpark(hintDelaySeconds: 4, brightnessScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.brightness, 0.2, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: OlivineHintSparkPreferences.storageKey)
        XCTAssertEqual(preferences.load(), OlivineHintSparkSettings())

        let outOfRange = #"{"isEnabled":true,"style":"star","durationSeconds":99,"brightness":-1,"opacity":4,"minHintDelaySeconds":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: OlivineHintSparkPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .star)
        XCTAssertEqual(loaded.durationSeconds, OlivineHintSparkSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.brightness, OlivineHintSparkSettings.minBrightness)
        XCTAssertEqual(loaded.opacity, OlivineHintSparkSettings.maxOpacity)
        XCTAssertEqual(loaded.minHintDelaySeconds, OlivineHintSparkSettings.minAllowedHintDelaySeconds)
    }
}
