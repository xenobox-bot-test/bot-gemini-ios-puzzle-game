import XCTest
@testable import PuzzleGameCore

final class AmmoliteMatchPrismPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: AmmoliteMatchPrismPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "AmmoliteMatchPrismPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = AmmoliteMatchPrismPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), AmmoliteMatchPrismSettings())

        let custom = AmmoliteMatchPrismSettings(
            isEnabled: true,
            style: .vivid,
            durationSeconds: 1.35,
            prismRadius: 12.0,
            opacity: 0.92,
            minComboCount: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), AmmoliteMatchPrismSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = AmmoliteMatchPrismSettings(
            durationSeconds: .infinity,
            prismRadius: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, AmmoliteMatchPrismSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.prismRadius, AmmoliteMatchPrismSettings.minPrismRadius)
        XCTAssertEqual(extreme.prismRadius.sign, .plus)
        XCTAssertEqual(extreme.opacity, AmmoliteMatchPrismSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, AmmoliteMatchPrismSettings.maxAllowedComboCount)

        let nanValues = AmmoliteMatchPrismSettings(
            durationSeconds: .nan,
            prismRadius: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, AmmoliteMatchPrismSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.prismRadius, AmmoliteMatchPrismSettings.defaultPrismRadius)
        XCTAssertEqual(nanValues.opacity, AmmoliteMatchPrismSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, AmmoliteMatchPrismSettings.minAllowedComboCount)
    }

    func testResolvedPrismWhenDisabledOffOrBelowThreshold() {
        let disabled = AmmoliteMatchPrismSettings(isEnabled: false, style: .prism)
        XCTAssertFalse(disabled.resolvedPrism(comboCount: 6, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = AmmoliteMatchPrismSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedPrism(comboCount: 6, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = AmmoliteMatchPrismSettings(isEnabled: true, style: .subtle, minComboCount: 5)
        let belowPlan = settings.resolvedPrism(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.prismRadius.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedPrismAdaptsToReduceMotion() {
        let settings = AmmoliteMatchPrismSettings(
            isEnabled: true,
            style: .vivid,
            durationSeconds: 1.25,
            prismRadius: 11.0,
            opacity: 0.85,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedPrism(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .subtle)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.prismRadius, 11.0)
    }

    func testResolvedPrismHandlesNonFiniteAndNegativeZeroScale() {
        let settings = AmmoliteMatchPrismSettings(
            isEnabled: true,
            style: .prism,
            durationSeconds: 0.68,
            prismRadius: 10.0,
            opacity: 0.86,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedPrism(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.prismRadius, 20.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedPrism(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.prismRadius, 5.0, accuracy: 0.001)

        let nanPlan = settings.resolvedPrism(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.prismRadius, 10.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedPrism(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.prismRadius, 5.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: AmmoliteMatchPrismPreferences.storageKey)
        XCTAssertEqual(preferences.load(), AmmoliteMatchPrismSettings())

        let outOfRange = #"{"isEnabled":true,"style":"prism","durationSeconds":25,"prismRadius":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: AmmoliteMatchPrismPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .prism)
        XCTAssertEqual(loaded.durationSeconds, AmmoliteMatchPrismSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.prismRadius, AmmoliteMatchPrismSettings.minPrismRadius)
        XCTAssertEqual(loaded.opacity, AmmoliteMatchPrismSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, AmmoliteMatchPrismSettings.minAllowedComboCount)
    }
}
