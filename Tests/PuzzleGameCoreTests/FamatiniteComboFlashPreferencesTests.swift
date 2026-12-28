import XCTest
@testable import PuzzleGameCore

final class FamatiniteComboFlashPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: FamatiniteComboFlashPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "FamatiniteComboFlashPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = FamatiniteComboFlashPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), FamatiniteComboFlashSettings())

        let custom = FamatiniteComboFlashSettings(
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
        XCTAssertEqual(preferences.load(), FamatiniteComboFlashSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = FamatiniteComboFlashSettings(
            durationSeconds: .infinity,
            flashSpread: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, FamatiniteComboFlashSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.flashSpread, FamatiniteComboFlashSettings.minFlashSpread)
        XCTAssertEqual(extreme.flashSpread.sign, .plus)
        XCTAssertEqual(extreme.opacity, FamatiniteComboFlashSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, FamatiniteComboFlashSettings.maxAllowedComboCount)

        let nanValues = FamatiniteComboFlashSettings(
            durationSeconds: .nan,
            flashSpread: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, FamatiniteComboFlashSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.flashSpread, FamatiniteComboFlashSettings.defaultFlashSpread)
        XCTAssertEqual(nanValues.opacity, FamatiniteComboFlashSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, FamatiniteComboFlashSettings.minAllowedComboCount)
    }

    func testResolvedFlashWhenDisabledOffOrBelowThreshold() {
        let disabled = FamatiniteComboFlashSettings(isEnabled: false, style: .vivid)
        XCTAssertFalse(disabled.resolvedFlash(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = FamatiniteComboFlashSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedFlash(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = FamatiniteComboFlashSettings(isEnabled: true, style: .muted, minComboCount: 4)
        let belowPlan = settings.resolvedFlash(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.flashSpread.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedFlashAdaptsToReduceMotion() {
        let settings = FamatiniteComboFlashSettings(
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
        XCTAssertEqual(plan.style, .muted)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.flashSpread, 4.0)
    }

    func testResolvedFlashHandlesNonFiniteAndNegativeZeroScale() {
        let settings = FamatiniteComboFlashSettings(
            isEnabled: true,
            style: .vivid,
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
        defaults.set(Data("corrupt".utf8), forKey: FamatiniteComboFlashPreferences.storageKey)
        XCTAssertEqual(preferences.load(), FamatiniteComboFlashSettings())

        let outOfRange = #"{"isEnabled":true,"style":"vivid","durationSeconds":25,"flashSpread":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: FamatiniteComboFlashPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .vivid)
        XCTAssertEqual(loaded.durationSeconds, FamatiniteComboFlashSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.flashSpread, FamatiniteComboFlashSettings.minFlashSpread)
        XCTAssertEqual(loaded.opacity, FamatiniteComboFlashSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, FamatiniteComboFlashSettings.minAllowedComboCount)
    }
}
