import XCTest
@testable import PuzzleGameCore

final class PetaliteMatchMistPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: PetaliteMatchMistPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "PetaliteMatchMistPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = PetaliteMatchMistPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), PetaliteMatchMistSettings())

        let custom = PetaliteMatchMistSettings(
            isEnabled: true,
            style: .pearl,
            durationSeconds: 1.22,
            mistRadius: 9.0,
            opacity: 0.93,
            minComboCount: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), PetaliteMatchMistSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = PetaliteMatchMistSettings(
            durationSeconds: .infinity,
            mistRadius: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, PetaliteMatchMistSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.mistRadius, PetaliteMatchMistSettings.minMistRadius)
        XCTAssertEqual(extreme.mistRadius.sign, .plus)
        XCTAssertEqual(extreme.opacity, PetaliteMatchMistSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, PetaliteMatchMistSettings.maxAllowedComboCount)

        let nanValues = PetaliteMatchMistSettings(
            durationSeconds: .nan,
            mistRadius: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, PetaliteMatchMistSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.mistRadius, PetaliteMatchMistSettings.defaultMistRadius)
        XCTAssertEqual(nanValues.opacity, PetaliteMatchMistSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, PetaliteMatchMistSettings.minAllowedComboCount)
    }

    func testResolvedMistWhenDisabledOffOrBelowThreshold() {
        let disabled = PetaliteMatchMistSettings(isEnabled: false, style: .mist)
        XCTAssertFalse(disabled.resolvedMist(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = PetaliteMatchMistSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedMist(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = PetaliteMatchMistSettings(isEnabled: true, style: .light, minComboCount: 4)
        let belowPlan = settings.resolvedMist(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.mistRadius.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedMistAdaptsToReduceMotion() {
        let settings = PetaliteMatchMistSettings(
            isEnabled: true,
            style: .pearl,
            durationSeconds: 1.24,
            mistRadius: 8.2,
            opacity: 0.9,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedMist(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .light)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.mistRadius, 8.2)
    }

    func testResolvedMistHandlesNonFiniteAndNegativeZeroScale() {
        let settings = PetaliteMatchMistSettings(
            isEnabled: true,
            style: .mist,
            durationSeconds: 0.56,
            mistRadius: 6.0,
            opacity: 0.87,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedMist(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.mistRadius, 12.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedMist(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.mistRadius, 3.0, accuracy: 0.001)

        let nanPlan = settings.resolvedMist(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.mistRadius, 6.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedMist(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.mistRadius, 3.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: PetaliteMatchMistPreferences.storageKey)
        XCTAssertEqual(preferences.load(), PetaliteMatchMistSettings())

        let outOfRange = #"{"isEnabled":true,"style":"mist","durationSeconds":25,"mistRadius":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: PetaliteMatchMistPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .mist)
        XCTAssertEqual(loaded.durationSeconds, PetaliteMatchMistSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.mistRadius, PetaliteMatchMistSettings.minMistRadius)
        XCTAssertEqual(loaded.opacity, PetaliteMatchMistSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, PetaliteMatchMistSettings.minAllowedComboCount)
    }
}
