import XCTest
@testable import PuzzleGameCore

final class PearceiteTileSheenPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: PearceiteTileSheenPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "PearceiteTileSheenPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = PearceiteTileSheenPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), PearceiteTileSheenSettings())

        let custom = PearceiteTileSheenSettings(
            isEnabled: true,
            style: .prism,
            durationSeconds: 1.35,
            sheenSpread: 9.5,
            opacity: 0.9,
            minComboCount: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), PearceiteTileSheenSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = PearceiteTileSheenSettings(
            durationSeconds: .infinity,
            sheenSpread: -0.0,
            opacity: -.infinity,
            minComboCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, PearceiteTileSheenSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.sheenSpread, PearceiteTileSheenSettings.minSheenSpread)
        XCTAssertEqual(extreme.sheenSpread.sign, .plus)
        XCTAssertEqual(extreme.opacity, PearceiteTileSheenSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, PearceiteTileSheenSettings.maxAllowedComboCount)

        let nanValues = PearceiteTileSheenSettings(
            durationSeconds: .nan,
            sheenSpread: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, PearceiteTileSheenSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.sheenSpread, PearceiteTileSheenSettings.defaultSheenSpread)
        XCTAssertEqual(nanValues.opacity, PearceiteTileSheenSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, PearceiteTileSheenSettings.minAllowedComboCount)
    }

    func testResolvedSheenWhenDisabledOffOrBelowThreshold() {
        let disabled = PearceiteTileSheenSettings(isEnabled: false, style: .gloss)
        XCTAssertFalse(disabled.resolvedSheen(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = PearceiteTileSheenSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedSheen(comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = PearceiteTileSheenSettings(isEnabled: true, style: .satin, minComboCount: 4)
        let belowPlan = settings.resolvedSheen(comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.sheenSpread.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedSheenAdaptsToReduceMotion() {
        let settings = PearceiteTileSheenSettings(
            isEnabled: true,
            style: .prism,
            durationSeconds: 1.2,
            sheenSpread: 8.0,
            opacity: 0.85,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedSheen(comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .satin)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.sheenSpread, 8.0)
    }

    func testResolvedSheenHandlesNonFiniteAndNegativeZeroScale() {
        let settings = PearceiteTileSheenSettings(
            isEnabled: true,
            style: .gloss,
            durationSeconds: 0.72,
            sheenSpread: 8.0,
            opacity: 0.8,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedSheen(comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.sheenSpread, 16.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedSheen(comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.sheenSpread, 4.0, accuracy: 0.001)

        let nanPlan = settings.resolvedSheen(comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.sheenSpread, 8.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedSheen(comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.sheenSpread, 4.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: PearceiteTileSheenPreferences.storageKey)
        XCTAssertEqual(preferences.load(), PearceiteTileSheenSettings())

        let outOfRange = #"{"isEnabled":true,"style":"gloss","durationSeconds":25,"sheenSpread":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: PearceiteTileSheenPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .gloss)
        XCTAssertEqual(loaded.durationSeconds, PearceiteTileSheenSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.sheenSpread, PearceiteTileSheenSettings.minSheenSpread)
        XCTAssertEqual(loaded.opacity, PearceiteTileSheenSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, PearceiteTileSheenSettings.minAllowedComboCount)
    }
}
