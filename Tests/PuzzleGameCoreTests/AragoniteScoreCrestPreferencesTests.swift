import XCTest
@testable import PuzzleGameCore

final class AragoniteScoreCrestPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: AragoniteScoreCrestPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "AragoniteScoreCrestPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = AragoniteScoreCrestPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), AragoniteScoreCrestSettings())

        let custom = AragoniteScoreCrestSettings(
            isEnabled: true,
            style: .peak,
            durationSeconds: 1.4,
            crestHeight: 11.5,
            opacity: 0.94,
            minComboCount: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), AragoniteScoreCrestSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = AragoniteScoreCrestSettings(
            durationSeconds: .infinity,
            crestHeight: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, AragoniteScoreCrestSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.crestHeight, AragoniteScoreCrestSettings.minCrestHeight)
        XCTAssertEqual(extreme.crestHeight.sign, .plus)
        XCTAssertEqual(extreme.opacity, AragoniteScoreCrestSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, AragoniteScoreCrestSettings.maxAllowedComboCount)

        let nanValues = AragoniteScoreCrestSettings(
            durationSeconds: .nan,
            crestHeight: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, AragoniteScoreCrestSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.crestHeight, AragoniteScoreCrestSettings.defaultCrestHeight)
        XCTAssertEqual(nanValues.opacity, AragoniteScoreCrestSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, AragoniteScoreCrestSettings.minAllowedComboCount)
    }

    func testResolvedCrestWhenDisabledOffOrBelowThreshold() {
        let disabled = AragoniteScoreCrestSettings(isEnabled: false, style: .crest)
        XCTAssertFalse(disabled.resolvedCrest(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = AragoniteScoreCrestSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedCrest(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = AragoniteScoreCrestSettings(isEnabled: true, style: .calm, minComboCount: 4)
        let belowPlan = settings.resolvedCrest(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.crestHeight.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedCrestAdaptsToReduceMotion() {
        let settings = AragoniteScoreCrestSettings(
            isEnabled: true,
            style: .peak,
            durationSeconds: 1.35,
            crestHeight: 9.5,
            opacity: 0.88,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedCrest(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .calm)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.crestHeight, 9.5)
    }

    func testResolvedCrestHandlesNonFiniteAndNegativeZeroScale() {
        let settings = AragoniteScoreCrestSettings(
            isEnabled: true,
            style: .crest,
            durationSeconds: 0.7,
            crestHeight: 8.0,
            opacity: 0.84,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedCrest(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.crestHeight, 16.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedCrest(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.crestHeight, 4.0, accuracy: 0.001)

        let nanPlan = settings.resolvedCrest(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.crestHeight, 8.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedCrest(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.crestHeight, 4.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: AragoniteScoreCrestPreferences.storageKey)
        XCTAssertEqual(preferences.load(), AragoniteScoreCrestSettings())

        let outOfRange = #"{"isEnabled":true,"style":"crest","durationSeconds":25,"crestHeight":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: AragoniteScoreCrestPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .crest)
        XCTAssertEqual(loaded.durationSeconds, AragoniteScoreCrestSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.crestHeight, AragoniteScoreCrestSettings.minCrestHeight)
        XCTAssertEqual(loaded.opacity, AragoniteScoreCrestSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, AragoniteScoreCrestSettings.minAllowedComboCount)
    }
}
