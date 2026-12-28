import XCTest
@testable import PuzzleGameCore

final class SamsoniteComboFlashPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: SamsoniteComboFlashPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "SamsoniteComboFlashPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = SamsoniteComboFlashPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), SamsoniteComboFlashSettings())

        let custom = SamsoniteComboFlashSettings(
            isEnabled: true,
            style: .peak,
            durationSeconds: 1.4,
            flashSpread: 4.5,
            opacity: 0.92,
            minComboCount: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), SamsoniteComboFlashSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = SamsoniteComboFlashSettings(
            durationSeconds: .infinity,
            flashSpread: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, SamsoniteComboFlashSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.flashSpread, SamsoniteComboFlashSettings.minFlashSpread)
        XCTAssertEqual(extreme.flashSpread.sign, .plus)
        XCTAssertEqual(extreme.opacity, SamsoniteComboFlashSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, SamsoniteComboFlashSettings.maxAllowedComboCount)

        let nanValues = SamsoniteComboFlashSettings(
            durationSeconds: .nan,
            flashSpread: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, SamsoniteComboFlashSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.flashSpread, SamsoniteComboFlashSettings.defaultFlashSpread)
        XCTAssertEqual(nanValues.opacity, SamsoniteComboFlashSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, SamsoniteComboFlashSettings.minAllowedComboCount)
    }

    func testResolvedFlashWhenDisabledOffOrBelowThreshold() {
        let disabled = SamsoniteComboFlashSettings(isEnabled: false, style: .bright)
        XCTAssertFalse(disabled.resolvedFlash(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = SamsoniteComboFlashSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedFlash(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = SamsoniteComboFlashSettings(isEnabled: true, style: .dim, minComboCount: 4)
        let belowPlan = settings.resolvedFlash(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.flashSpread.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedFlashAdaptsToReduceMotion() {
        let settings = SamsoniteComboFlashSettings(
            isEnabled: true,
            style: .peak,
            durationSeconds: 1.2,
            flashSpread: 4.0,
            opacity: 0.85,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedFlash(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .dim)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.flashSpread, 4.0)
    }

    func testResolvedFlashHandlesNonFiniteAndNegativeZeroScale() {
        let settings = SamsoniteComboFlashSettings(
            isEnabled: true,
            style: .bright,
            durationSeconds: 0.68,
            flashSpread: 4.0,
            opacity: 0.8,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedFlash(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.flashSpread, 8.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedFlash(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.flashSpread, 2.0, accuracy: 0.001)

        let nanPlan = settings.resolvedFlash(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.flashSpread, 4.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedFlash(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.flashSpread, 2.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: SamsoniteComboFlashPreferences.storageKey)
        XCTAssertEqual(preferences.load(), SamsoniteComboFlashSettings())

        let outOfRange = #"{"isEnabled":true,"style":"bright","durationSeconds":25,"flashSpread":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: SamsoniteComboFlashPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .bright)
        XCTAssertEqual(loaded.durationSeconds, SamsoniteComboFlashSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.flashSpread, SamsoniteComboFlashSettings.minFlashSpread)
        XCTAssertEqual(loaded.opacity, SamsoniteComboFlashSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, SamsoniteComboFlashSettings.minAllowedComboCount)
    }
}
