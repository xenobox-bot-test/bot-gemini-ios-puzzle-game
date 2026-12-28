import XCTest
@testable import PuzzleGameCore

final class BruciteTileFrostPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: BruciteTileFrostPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "BruciteTileFrostPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = BruciteTileFrostPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), BruciteTileFrostSettings())

        let custom = BruciteTileFrostSettings(
            isEnabled: true,
            style: .crystal,
            durationSeconds: 1.2,
            frostSpread: 8.5,
            opacity: 0.9,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), BruciteTileFrostSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = BruciteTileFrostSettings(
            durationSeconds: .infinity,
            frostSpread: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, BruciteTileFrostSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.frostSpread, BruciteTileFrostSettings.minFrostSpread)
        XCTAssertEqual(extreme.frostSpread.sign, .plus)
        XCTAssertEqual(extreme.opacity, BruciteTileFrostSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, BruciteTileFrostSettings.maxAllowedComboCount)

        let nanValues = BruciteTileFrostSettings(
            durationSeconds: .nan,
            frostSpread: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, BruciteTileFrostSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.frostSpread, BruciteTileFrostSettings.defaultFrostSpread)
        XCTAssertEqual(nanValues.opacity, BruciteTileFrostSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, BruciteTileFrostSettings.minAllowedComboCount)
    }

    func testResolvedFrostWhenDisabledOffOrBelowThreshold() {
        let disabled = BruciteTileFrostSettings(isEnabled: false, style: .frost)
        XCTAssertFalse(disabled.resolvedFrost(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = BruciteTileFrostSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedFrost(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = BruciteTileFrostSettings(isEnabled: true, style: .light, minComboCount: 4)
        let belowPlan = settings.resolvedFrost(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.frostSpread.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedFrostAdaptsToReduceMotion() {
        let settings = BruciteTileFrostSettings(
            isEnabled: true,
            style: .crystal,
            durationSeconds: 1.15,
            frostSpread: 7.5,
            opacity: 0.85,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedFrost(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .light)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.frostSpread, 7.5)
    }

    func testResolvedFrostHandlesNonFiniteAndNegativeZeroScale() {
        let settings = BruciteTileFrostSettings(
            isEnabled: true,
            style: .frost,
            durationSeconds: 0.58,
            frostSpread: 6.0,
            opacity: 0.8,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedFrost(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.frostSpread, 12.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedFrost(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.frostSpread, 3.0, accuracy: 0.001)

        let nanPlan = settings.resolvedFrost(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.frostSpread, 6.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedFrost(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.frostSpread, 3.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: BruciteTileFrostPreferences.storageKey)
        XCTAssertEqual(preferences.load(), BruciteTileFrostSettings())

        let outOfRange = #"{"isEnabled":true,"style":"frost","durationSeconds":25,"frostSpread":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: BruciteTileFrostPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .frost)
        XCTAssertEqual(loaded.durationSeconds, BruciteTileFrostSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.frostSpread, BruciteTileFrostSettings.minFrostSpread)
        XCTAssertEqual(loaded.opacity, BruciteTileFrostSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, BruciteTileFrostSettings.minAllowedComboCount)
    }
}
