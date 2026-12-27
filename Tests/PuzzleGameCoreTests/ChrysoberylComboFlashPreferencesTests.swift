import XCTest
@testable import PuzzleGameCore

final class ChrysoberylComboFlashPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: ChrysoberylComboFlashPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "ChrysoberylComboFlashPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = ChrysoberylComboFlashPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), ChrysoberylComboFlashSettings())

        let custom = ChrysoberylComboFlashSettings(
            isEnabled: true,
            style: .glint,
            durationSeconds: 0.78,
            brightnessBoost: 0.6,
            opacity: 0.92,
            minComboCount: 5,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), ChrysoberylComboFlashSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = ChrysoberylComboFlashSettings(
            durationSeconds: .infinity,
            brightnessBoost: -0.0,
            opacity: -.infinity,
            minComboCount: 99
        )
        XCTAssertEqual(extreme.durationSeconds, ChrysoberylComboFlashSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.brightnessBoost, ChrysoberylComboFlashSettings.minBrightnessBoost)
        XCTAssertEqual(extreme.brightnessBoost.sign, .plus)
        XCTAssertEqual(extreme.opacity, ChrysoberylComboFlashSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, ChrysoberylComboFlashSettings.maxAllowedComboCount)

        let nanValues = ChrysoberylComboFlashSettings(
            durationSeconds: .nan,
            brightnessBoost: .nan,
            opacity: .nan,
            minComboCount: -2
        )
        XCTAssertEqual(nanValues.durationSeconds, ChrysoberylComboFlashSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.brightnessBoost, ChrysoberylComboFlashSettings.defaultBrightnessBoost)
        XCTAssertEqual(nanValues.opacity, ChrysoberylComboFlashSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, ChrysoberylComboFlashSettings.minAllowedComboCount)
    }

    func testResolvedFlashWhenDisabledOffOrBelowThreshold() {
        let disabled = ChrysoberylComboFlashSettings(isEnabled: false, style: .flare)
        XCTAssertFalse(disabled.resolvedFlash(comboCount: 5, boostScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = ChrysoberylComboFlashSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedFlash(comboCount: 5, boostScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = ChrysoberylComboFlashSettings(isEnabled: true, style: .pulse, minComboCount: 4)
        let belowPlan = settings.resolvedFlash(comboCount: 2, boostScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
    }

    func testResolvedFlashAdaptsToReduceMotion() {
        let settings = ChrysoberylComboFlashSettings(
            isEnabled: true,
            style: .glint,
            durationSeconds: 0.66,
            brightnessBoost: 0.4,
            opacity: 0.85,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedFlash(comboCount: 4, boostScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .pulse)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.brightnessBoost, 0.4, accuracy: 0.001)
    }

    func testResolvedFlashHandlesNonFiniteAndNegativeZeroScale() {
        let settings = ChrysoberylComboFlashSettings(
            isEnabled: true,
            style: .flare,
            durationSeconds: 0.44,
            brightnessBoost: 0.3,
            opacity: 0.8,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedFlash(comboCount: 4, boostScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.brightnessBoost, 0.6, accuracy: 0.001)

        let nanPlan = settings.resolvedFlash(comboCount: 4, boostScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.brightnessBoost, 0.3, accuracy: 0.001)

        let negZeroPlan = settings.resolvedFlash(comboCount: 4, boostScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.brightnessBoost, 0.15, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: ChrysoberylComboFlashPreferences.storageKey)
        XCTAssertEqual(preferences.load(), ChrysoberylComboFlashSettings())

        let outOfRange = #"{"isEnabled":true,"style":"flare","durationSeconds":99,"brightnessBoost":-5,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: ChrysoberylComboFlashPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .flare)
        XCTAssertEqual(loaded.durationSeconds, ChrysoberylComboFlashSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.brightnessBoost, ChrysoberylComboFlashSettings.minBrightnessBoost)
        XCTAssertEqual(loaded.opacity, ChrysoberylComboFlashSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, ChrysoberylComboFlashSettings.minAllowedComboCount)
    }
}
