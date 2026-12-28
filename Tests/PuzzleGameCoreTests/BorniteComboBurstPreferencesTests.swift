import XCTest
@testable import PuzzleGameCore

final class BorniteComboBurstPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: BorniteComboBurstPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "BorniteComboBurstPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = BorniteComboBurstPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), BorniteComboBurstSettings())

        let custom = BorniteComboBurstSettings(
            isEnabled: true,
            style: .burst,
            durationSeconds: 0.85,
            burstRadius: 32.0,
            opacity: 0.92,
            minComboLength: 5,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), BorniteComboBurstSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = BorniteComboBurstSettings(
            durationSeconds: .infinity,
            burstRadius: -0.0,
            opacity: -.infinity,
            minComboLength: 99
        )
        XCTAssertEqual(extreme.durationSeconds, BorniteComboBurstSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.burstRadius, BorniteComboBurstSettings.minBurstRadius)
        XCTAssertEqual(extreme.burstRadius.sign, .plus)
        XCTAssertEqual(extreme.opacity, BorniteComboBurstSettings.minOpacity)
        XCTAssertEqual(extreme.minComboLength, BorniteComboBurstSettings.maxAllowedComboLength)

        let nanValues = BorniteComboBurstSettings(
            durationSeconds: .nan,
            burstRadius: .nan,
            opacity: .nan,
            minComboLength: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, BorniteComboBurstSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.burstRadius, BorniteComboBurstSettings.defaultBurstRadius)
        XCTAssertEqual(nanValues.opacity, BorniteComboBurstSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboLength, BorniteComboBurstSettings.minAllowedComboLength)
    }

    func testResolvedBurstWhenDisabledOffOrBelowThreshold() {
        let disabled = BorniteComboBurstSettings(isEnabled: false, style: .flare)
        XCTAssertFalse(disabled.resolvedBurst(comboLength: 4, radiusScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = BorniteComboBurstSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedBurst(comboLength: 4, radiusScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = BorniteComboBurstSettings(isEnabled: true, style: .soft, minComboLength: 6)
        let belowPlan = settings.resolvedBurst(comboLength: 3, radiusScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.burstRadius.sign, .plus)
    }

    func testResolvedBurstAdaptsToReduceMotion() {
        let settings = BorniteComboBurstSettings(
            isEnabled: true,
            style: .burst,
            durationSeconds: 0.9,
            burstRadius: 24.0,
            opacity: 0.85,
            minComboLength: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedBurst(comboLength: 4, radiusScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .soft)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.burstRadius, 24.0, accuracy: 0.001)
    }

    func testResolvedBurstHandlesNonFiniteAndNegativeZeroScale() {
        let settings = BorniteComboBurstSettings(
            isEnabled: true,
            style: .flare,
            durationSeconds: 0.46,
            burstRadius: 20.0,
            opacity: 0.86,
            minComboLength: 1,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedBurst(comboLength: 3, radiusScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.burstRadius, 40.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedBurst(comboLength: 3, radiusScale: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.burstRadius, 10.0, accuracy: 0.001)

        let nanPlan = settings.resolvedBurst(comboLength: 3, radiusScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.burstRadius, 20.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedBurst(comboLength: 3, radiusScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.burstRadius, 10.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: BorniteComboBurstPreferences.storageKey)
        XCTAssertEqual(preferences.load(), BorniteComboBurstSettings())

        let outOfRange = #"{"isEnabled":true,"style":"flare","durationSeconds":40,"burstRadius":-5,"opacity":4,"minComboLength":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: BorniteComboBurstPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .flare)
        XCTAssertEqual(loaded.durationSeconds, BorniteComboBurstSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.burstRadius, BorniteComboBurstSettings.minBurstRadius)
        XCTAssertEqual(loaded.opacity, BorniteComboBurstSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboLength, BorniteComboBurstSettings.minAllowedComboLength)
    }
}
