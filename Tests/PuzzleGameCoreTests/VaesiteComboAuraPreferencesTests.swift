import XCTest
@testable import PuzzleGameCore

final class VaesiteComboAuraPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: VaesiteComboAuraPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "VaesiteComboAuraPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = VaesiteComboAuraPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), VaesiteComboAuraSettings())

        let custom = VaesiteComboAuraSettings(
            isEnabled: true,
            style: .radiant,
            durationSeconds: 1.25,
            auraWidth: 8.5,
            opacity: 0.9,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), VaesiteComboAuraSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = VaesiteComboAuraSettings(
            durationSeconds: .infinity,
            auraWidth: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, VaesiteComboAuraSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.auraWidth, VaesiteComboAuraSettings.minAuraWidth)
        XCTAssertEqual(extreme.auraWidth.sign, .plus)
        XCTAssertEqual(extreme.opacity, VaesiteComboAuraSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, VaesiteComboAuraSettings.maxAllowedComboCount)

        let nanValues = VaesiteComboAuraSettings(
            durationSeconds: .nan,
            auraWidth: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, VaesiteComboAuraSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.auraWidth, VaesiteComboAuraSettings.defaultAuraWidth)
        XCTAssertEqual(nanValues.opacity, VaesiteComboAuraSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, VaesiteComboAuraSettings.minAllowedComboCount)
    }

    func testResolvedAuraWhenDisabledOffOrBelowThreshold() {
        let disabled = VaesiteComboAuraSettings(isEnabled: false, style: .pulse)
        XCTAssertFalse(disabled.resolvedAura(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = VaesiteComboAuraSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedAura(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = VaesiteComboAuraSettings(isEnabled: true, style: .calm, minComboCount: 4)
        let belowPlan = settings.resolvedAura(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.auraWidth.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedAuraAdaptsToReduceMotion() {
        let settings = VaesiteComboAuraSettings(
            isEnabled: true,
            style: .radiant,
            durationSeconds: 1.1,
            auraWidth: 7.5,
            opacity: 0.85,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedAura(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .calm)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.auraWidth, 7.5)
    }

    func testResolvedAuraHandlesNonFiniteAndNegativeZeroScale() {
        let settings = VaesiteComboAuraSettings(
            isEnabled: true,
            style: .pulse,
            durationSeconds: 0.64,
            auraWidth: 6.0,
            opacity: 0.8,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedAura(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.auraWidth, 12.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedAura(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.auraWidth, 3.0, accuracy: 0.001)

        let nanPlan = settings.resolvedAura(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.auraWidth, 6.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedAura(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.auraWidth, 3.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: VaesiteComboAuraPreferences.storageKey)
        XCTAssertEqual(preferences.load(), VaesiteComboAuraSettings())

        let outOfRange = #"{"isEnabled":true,"style":"pulse","durationSeconds":25,"auraWidth":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: VaesiteComboAuraPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .pulse)
        XCTAssertEqual(loaded.durationSeconds, VaesiteComboAuraSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.auraWidth, VaesiteComboAuraSettings.minAuraWidth)
        XCTAssertEqual(loaded.opacity, VaesiteComboAuraSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, VaesiteComboAuraSettings.minAllowedComboCount)
    }
}
