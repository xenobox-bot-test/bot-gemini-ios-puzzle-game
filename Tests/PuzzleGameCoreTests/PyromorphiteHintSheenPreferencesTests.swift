import XCTest
@testable import PuzzleGameCore

final class PyromorphiteHintSheenPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: PyromorphiteHintSheenPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "PyromorphiteHintSheenPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = PyromorphiteHintSheenPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), PyromorphiteHintSheenSettings())

        let custom = PyromorphiteHintSheenSettings(
            isEnabled: true,
            style: .moss,
            durationSeconds: 1.16,
            sheenSpread: 9.2,
            opacity: 0.92,
            minComboCount: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), PyromorphiteHintSheenSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = PyromorphiteHintSheenSettings(
            durationSeconds: .infinity,
            sheenSpread: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, PyromorphiteHintSheenSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.sheenSpread, PyromorphiteHintSheenSettings.minSheenSpread)
        XCTAssertEqual(extreme.sheenSpread.sign, .plus)
        XCTAssertEqual(extreme.opacity, PyromorphiteHintSheenSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, PyromorphiteHintSheenSettings.maxAllowedComboCount)

        let nanValues = PyromorphiteHintSheenSettings(
            durationSeconds: .nan,
            sheenSpread: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, PyromorphiteHintSheenSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.sheenSpread, PyromorphiteHintSheenSettings.defaultSheenSpread)
        XCTAssertEqual(nanValues.opacity, PyromorphiteHintSheenSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, PyromorphiteHintSheenSettings.minAllowedComboCount)
    }

    func testResolvedSheenWhenDisabledOffOrBelowThreshold() {
        let disabled = PyromorphiteHintSheenSettings(isEnabled: false, style: .sheen)
        XCTAssertFalse(disabled.resolvedSheen(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = PyromorphiteHintSheenSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedSheen(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = PyromorphiteHintSheenSettings(isEnabled: true, style: .matte, minComboCount: 4)
        let belowPlan = settings.resolvedSheen(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.sheenSpread.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedSheenAdaptsToReduceMotion() {
        let settings = PyromorphiteHintSheenSettings(
            isEnabled: true,
            style: .moss,
            durationSeconds: 1.2,
            sheenSpread: 8.2,
            opacity: 0.9,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedSheen(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .matte)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.sheenSpread, 8.2)
    }

    func testResolvedSheenHandlesNonFiniteAndNegativeZeroScale() {
        let settings = PyromorphiteHintSheenSettings(
            isEnabled: true,
            style: .sheen,
            durationSeconds: 0.56,
            sheenSpread: 6.2,
            opacity: 0.84,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedSheen(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.sheenSpread, 12.4, accuracy: 0.001)

        let negInfPlan = settings.resolvedSheen(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.sheenSpread, 3.1, accuracy: 0.001)

        let nanPlan = settings.resolvedSheen(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.sheenSpread, 6.2, accuracy: 0.001)

        let negZeroPlan = settings.resolvedSheen(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.sheenSpread, 3.1, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: PyromorphiteHintSheenPreferences.storageKey)
        XCTAssertEqual(preferences.load(), PyromorphiteHintSheenSettings())

        let outOfRange = #"{"isEnabled":true,"style":"sheen","durationSeconds":25,"sheenSpread":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: PyromorphiteHintSheenPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .sheen)
        XCTAssertEqual(loaded.durationSeconds, PyromorphiteHintSheenSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.sheenSpread, PyromorphiteHintSheenSettings.minSheenSpread)
        XCTAssertEqual(loaded.opacity, PyromorphiteHintSheenSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, PyromorphiteHintSheenSettings.minAllowedComboCount)
    }
}
