import XCTest
@testable import PuzzleGameCore

final class AfwilliteBoardFrostPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: AfwilliteBoardFrostPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "AfwilliteBoardFrostPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = AfwilliteBoardFrostPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), AfwilliteBoardFrostSettings())

        let custom = AfwilliteBoardFrostSettings(
            isEnabled: true,
            style: .glacier,
            durationSeconds: 1.25,
            frostSpread: 11.5,
            opacity: 0.92,
            minComboCount: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), AfwilliteBoardFrostSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = AfwilliteBoardFrostSettings(
            durationSeconds: .infinity,
            frostSpread: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, AfwilliteBoardFrostSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.frostSpread, AfwilliteBoardFrostSettings.minFrostSpread)
        XCTAssertEqual(extreme.frostSpread.sign, .plus)
        XCTAssertEqual(extreme.opacity, AfwilliteBoardFrostSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, AfwilliteBoardFrostSettings.maxAllowedComboCount)

        let nanValues = AfwilliteBoardFrostSettings(
            durationSeconds: .nan,
            frostSpread: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, AfwilliteBoardFrostSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.frostSpread, AfwilliteBoardFrostSettings.defaultFrostSpread)
        XCTAssertEqual(nanValues.opacity, AfwilliteBoardFrostSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, AfwilliteBoardFrostSettings.minAllowedComboCount)
    }

    func testResolvedFrostWhenDisabledOffOrBelowThreshold() {
        let disabled = AfwilliteBoardFrostSettings(isEnabled: false, style: .frost)
        XCTAssertFalse(disabled.resolvedFrost(comboCount: 6, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = AfwilliteBoardFrostSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedFrost(comboCount: 6, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = AfwilliteBoardFrostSettings(isEnabled: true, style: .mist, minComboCount: 5)
        let belowPlan = settings.resolvedFrost(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.frostSpread.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedFrostAdaptsToReduceMotion() {
        let settings = AfwilliteBoardFrostSettings(
            isEnabled: true,
            style: .glacier,
            durationSeconds: 1.3,
            frostSpread: 10.0,
            opacity: 0.85,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedFrost(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .mist)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.frostSpread, 10.0)
    }

    func testResolvedFrostHandlesNonFiniteAndNegativeZeroScale() {
        let settings = AfwilliteBoardFrostSettings(
            isEnabled: true,
            style: .frost,
            durationSeconds: 0.66,
            frostSpread: 10.0,
            opacity: 0.84,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedFrost(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.frostSpread, 20.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedFrost(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.frostSpread, 5.0, accuracy: 0.001)

        let nanPlan = settings.resolvedFrost(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.frostSpread, 10.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedFrost(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.frostSpread, 5.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: AfwilliteBoardFrostPreferences.storageKey)
        XCTAssertEqual(preferences.load(), AfwilliteBoardFrostSettings())

        let outOfRange = #"{"isEnabled":true,"style":"frost","durationSeconds":25,"frostSpread":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: AfwilliteBoardFrostPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .frost)
        XCTAssertEqual(loaded.durationSeconds, AfwilliteBoardFrostSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.frostSpread, AfwilliteBoardFrostSettings.minFrostSpread)
        XCTAssertEqual(loaded.opacity, AfwilliteBoardFrostSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, AfwilliteBoardFrostSettings.minAllowedComboCount)
    }
}
