import XCTest
@testable import PuzzleGameCore

final class NatroliteComboAuraPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: NatroliteComboAuraPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "NatroliteComboAuraPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = NatroliteComboAuraPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), NatroliteComboAuraSettings())

        let custom = NatroliteComboAuraSettings(
            isEnabled: true,
            style: .radiant,
            durationSeconds: 1.0,
            auraRadius: 40.0,
            opacity: 0.88,
            minComboCount: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), NatroliteComboAuraSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = NatroliteComboAuraSettings(
            durationSeconds: .infinity,
            auraRadius: -0.0,
            opacity: -.infinity,
            minComboCount: 99
        )
        XCTAssertEqual(extreme.durationSeconds, NatroliteComboAuraSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.auraRadius, NatroliteComboAuraSettings.minAuraRadius)
        XCTAssertEqual(extreme.auraRadius.sign, .plus)
        XCTAssertEqual(extreme.opacity, NatroliteComboAuraSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, NatroliteComboAuraSettings.maxAllowedComboCount)

        let nanValues = NatroliteComboAuraSettings(
            durationSeconds: .nan,
            auraRadius: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, NatroliteComboAuraSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.auraRadius, NatroliteComboAuraSettings.defaultAuraRadius)
        XCTAssertEqual(nanValues.opacity, NatroliteComboAuraSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, NatroliteComboAuraSettings.minAllowedComboCount)
    }

    func testResolvedAuraWhenDisabledOffOrBelowThreshold() {
        let disabled = NatroliteComboAuraSettings(isEnabled: false, style: .halo)
        XCTAssertFalse(disabled.resolvedAura(comboCount: 5, radiusScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = NatroliteComboAuraSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedAura(comboCount: 5, radiusScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = NatroliteComboAuraSettings(isEnabled: true, style: .mist, minComboCount: 6)
        let belowPlan = settings.resolvedAura(comboCount: 3, radiusScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
    }

    func testResolvedAuraAdaptsToReduceMotion() {
        let settings = NatroliteComboAuraSettings(
            isEnabled: true,
            style: .radiant,
            durationSeconds: 0.85,
            auraRadius: 32.0,
            opacity: 0.82,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedAura(comboCount: 4, radiusScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .mist)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.auraRadius, 0.0)
    }

    func testResolvedAuraHandlesNonFiniteAndNegativeZeroScale() {
        let settings = NatroliteComboAuraSettings(
            isEnabled: true,
            style: .halo,
            durationSeconds: 0.58,
            auraRadius: 24.0,
            opacity: 0.72,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedAura(comboCount: 4, radiusScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.auraRadius, 48.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedAura(comboCount: 4, radiusScale: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.auraRadius, 24.0, accuracy: 0.001)

        let nanPlan = settings.resolvedAura(comboCount: 4, radiusScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.auraRadius, 24.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedAura(comboCount: 4, radiusScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.auraRadius, 12.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: NatroliteComboAuraPreferences.storageKey)
        XCTAssertEqual(preferences.load(), NatroliteComboAuraSettings())

        let outOfRange = #"{"isEnabled":true,"style":"halo","durationSeconds":99,"auraRadius":-10,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: NatroliteComboAuraPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .halo)
        XCTAssertEqual(loaded.durationSeconds, NatroliteComboAuraSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.auraRadius, NatroliteComboAuraSettings.minAuraRadius)
        XCTAssertEqual(loaded.opacity, NatroliteComboAuraSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, NatroliteComboAuraSettings.minAllowedComboCount)
    }
}
