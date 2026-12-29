import XCTest
@testable import PuzzleGameCore

final class CarletoniteComboGlowPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: CarletoniteComboGlowPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "CarletoniteComboGlowPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = CarletoniteComboGlowPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), CarletoniteComboGlowSettings())

        let custom = CarletoniteComboGlowSettings(
            isEnabled: true,
            style: .cyan,
            durationSeconds: 1.42,
            glowSpread: 9.8,
            opacity: 0.94,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), CarletoniteComboGlowSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = CarletoniteComboGlowSettings(
            durationSeconds: .infinity,
            glowSpread: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, CarletoniteComboGlowSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.glowSpread, CarletoniteComboGlowSettings.minGlowSpread)
        XCTAssertEqual(extreme.glowSpread.sign, .plus)
        XCTAssertEqual(extreme.opacity, CarletoniteComboGlowSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, CarletoniteComboGlowSettings.maxAllowedComboCount)

        let nanValues = CarletoniteComboGlowSettings(
            durationSeconds: .nan,
            glowSpread: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, CarletoniteComboGlowSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.glowSpread, CarletoniteComboGlowSettings.defaultGlowSpread)
        XCTAssertEqual(nanValues.opacity, CarletoniteComboGlowSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, CarletoniteComboGlowSettings.minAllowedComboCount)
    }

    func testResolvedGlowWhenDisabledOffOrBelowThreshold() {
        let disabled = CarletoniteComboGlowSettings(isEnabled: false, style: .glow)
        XCTAssertFalse(disabled.resolvedGlow(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = CarletoniteComboGlowSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedGlow(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = CarletoniteComboGlowSettings(isEnabled: true, style: .gentle, minComboCount: 4)
        let belowPlan = settings.resolvedGlow(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.glowSpread.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedGlowAdaptsToReduceMotion() {
        let settings = CarletoniteComboGlowSettings(
            isEnabled: true,
            style: .cyan,
            durationSeconds: 1.5,
            glowSpread: 9.2,
            opacity: 0.92,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedGlow(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .gentle)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.glowSpread, 9.2)
    }

    func testResolvedGlowHandlesNonFiniteAndNegativeZeroScale() {
        let settings = CarletoniteComboGlowSettings(
            isEnabled: true,
            style: .glow,
            durationSeconds: 0.61,
            glowSpread: 7.2,
            opacity: 0.89,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedGlow(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.glowSpread, 14.4, accuracy: 0.001)

        let negInfPlan = settings.resolvedGlow(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.glowSpread, 3.6, accuracy: 0.001)

        let nanPlan = settings.resolvedGlow(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.glowSpread, 7.2, accuracy: 0.001)

        let negZeroPlan = settings.resolvedGlow(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.glowSpread, 3.6, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: CarletoniteComboGlowPreferences.storageKey)
        XCTAssertEqual(preferences.load(), CarletoniteComboGlowSettings())

        let outOfRange = #"{"isEnabled":true,"style":"glow","durationSeconds":25,"glowSpread":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: CarletoniteComboGlowPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .glow)
        XCTAssertEqual(loaded.durationSeconds, CarletoniteComboGlowSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.glowSpread, CarletoniteComboGlowSettings.minGlowSpread)
        XCTAssertEqual(loaded.opacity, CarletoniteComboGlowSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, CarletoniteComboGlowSettings.minAllowedComboCount)
    }
}
