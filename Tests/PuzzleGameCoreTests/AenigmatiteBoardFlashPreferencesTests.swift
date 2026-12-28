import XCTest
@testable import PuzzleGameCore

final class AenigmatiteBoardFlashPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: AenigmatiteBoardFlashPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "AenigmatiteBoardFlashPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = AenigmatiteBoardFlashPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), AenigmatiteBoardFlashSettings())

        let custom = AenigmatiteBoardFlashSettings(
            isEnabled: true,
            style: .strobe,
            durationSeconds: 0.45,
            intensity: 0.8,
            opacity: 0.84,
            minComboCount: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), AenigmatiteBoardFlashSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = AenigmatiteBoardFlashSettings(
            durationSeconds: .infinity,
            intensity: -0.0,
            opacity: -.infinity,
            minComboCount: 99
        )
        XCTAssertEqual(extreme.durationSeconds, AenigmatiteBoardFlashSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.intensity, AenigmatiteBoardFlashSettings.minIntensity)
        XCTAssertEqual(extreme.intensity.sign, .plus)
        XCTAssertEqual(extreme.opacity, AenigmatiteBoardFlashSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, AenigmatiteBoardFlashSettings.maxAllowedComboCount)

        let nanValues = AenigmatiteBoardFlashSettings(
            durationSeconds: .nan,
            intensity: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, AenigmatiteBoardFlashSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.intensity, AenigmatiteBoardFlashSettings.defaultIntensity)
        XCTAssertEqual(nanValues.opacity, AenigmatiteBoardFlashSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, AenigmatiteBoardFlashSettings.minAllowedComboCount)
    }

    func testResolvedFlashWhenDisabledOffOrBelowThreshold() {
        let disabled = AenigmatiteBoardFlashSettings(isEnabled: false, style: .edge)
        XCTAssertFalse(disabled.resolvedFlash(comboCount: 5, intensityScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = AenigmatiteBoardFlashSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedFlash(comboCount: 5, intensityScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = AenigmatiteBoardFlashSettings(isEnabled: true, style: .soft, minComboCount: 6)
        let belowPlan = settings.resolvedFlash(comboCount: 3, intensityScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
    }

    func testResolvedFlashAdaptsToReduceMotion() {
        let settings = AenigmatiteBoardFlashSettings(
            isEnabled: true,
            style: .strobe,
            durationSeconds: 0.4,
            intensity: 0.75,
            opacity: 0.8,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedFlash(comboCount: 4, intensityScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .soft)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.intensity, 0.0)
    }

    func testResolvedFlashHandlesNonFiniteAndNegativeZeroScale() {
        let settings = AenigmatiteBoardFlashSettings(
            isEnabled: true,
            style: .edge,
            durationSeconds: 0.28,
            intensity: 0.4,
            opacity: 0.72,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedFlash(comboCount: 4, intensityScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.intensity, 0.8, accuracy: 0.001)

        let negInfPlan = settings.resolvedFlash(comboCount: 4, intensityScale: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.intensity, 0.4, accuracy: 0.001)

        let nanPlan = settings.resolvedFlash(comboCount: 4, intensityScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.intensity, 0.4, accuracy: 0.001)

        let negZeroPlan = settings.resolvedFlash(comboCount: 4, intensityScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.intensity, 0.2, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: AenigmatiteBoardFlashPreferences.storageKey)
        XCTAssertEqual(preferences.load(), AenigmatiteBoardFlashSettings())

        let outOfRange = #"{"isEnabled":true,"style":"edge","durationSeconds":99,"intensity":-1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: AenigmatiteBoardFlashPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .edge)
        XCTAssertEqual(loaded.durationSeconds, AenigmatiteBoardFlashSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.intensity, AenigmatiteBoardFlashSettings.minIntensity)
        XCTAssertEqual(loaded.opacity, AenigmatiteBoardFlashSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, AenigmatiteBoardFlashSettings.minAllowedComboCount)
    }
}
