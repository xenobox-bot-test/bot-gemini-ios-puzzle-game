import XCTest
@testable import PuzzleGameCore

final class SerendibiteBoardDimPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: SerendibiteBoardDimPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "SerendibiteBoardDimPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = SerendibiteBoardDimPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), SerendibiteBoardDimSettings())

        let custom = SerendibiteBoardDimSettings(
            isEnabled: true,
            style: .deep,
            durationSeconds: 1.1,
            dimFactor: 0.6,
            opacity: 0.9,
            minPauseSeconds: 5,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), SerendibiteBoardDimSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = SerendibiteBoardDimSettings(
            durationSeconds: .infinity,
            dimFactor: -0.0,
            opacity: -.infinity,
            minPauseSeconds: 999
        )
        XCTAssertEqual(extreme.durationSeconds, SerendibiteBoardDimSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.dimFactor, SerendibiteBoardDimSettings.minDimFactor)
        XCTAssertEqual(extreme.dimFactor.sign, .plus)
        XCTAssertEqual(extreme.opacity, SerendibiteBoardDimSettings.minOpacity)
        XCTAssertEqual(extreme.minPauseSeconds, SerendibiteBoardDimSettings.maxAllowedPauseSeconds)

        let nanValues = SerendibiteBoardDimSettings(
            durationSeconds: .nan,
            dimFactor: .nan,
            opacity: .nan,
            minPauseSeconds: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, SerendibiteBoardDimSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.dimFactor, SerendibiteBoardDimSettings.defaultDimFactor)
        XCTAssertEqual(nanValues.opacity, SerendibiteBoardDimSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minPauseSeconds, SerendibiteBoardDimSettings.minAllowedPauseSeconds)
    }

    func testResolvedDimWhenDisabledOffOrBelowThreshold() {
        let disabled = SerendibiteBoardDimSettings(isEnabled: false, style: .focus)
        XCTAssertFalse(disabled.resolvedDim(pauseSeconds: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = SerendibiteBoardDimSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedDim(pauseSeconds: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = SerendibiteBoardDimSettings(isEnabled: true, style: .soft, minPauseSeconds: 4)
        let belowPlan = settings.resolvedDim(pauseSeconds: 1, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.dimFactor.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedDimAdaptsToReduceMotion() {
        let settings = SerendibiteBoardDimSettings(
            isEnabled: true,
            style: .deep,
            durationSeconds: 1.4,
            dimFactor: 0.5,
            opacity: 0.85,
            minPauseSeconds: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedDim(pauseSeconds: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .soft)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.dimFactor, 0.5)
    }

    func testResolvedDimHandlesNonFiniteAndNegativeZeroScale() {
        let settings = SerendibiteBoardDimSettings(
            isEnabled: true,
            style: .focus,
            durationSeconds: 0.56,
            dimFactor: 0.4,
            opacity: 0.72,
            minPauseSeconds: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedDim(pauseSeconds: 5, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.dimFactor, 0.8, accuracy: 0.001)

        let negInfPlan = settings.resolvedDim(pauseSeconds: 5, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.dimFactor, 0.2, accuracy: 0.001)

        let nanPlan = settings.resolvedDim(pauseSeconds: 5, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.dimFactor, 0.4, accuracy: 0.001)

        let negZeroPlan = settings.resolvedDim(pauseSeconds: 5, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.dimFactor, 0.2, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: SerendibiteBoardDimPreferences.storageKey)
        XCTAssertEqual(preferences.load(), SerendibiteBoardDimSettings())

        let outOfRange = #"{"isEnabled":true,"style":"focus","durationSeconds":25,"dimFactor":0.01,"opacity":4,"minPauseSeconds":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: SerendibiteBoardDimPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .focus)
        XCTAssertEqual(loaded.durationSeconds, SerendibiteBoardDimSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.dimFactor, SerendibiteBoardDimSettings.minDimFactor)
        XCTAssertEqual(loaded.opacity, SerendibiteBoardDimSettings.maxOpacity)
        XCTAssertEqual(loaded.minPauseSeconds, SerendibiteBoardDimSettings.minAllowedPauseSeconds)
    }
}
