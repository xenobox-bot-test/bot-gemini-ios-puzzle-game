import XCTest
@testable import PuzzleGameCore

final class BixbyiteHintFramePreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: BixbyiteHintFramePreferences!

    override func setUp() {
        super.setUp()
        suiteName = "BixbyiteHintFramePreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = BixbyiteHintFramePreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), BixbyiteHintFrameSettings())

        let custom = BixbyiteHintFrameSettings(
            isEnabled: true,
            style: .glow,
            durationSeconds: 1.5,
            frameThickness: 5.5,
            opacity: 0.9,
            minIdleSeconds: 10,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), BixbyiteHintFrameSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = BixbyiteHintFrameSettings(
            durationSeconds: .infinity,
            frameThickness: -0.0,
            opacity: -.infinity,
            minIdleSeconds: 999
        )
        XCTAssertEqual(extreme.durationSeconds, BixbyiteHintFrameSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.frameThickness, BixbyiteHintFrameSettings.minFrameThickness)
        XCTAssertEqual(extreme.frameThickness.sign, .plus)
        XCTAssertEqual(extreme.opacity, BixbyiteHintFrameSettings.minOpacity)
        XCTAssertEqual(extreme.minIdleSeconds, BixbyiteHintFrameSettings.maxAllowedIdleSeconds)

        let nanValues = BixbyiteHintFrameSettings(
            durationSeconds: .nan,
            frameThickness: .nan,
            opacity: .nan,
            minIdleSeconds: -4
        )
        XCTAssertEqual(nanValues.durationSeconds, BixbyiteHintFrameSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.frameThickness, BixbyiteHintFrameSettings.defaultFrameThickness)
        XCTAssertEqual(nanValues.opacity, BixbyiteHintFrameSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minIdleSeconds, BixbyiteHintFrameSettings.minAllowedIdleSeconds)
    }

    func testResolvedFrameWhenDisabledOffOrBelowThreshold() {
        let disabled = BixbyiteHintFrameSettings(isEnabled: false, style: .bold)
        XCTAssertFalse(disabled.resolvedFrame(idleSeconds: 10, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = BixbyiteHintFrameSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedFrame(idleSeconds: 10, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = BixbyiteHintFrameSettings(isEnabled: true, style: .thin, minIdleSeconds: 9)
        let belowPlan = settings.resolvedFrame(idleSeconds: 3, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.frameThickness.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedFrameAdaptsToReduceMotion() {
        let settings = BixbyiteHintFrameSettings(
            isEnabled: true,
            style: .glow,
            durationSeconds: 1.6,
            frameThickness: 4.5,
            opacity: 0.85,
            minIdleSeconds: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedFrame(idleSeconds: 8, scaleMultiplier: 1.8, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .thin)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.frameThickness, 4.5)
    }

    func testResolvedFrameHandlesNonFiniteAndNegativeZeroScale() {
        let settings = BixbyiteHintFrameSettings(
            isEnabled: true,
            style: .bold,
            durationSeconds: 0.78,
            frameThickness: 4.0,
            opacity: 0.8,
            minIdleSeconds: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedFrame(idleSeconds: 6, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.frameThickness, 8.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedFrame(idleSeconds: 6, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.frameThickness, 2.0, accuracy: 0.001)

        let nanPlan = settings.resolvedFrame(idleSeconds: 6, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.frameThickness, 4.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedFrame(idleSeconds: 6, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.frameThickness, 2.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: BixbyiteHintFramePreferences.storageKey)
        XCTAssertEqual(preferences.load(), BixbyiteHintFrameSettings())

        let outOfRange = #"{"isEnabled":true,"style":"bold","durationSeconds":40,"frameThickness":0.1,"opacity":4,"minIdleSeconds":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: BixbyiteHintFramePreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .bold)
        XCTAssertEqual(loaded.durationSeconds, BixbyiteHintFrameSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.frameThickness, BixbyiteHintFrameSettings.minFrameThickness)
        XCTAssertEqual(loaded.opacity, BixbyiteHintFrameSettings.maxOpacity)
        XCTAssertEqual(loaded.minIdleSeconds, BixbyiteHintFrameSettings.minAllowedIdleSeconds)
    }
}
