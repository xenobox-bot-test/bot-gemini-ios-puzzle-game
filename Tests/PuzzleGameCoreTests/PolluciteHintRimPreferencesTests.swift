import XCTest
@testable import PuzzleGameCore

final class PolluciteHintRimPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: PolluciteHintRimPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "PolluciteHintRimPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = PolluciteHintRimPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), PolluciteHintRimSettings())

        let custom = PolluciteHintRimSettings(
            isEnabled: true,
            style: .opal,
            durationSeconds: 1.06,
            rimWidth: 7.2,
            opacity: 0.9,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), PolluciteHintRimSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = PolluciteHintRimSettings(
            durationSeconds: .infinity,
            rimWidth: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, PolluciteHintRimSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.rimWidth, PolluciteHintRimSettings.minRimWidth)
        XCTAssertEqual(extreme.rimWidth.sign, .plus)
        XCTAssertEqual(extreme.opacity, PolluciteHintRimSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, PolluciteHintRimSettings.maxAllowedComboCount)

        let nanValues = PolluciteHintRimSettings(
            durationSeconds: .nan,
            rimWidth: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, PolluciteHintRimSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.rimWidth, PolluciteHintRimSettings.defaultRimWidth)
        XCTAssertEqual(nanValues.opacity, PolluciteHintRimSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, PolluciteHintRimSettings.minAllowedComboCount)
    }

    func testResolvedRimWhenDisabledOffOrBelowThreshold() {
        let disabled = PolluciteHintRimSettings(isEnabled: false, style: .rim)
        XCTAssertFalse(disabled.resolvedRim(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = PolluciteHintRimSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedRim(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = PolluciteHintRimSettings(isEnabled: true, style: .thin, minComboCount: 4)
        let belowPlan = settings.resolvedRim(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.rimWidth.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedRimAdaptsToReduceMotion() {
        let settings = PolluciteHintRimSettings(
            isEnabled: true,
            style: .opal,
            durationSeconds: 1.1,
            rimWidth: 6.4,
            opacity: 0.88,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedRim(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .thin)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.rimWidth, 6.4)
    }

    func testResolvedRimHandlesNonFiniteAndNegativeZeroScale() {
        let settings = PolluciteHintRimSettings(
            isEnabled: true,
            style: .rim,
            durationSeconds: 0.48,
            rimWidth: 5.2,
            opacity: 0.84,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedRim(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.rimWidth, 10.4, accuracy: 0.001)

        let negInfPlan = settings.resolvedRim(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.rimWidth, 2.6, accuracy: 0.001)

        let nanPlan = settings.resolvedRim(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.rimWidth, 5.2, accuracy: 0.001)

        let negZeroPlan = settings.resolvedRim(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.rimWidth, 2.6, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: PolluciteHintRimPreferences.storageKey)
        XCTAssertEqual(preferences.load(), PolluciteHintRimSettings())

        let outOfRange = #"{"isEnabled":true,"style":"rim","durationSeconds":25,"rimWidth":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: PolluciteHintRimPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .rim)
        XCTAssertEqual(loaded.durationSeconds, PolluciteHintRimSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.rimWidth, PolluciteHintRimSettings.minRimWidth)
        XCTAssertEqual(loaded.opacity, PolluciteHintRimSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, PolluciteHintRimSettings.minAllowedComboCount)
    }
}
