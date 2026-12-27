import XCTest
@testable import PuzzleGameCore

final class ChrysopraseTilePulsePreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: ChrysopraseTilePulsePreferences!

    override func setUp() {
        super.setUp()
        suiteName = "ChrysopraseTilePulsePreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = ChrysopraseTilePulsePreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), ChrysopraseTilePulseSettings())

        let custom = ChrysopraseTilePulseSettings(
            isEnabled: true,
            style: .bounce,
            durationSeconds: 0.65,
            scaleAmount: 1.18,
            opacity: 0.88,
            repeatCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), ChrysopraseTilePulseSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = ChrysopraseTilePulseSettings(
            durationSeconds: .infinity,
            scaleAmount: -0.0,
            opacity: -.infinity,
            repeatCount: 50
        )
        XCTAssertEqual(extreme.durationSeconds, ChrysopraseTilePulseSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.scaleAmount, ChrysopraseTilePulseSettings.minScaleAmount)
        XCTAssertEqual(extreme.scaleAmount.sign, .plus)
        XCTAssertEqual(extreme.opacity, ChrysopraseTilePulseSettings.minOpacity)
        XCTAssertEqual(extreme.repeatCount, ChrysopraseTilePulseSettings.maxAllowedRepeatCount)

        let nanValues = ChrysopraseTilePulseSettings(
            durationSeconds: .nan,
            scaleAmount: .nan,
            opacity: .nan,
            repeatCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, ChrysopraseTilePulseSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.scaleAmount, ChrysopraseTilePulseSettings.defaultScaleAmount)
        XCTAssertEqual(nanValues.opacity, ChrysopraseTilePulseSettings.defaultOpacity)
        XCTAssertEqual(nanValues.repeatCount, ChrysopraseTilePulseSettings.minAllowedRepeatCount)
    }

    func testResolvedPulseWhenDisabledOrOff() {
        let disabled = ChrysopraseTilePulseSettings(isEnabled: false, style: .bounce)
        let disabledPlan = disabled.resolvedPulse(durationScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(disabledPlan.isVisible)
        XCTAssertEqual(disabledPlan.repeatCount, 0)
        XCTAssertEqual(disabledPlan.durationSeconds.sign, .plus)

        let offStyle = ChrysopraseTilePulseSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedPulse(durationScale: 1.0, isReduceMotionEnabled: false).isVisible)
    }

    func testResolvedPulseAdaptsToReduceMotion() {
        let settings = ChrysopraseTilePulseSettings(
            isEnabled: true,
            style: .bounce,
            durationSeconds: 0.6,
            scaleAmount: 1.2,
            opacity: 0.9,
            repeatCount: 3,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedPulse(durationScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .glow)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.scaleAmount, 1.0)
        XCTAssertEqual(plan.repeatCount, 1)
    }

    func testResolvedPulseHandlesNonFiniteAndNegativeZeroScale() {
        let settings = ChrysopraseTilePulseSettings(
            isEnabled: true,
            style: .gentle,
            durationSeconds: 0.5,
            scaleAmount: 1.1,
            opacity: 0.92,
            repeatCount: 1,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedPulse(durationScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.durationSeconds, 1.0, accuracy: 0.001)

        let nanPlan = settings.resolvedPulse(durationScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.durationSeconds, 0.5, accuracy: 0.001)

        let negZeroPlan = settings.resolvedPulse(durationScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.durationSeconds, 0.25, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: ChrysopraseTilePulsePreferences.storageKey)
        XCTAssertEqual(preferences.load(), ChrysopraseTilePulseSettings())

        let outOfRange = #"{"isEnabled":true,"style":"bounce","durationSeconds":99,"scaleAmount":-5,"opacity":4,"repeatCount":-2,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: ChrysopraseTilePulsePreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .bounce)
        XCTAssertEqual(loaded.durationSeconds, ChrysopraseTilePulseSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.scaleAmount, ChrysopraseTilePulseSettings.minScaleAmount)
        XCTAssertEqual(loaded.opacity, ChrysopraseTilePulseSettings.maxOpacity)
        XCTAssertEqual(loaded.repeatCount, ChrysopraseTilePulseSettings.minAllowedRepeatCount)
    }
}
