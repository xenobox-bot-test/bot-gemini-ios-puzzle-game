import XCTest
@testable import PuzzleGameCore

final class BrochantiteHintFlarePreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: BrochantiteHintFlarePreferences!

    override func setUp() {
        super.setUp()
        suiteName = "BrochantiteHintFlarePreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = BrochantiteHintFlarePreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), BrochantiteHintFlareSettings())

        let custom = BrochantiteHintFlareSettings(
            isEnabled: true,
            style: .beacon,
            durationSeconds: 1.15,
            flareSpan: 8.5,
            opacity: 0.9,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), BrochantiteHintFlareSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = BrochantiteHintFlareSettings(
            durationSeconds: .infinity,
            flareSpan: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, BrochantiteHintFlareSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.flareSpan, BrochantiteHintFlareSettings.minFlareSpan)
        XCTAssertEqual(extreme.flareSpan.sign, .plus)
        XCTAssertEqual(extreme.opacity, BrochantiteHintFlareSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, BrochantiteHintFlareSettings.maxAllowedComboCount)

        let nanValues = BrochantiteHintFlareSettings(
            durationSeconds: .nan,
            flareSpan: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, BrochantiteHintFlareSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.flareSpan, BrochantiteHintFlareSettings.defaultFlareSpan)
        XCTAssertEqual(nanValues.opacity, BrochantiteHintFlareSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, BrochantiteHintFlareSettings.minAllowedComboCount)
    }

    func testResolvedFlareWhenDisabledOffOrBelowThreshold() {
        let disabled = BrochantiteHintFlareSettings(isEnabled: false, style: .flare)
        XCTAssertFalse(disabled.resolvedFlare(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = BrochantiteHintFlareSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedFlare(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = BrochantiteHintFlareSettings(isEnabled: true, style: .calm, minComboCount: 4)
        let belowPlan = settings.resolvedFlare(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.flareSpan.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedFlareAdaptsToReduceMotion() {
        let settings = BrochantiteHintFlareSettings(
            isEnabled: true,
            style: .beacon,
            durationSeconds: 1.1,
            flareSpan: 7.0,
            opacity: 0.85,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedFlare(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .calm)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.flareSpan, 7.0)
    }

    func testResolvedFlareHandlesNonFiniteAndNegativeZeroScale() {
        let settings = BrochantiteHintFlareSettings(
            isEnabled: true,
            style: .flare,
            durationSeconds: 0.54,
            flareSpan: 6.0,
            opacity: 0.8,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedFlare(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.flareSpan, 12.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedFlare(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.flareSpan, 3.0, accuracy: 0.001)

        let nanPlan = settings.resolvedFlare(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.flareSpan, 6.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedFlare(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.flareSpan, 3.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: BrochantiteHintFlarePreferences.storageKey)
        XCTAssertEqual(preferences.load(), BrochantiteHintFlareSettings())

        let outOfRange = #"{"isEnabled":true,"style":"flare","durationSeconds":25,"flareSpan":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: BrochantiteHintFlarePreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .flare)
        XCTAssertEqual(loaded.durationSeconds, BrochantiteHintFlareSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.flareSpan, BrochantiteHintFlareSettings.minFlareSpan)
        XCTAssertEqual(loaded.opacity, BrochantiteHintFlareSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, BrochantiteHintFlareSettings.minAllowedComboCount)
    }
}
