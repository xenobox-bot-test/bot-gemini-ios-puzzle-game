import XCTest
@testable import PuzzleGameCore

final class SpheneHintSheenPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: SpheneHintSheenPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "SpheneHintSheenPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = SpheneHintSheenPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), SpheneHintSheenSettings())

        let custom = SpheneHintSheenSettings(
            isEnabled: true,
            style: .olive,
            durationSeconds: 1.2,
            sheenRadius: 8.8,
            opacity: 0.9,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), SpheneHintSheenSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = SpheneHintSheenSettings(
            durationSeconds: .infinity,
            sheenRadius: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, SpheneHintSheenSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.sheenRadius, SpheneHintSheenSettings.minSheenRadius)
        XCTAssertEqual(extreme.sheenRadius.sign, .plus)
        XCTAssertEqual(extreme.opacity, SpheneHintSheenSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, SpheneHintSheenSettings.maxAllowedComboCount)

        let nanValues = SpheneHintSheenSettings(
            durationSeconds: .nan,
            sheenRadius: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, SpheneHintSheenSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.sheenRadius, SpheneHintSheenSettings.defaultSheenRadius)
        XCTAssertEqual(nanValues.opacity, SpheneHintSheenSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, SpheneHintSheenSettings.minAllowedComboCount)
    }

    func testResolvedSheenWhenDisabledOffOrBelowThreshold() {
        let disabled = SpheneHintSheenSettings(isEnabled: false, style: .sheen)
        XCTAssertFalse(disabled.resolvedSheen(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = SpheneHintSheenSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedSheen(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = SpheneHintSheenSettings(isEnabled: true, style: .calm, minComboCount: 4)
        let belowPlan = settings.resolvedSheen(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.sheenRadius.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedSheenAdaptsToReduceMotion() {
        let settings = SpheneHintSheenSettings(
            isEnabled: true,
            style: .olive,
            durationSeconds: 1.24,
            sheenRadius: 8.2,
            opacity: 0.88,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedSheen(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .calm)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.sheenRadius, 8.2)
    }

    func testResolvedSheenHandlesNonFiniteAndNegativeZeroScale() {
        let settings = SpheneHintSheenSettings(
            isEnabled: true,
            style: .sheen,
            durationSeconds: 0.55,
            sheenRadius: 6.0,
            opacity: 0.84,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedSheen(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.sheenRadius, 12.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedSheen(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.sheenRadius, 3.0, accuracy: 0.001)

        let nanPlan = settings.resolvedSheen(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.sheenRadius, 6.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedSheen(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.sheenRadius, 3.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: SpheneHintSheenPreferences.storageKey)
        XCTAssertEqual(preferences.load(), SpheneHintSheenSettings())

        let outOfRange = #"{"isEnabled":true,"style":"sheen","durationSeconds":25,"sheenRadius":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: SpheneHintSheenPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .sheen)
        XCTAssertEqual(loaded.durationSeconds, SpheneHintSheenSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.sheenRadius, SpheneHintSheenSettings.minSheenRadius)
        XCTAssertEqual(loaded.opacity, SpheneHintSheenSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, SpheneHintSheenSettings.minAllowedComboCount)
    }
}
