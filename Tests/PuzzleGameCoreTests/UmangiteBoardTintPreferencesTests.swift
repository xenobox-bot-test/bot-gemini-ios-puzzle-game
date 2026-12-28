import XCTest
@testable import PuzzleGameCore

final class UmangiteBoardTintPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: UmangiteBoardTintPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "UmangiteBoardTintPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = UmangiteBoardTintPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), UmangiteBoardTintSettings())

        let custom = UmangiteBoardTintSettings(
            isEnabled: true,
            style: .deep,
            durationSeconds: 1.4,
            tintSpread: 14.0,
            opacity: 0.88,
            minComboCount: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), UmangiteBoardTintSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = UmangiteBoardTintSettings(
            durationSeconds: .infinity,
            tintSpread: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, UmangiteBoardTintSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.tintSpread, UmangiteBoardTintSettings.minTintSpread)
        XCTAssertEqual(extreme.tintSpread.sign, .plus)
        XCTAssertEqual(extreme.opacity, UmangiteBoardTintSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, UmangiteBoardTintSettings.maxAllowedComboCount)

        let nanValues = UmangiteBoardTintSettings(
            durationSeconds: .nan,
            tintSpread: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, UmangiteBoardTintSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.tintSpread, UmangiteBoardTintSettings.defaultTintSpread)
        XCTAssertEqual(nanValues.opacity, UmangiteBoardTintSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, UmangiteBoardTintSettings.minAllowedComboCount)
    }

    func testResolvedTintWhenDisabledOffOrBelowThreshold() {
        let disabled = UmangiteBoardTintSettings(isEnabled: false, style: .wash)
        XCTAssertFalse(disabled.resolvedTint(comboCount: 6, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = UmangiteBoardTintSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedTint(comboCount: 6, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = UmangiteBoardTintSettings(isEnabled: true, style: .muted, minComboCount: 5)
        let belowPlan = settings.resolvedTint(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.tintSpread.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedTintAdaptsToReduceMotion() {
        let settings = UmangiteBoardTintSettings(
            isEnabled: true,
            style: .deep,
            durationSeconds: 1.35,
            tintSpread: 11.0,
            opacity: 0.8,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedTint(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .muted)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.tintSpread, 11.0)
    }

    func testResolvedTintHandlesNonFiniteAndNegativeZeroScale() {
        let settings = UmangiteBoardTintSettings(
            isEnabled: true,
            style: .wash,
            durationSeconds: 0.72,
            tintSpread: 12.0,
            opacity: 0.76,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedTint(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.tintSpread, 24.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedTint(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.tintSpread, 6.0, accuracy: 0.001)

        let nanPlan = settings.resolvedTint(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.tintSpread, 12.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedTint(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.tintSpread, 6.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: UmangiteBoardTintPreferences.storageKey)
        XCTAssertEqual(preferences.load(), UmangiteBoardTintSettings())

        let outOfRange = #"{"isEnabled":true,"style":"wash","durationSeconds":30,"tintSpread":0.2,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: UmangiteBoardTintPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .wash)
        XCTAssertEqual(loaded.durationSeconds, UmangiteBoardTintSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.tintSpread, UmangiteBoardTintSettings.minTintSpread)
        XCTAssertEqual(loaded.opacity, UmangiteBoardTintSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, UmangiteBoardTintSettings.minAllowedComboCount)
    }
}
