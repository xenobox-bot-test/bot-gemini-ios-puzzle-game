import XCTest
@testable import PuzzleGameCore

final class SylviteMatchVeilPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: SylviteMatchVeilPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "SylviteMatchVeilPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = SylviteMatchVeilPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), SylviteMatchVeilSettings())

        let custom = SylviteMatchVeilSettings(
            isEnabled: true,
            style: .rose,
            durationSeconds: 1.1,
            veilRadius: 8.4,
            opacity: 0.91,
            minComboCount: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), SylviteMatchVeilSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = SylviteMatchVeilSettings(
            durationSeconds: .infinity,
            veilRadius: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, SylviteMatchVeilSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.veilRadius, SylviteMatchVeilSettings.minVeilRadius)
        XCTAssertEqual(extreme.veilRadius.sign, .plus)
        XCTAssertEqual(extreme.opacity, SylviteMatchVeilSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, SylviteMatchVeilSettings.maxAllowedComboCount)

        let nanValues = SylviteMatchVeilSettings(
            durationSeconds: .nan,
            veilRadius: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, SylviteMatchVeilSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.veilRadius, SylviteMatchVeilSettings.defaultVeilRadius)
        XCTAssertEqual(nanValues.opacity, SylviteMatchVeilSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, SylviteMatchVeilSettings.minAllowedComboCount)
    }

    func testResolvedVeilWhenDisabledOffOrBelowThreshold() {
        let disabled = SylviteMatchVeilSettings(isEnabled: false, style: .veil)
        XCTAssertFalse(disabled.resolvedVeil(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = SylviteMatchVeilSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedVeil(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = SylviteMatchVeilSettings(isEnabled: true, style: .thin, minComboCount: 4)
        let belowPlan = settings.resolvedVeil(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.veilRadius.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedVeilAdaptsToReduceMotion() {
        let settings = SylviteMatchVeilSettings(
            isEnabled: true,
            style: .rose,
            durationSeconds: 1.2,
            veilRadius: 7.4,
            opacity: 0.88,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedVeil(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .thin)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.veilRadius, 7.4)
    }

    func testResolvedVeilHandlesNonFiniteAndNegativeZeroScale() {
        let settings = SylviteMatchVeilSettings(
            isEnabled: true,
            style: .veil,
            durationSeconds: 0.5,
            veilRadius: 5.2,
            opacity: 0.82,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedVeil(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.veilRadius, 10.4, accuracy: 0.001)

        let negInfPlan = settings.resolvedVeil(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.veilRadius, 2.6, accuracy: 0.001)

        let nanPlan = settings.resolvedVeil(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.veilRadius, 5.2, accuracy: 0.001)

        let negZeroPlan = settings.resolvedVeil(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.veilRadius, 2.6, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: SylviteMatchVeilPreferences.storageKey)
        XCTAssertEqual(preferences.load(), SylviteMatchVeilSettings())

        let outOfRange = #"{"isEnabled":true,"style":"veil","durationSeconds":25,"veilRadius":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: SylviteMatchVeilPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .veil)
        XCTAssertEqual(loaded.durationSeconds, SylviteMatchVeilSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.veilRadius, SylviteMatchVeilSettings.minVeilRadius)
        XCTAssertEqual(loaded.opacity, SylviteMatchVeilSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, SylviteMatchVeilSettings.minAllowedComboCount)
    }
}
