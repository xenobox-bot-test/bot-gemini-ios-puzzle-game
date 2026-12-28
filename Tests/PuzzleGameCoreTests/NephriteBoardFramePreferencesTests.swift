import XCTest
@testable import PuzzleGameCore

final class NephriteBoardFramePreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: NephriteBoardFramePreferences!

    override func setUp() {
        super.setUp()
        suiteName = "NephriteBoardFramePreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = NephriteBoardFramePreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), NephriteBoardFrameSettings())

        let custom = NephriteBoardFrameSettings(
            isEnabled: true,
            style: .pulse,
            cycleDurationSeconds: 2.4,
            borderWidth: 5.5,
            opacity: 0.85,
            minStreakCount: 6,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), NephriteBoardFrameSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = NephriteBoardFrameSettings(
            cycleDurationSeconds: .infinity,
            borderWidth: -0.0,
            opacity: -.infinity,
            minStreakCount: 99
        )
        XCTAssertEqual(extreme.cycleDurationSeconds, NephriteBoardFrameSettings.maxCycleDurationSeconds)
        XCTAssertEqual(extreme.borderWidth, NephriteBoardFrameSettings.minBorderWidth)
        XCTAssertEqual(extreme.borderWidth.sign, .plus)
        XCTAssertEqual(extreme.opacity, NephriteBoardFrameSettings.minOpacity)
        XCTAssertEqual(extreme.minStreakCount, NephriteBoardFrameSettings.maxAllowedStreakCount)

        let nanValues = NephriteBoardFrameSettings(
            cycleDurationSeconds: .nan,
            borderWidth: .nan,
            opacity: .nan,
            minStreakCount: -2
        )
        XCTAssertEqual(nanValues.cycleDurationSeconds, NephriteBoardFrameSettings.defaultCycleDurationSeconds)
        XCTAssertEqual(nanValues.borderWidth, NephriteBoardFrameSettings.defaultBorderWidth)
        XCTAssertEqual(nanValues.opacity, NephriteBoardFrameSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minStreakCount, NephriteBoardFrameSettings.minAllowedStreakCount)
    }

    func testResolvedFrameWhenDisabledOffOrBelowThreshold() {
        let disabled = NephriteBoardFrameSettings(isEnabled: false, style: .breathe)
        XCTAssertFalse(disabled.resolvedFrame(streakCount: 5, widthScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = NephriteBoardFrameSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedFrame(streakCount: 5, widthScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = NephriteBoardFrameSettings(isEnabled: true, style: .steady, minStreakCount: 7)
        let belowPlan = settings.resolvedFrame(streakCount: 4, widthScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.cycleDurationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.borderWidth.sign, .plus)
    }

    func testResolvedFrameAdaptsToReduceMotion() {
        let settings = NephriteBoardFrameSettings(
            isEnabled: true,
            style: .pulse,
            cycleDurationSeconds: 1.8,
            borderWidth: 4.0,
            opacity: 0.75,
            minStreakCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedFrame(streakCount: 5, widthScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .steady)
        XCTAssertEqual(plan.cycleDurationSeconds, 0.0)
        XCTAssertEqual(plan.borderWidth, 4.0, accuracy: 0.001)
    }

    func testResolvedFrameHandlesNonFiniteAndNegativeZeroScale() {
        let settings = NephriteBoardFrameSettings(
            isEnabled: true,
            style: .breathe,
            cycleDurationSeconds: 1.6,
            borderWidth: 4.0,
            opacity: 0.7,
            minStreakCount: 1,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedFrame(streakCount: 3, widthScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.borderWidth, 8.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedFrame(streakCount: 3, widthScale: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.borderWidth, 2.0, accuracy: 0.001)

        let nanPlan = settings.resolvedFrame(streakCount: 3, widthScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.borderWidth, 4.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedFrame(streakCount: 3, widthScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.borderWidth, 2.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: NephriteBoardFramePreferences.storageKey)
        XCTAssertEqual(preferences.load(), NephriteBoardFrameSettings())

        let outOfRange = #"{"isEnabled":true,"style":"breathe","cycleDurationSeconds":100,"borderWidth":-2,"opacity":3,"minStreakCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: NephriteBoardFramePreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .breathe)
        XCTAssertEqual(loaded.cycleDurationSeconds, NephriteBoardFrameSettings.maxCycleDurationSeconds)
        XCTAssertEqual(loaded.borderWidth, NephriteBoardFrameSettings.minBorderWidth)
        XCTAssertEqual(loaded.opacity, NephriteBoardFrameSettings.maxOpacity)
        XCTAssertEqual(loaded.minStreakCount, NephriteBoardFrameSettings.minAllowedStreakCount)
    }
}
