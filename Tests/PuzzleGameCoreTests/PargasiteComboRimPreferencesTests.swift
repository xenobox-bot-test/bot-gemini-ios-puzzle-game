import XCTest
@testable import PuzzleGameCore

final class PargasiteComboRimPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: PargasiteComboRimPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "PargasiteComboRimPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = PargasiteComboRimPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), PargasiteComboRimSettings())

        let custom = PargasiteComboRimSettings(
            isEnabled: true,
            style: .glow,
            durationSeconds: 1.2,
            rimThickness: 5.5,
            opacity: 0.92,
            minComboCount: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), PargasiteComboRimSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = PargasiteComboRimSettings(
            durationSeconds: .infinity,
            rimThickness: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, PargasiteComboRimSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.rimThickness, PargasiteComboRimSettings.minRimThickness)
        XCTAssertEqual(extreme.rimThickness.sign, .plus)
        XCTAssertEqual(extreme.opacity, PargasiteComboRimSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, PargasiteComboRimSettings.maxAllowedComboCount)

        let nanValues = PargasiteComboRimSettings(
            durationSeconds: .nan,
            rimThickness: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, PargasiteComboRimSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.rimThickness, PargasiteComboRimSettings.defaultRimThickness)
        XCTAssertEqual(nanValues.opacity, PargasiteComboRimSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, PargasiteComboRimSettings.minAllowedComboCount)
    }

    func testResolvedRimWhenDisabledOffOrBelowThreshold() {
        let disabled = PargasiteComboRimSettings(isEnabled: false, style: .bold)
        XCTAssertFalse(disabled.resolvedRim(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = PargasiteComboRimSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedRim(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = PargasiteComboRimSettings(isEnabled: true, style: .hairline, minComboCount: 4)
        let belowPlan = settings.resolvedRim(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.rimThickness.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedRimAdaptsToReduceMotion() {
        let settings = PargasiteComboRimSettings(
            isEnabled: true,
            style: .glow,
            durationSeconds: 1.4,
            rimThickness: 4.5,
            opacity: 0.85,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedRim(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .hairline)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.rimThickness, 4.5)
    }

    func testResolvedRimHandlesNonFiniteAndNegativeZeroScale() {
        let settings = PargasiteComboRimSettings(
            isEnabled: true,
            style: .bold,
            durationSeconds: 0.64,
            rimThickness: 4.0,
            opacity: 0.82,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedRim(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.rimThickness, 8.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedRim(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.rimThickness, 2.0, accuracy: 0.001)

        let nanPlan = settings.resolvedRim(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.rimThickness, 4.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedRim(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.rimThickness, 2.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: PargasiteComboRimPreferences.storageKey)
        XCTAssertEqual(preferences.load(), PargasiteComboRimSettings())

        let outOfRange = #"{"isEnabled":true,"style":"bold","durationSeconds":25,"rimThickness":0.1,"opacity":3,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: PargasiteComboRimPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .bold)
        XCTAssertEqual(loaded.durationSeconds, PargasiteComboRimSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.rimThickness, PargasiteComboRimSettings.minRimThickness)
        XCTAssertEqual(loaded.opacity, PargasiteComboRimSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, PargasiteComboRimSettings.minAllowedComboCount)
    }
}
