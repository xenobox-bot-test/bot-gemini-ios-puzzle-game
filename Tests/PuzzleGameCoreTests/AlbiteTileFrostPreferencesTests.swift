import XCTest
@testable import PuzzleGameCore

final class AlbiteTileFrostPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: AlbiteTileFrostPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "AlbiteTileFrostPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = AlbiteTileFrostPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), AlbiteTileFrostSettings())

        let custom = AlbiteTileFrostSettings(
            isEnabled: true,
            style: .haze,
            durationSeconds: 1.1,
            frostBlur: 8.5,
            opacity: 0.88,
            minFrozenCount: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), AlbiteTileFrostSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = AlbiteTileFrostSettings(
            durationSeconds: .infinity,
            frostBlur: -0.0,
            opacity: -.infinity,
            minFrozenCount: 99
        )
        XCTAssertEqual(extreme.durationSeconds, AlbiteTileFrostSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.frostBlur, AlbiteTileFrostSettings.minFrostBlur)
        XCTAssertEqual(extreme.frostBlur.sign, .plus)
        XCTAssertEqual(extreme.opacity, AlbiteTileFrostSettings.minOpacity)
        XCTAssertEqual(extreme.minFrozenCount, AlbiteTileFrostSettings.maxAllowedFrozenCount)

        let nanValues = AlbiteTileFrostSettings(
            durationSeconds: .nan,
            frostBlur: .nan,
            opacity: .nan,
            minFrozenCount: -2
        )
        XCTAssertEqual(nanValues.durationSeconds, AlbiteTileFrostSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.frostBlur, AlbiteTileFrostSettings.defaultFrostBlur)
        XCTAssertEqual(nanValues.opacity, AlbiteTileFrostSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minFrozenCount, AlbiteTileFrostSettings.minAllowedFrozenCount)
    }

    func testResolvedFrostWhenDisabledOffOrBelowThreshold() {
        let disabled = AlbiteTileFrostSettings(isEnabled: false, style: .frost)
        XCTAssertFalse(disabled.resolvedFrost(frozenCount: 4, blurScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = AlbiteTileFrostSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedFrost(frozenCount: 4, blurScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = AlbiteTileFrostSettings(isEnabled: true, style: .light, minFrozenCount: 6)
        let belowPlan = settings.resolvedFrost(frozenCount: 2, blurScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.frostBlur.sign, .plus)
    }

    func testResolvedFrostAdaptsToReduceMotion() {
        let settings = AlbiteTileFrostSettings(
            isEnabled: true,
            style: .haze,
            durationSeconds: 1.2,
            frostBlur: 6.0,
            opacity: 0.8,
            minFrozenCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedFrost(frozenCount: 4, blurScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .light)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.frostBlur, 6.0, accuracy: 0.001)
    }

    func testResolvedFrostHandlesNonFiniteAndNegativeZeroScale() {
        let settings = AlbiteTileFrostSettings(
            isEnabled: true,
            style: .frost,
            durationSeconds: 0.56,
            frostBlur: 6.0,
            opacity: 0.72,
            minFrozenCount: 1,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedFrost(frozenCount: 3, blurScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.frostBlur, 12.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedFrost(frozenCount: 3, blurScale: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.frostBlur, 3.0, accuracy: 0.001)

        let nanPlan = settings.resolvedFrost(frozenCount: 3, blurScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.frostBlur, 6.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedFrost(frozenCount: 3, blurScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.frostBlur, 3.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: AlbiteTileFrostPreferences.storageKey)
        XCTAssertEqual(preferences.load(), AlbiteTileFrostSettings())

        let outOfRange = #"{"isEnabled":true,"style":"frost","durationSeconds":40,"frostBlur":-3,"opacity":4,"minFrozenCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: AlbiteTileFrostPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .frost)
        XCTAssertEqual(loaded.durationSeconds, AlbiteTileFrostSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.frostBlur, AlbiteTileFrostSettings.minFrostBlur)
        XCTAssertEqual(loaded.opacity, AlbiteTileFrostSettings.maxOpacity)
        XCTAssertEqual(loaded.minFrozenCount, AlbiteTileFrostSettings.minAllowedFrozenCount)
    }
}
