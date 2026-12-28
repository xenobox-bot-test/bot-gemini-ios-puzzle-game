import XCTest
@testable import PuzzleGameCore

final class ThomsoniteBoardRimPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: ThomsoniteBoardRimPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "ThomsoniteBoardRimPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = ThomsoniteBoardRimPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), ThomsoniteBoardRimSettings())

        let custom = ThomsoniteBoardRimSettings(
            isEnabled: true,
            style: .beacon,
            durationSeconds: 1.0,
            rimWidthPoints: 8.0,
            opacity: 0.88,
            minComboCount: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), ThomsoniteBoardRimSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = ThomsoniteBoardRimSettings(
            durationSeconds: .infinity,
            rimWidthPoints: -0.0,
            opacity: -.infinity,
            minComboCount: 99
        )
        XCTAssertEqual(extreme.durationSeconds, ThomsoniteBoardRimSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.rimWidthPoints, ThomsoniteBoardRimSettings.minRimWidthPoints)
        XCTAssertEqual(extreme.rimWidthPoints.sign, .plus)
        XCTAssertEqual(extreme.opacity, ThomsoniteBoardRimSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, ThomsoniteBoardRimSettings.maxAllowedComboCount)

        let nanValues = ThomsoniteBoardRimSettings(
            durationSeconds: .nan,
            rimWidthPoints: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, ThomsoniteBoardRimSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.rimWidthPoints, ThomsoniteBoardRimSettings.defaultRimWidthPoints)
        XCTAssertEqual(nanValues.opacity, ThomsoniteBoardRimSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, ThomsoniteBoardRimSettings.minAllowedComboCount)
    }

    func testResolvedRimWhenDisabledOffOrBelowThreshold() {
        let disabled = ThomsoniteBoardRimSettings(isEnabled: false, style: .glow)
        XCTAssertFalse(disabled.resolvedRim(comboCount: 5, widthScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = ThomsoniteBoardRimSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedRim(comboCount: 5, widthScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = ThomsoniteBoardRimSettings(isEnabled: true, style: .hairline, minComboCount: 6)
        let belowPlan = settings.resolvedRim(comboCount: 3, widthScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
    }

    func testResolvedRimAdaptsToReduceMotion() {
        let settings = ThomsoniteBoardRimSettings(
            isEnabled: true,
            style: .beacon,
            durationSeconds: 0.85,
            rimWidthPoints: 6.0,
            opacity: 0.84,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedRim(comboCount: 4, widthScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .hairline)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.rimWidthPoints, 0.0)
    }

    func testResolvedRimHandlesNonFiniteAndNegativeZeroScale() {
        let settings = ThomsoniteBoardRimSettings(
            isEnabled: true,
            style: .glow,
            durationSeconds: 0.64,
            rimWidthPoints: 4.0,
            opacity: 0.72,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedRim(comboCount: 4, widthScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.rimWidthPoints, 8.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedRim(comboCount: 4, widthScale: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.rimWidthPoints, 4.0, accuracy: 0.001)

        let nanPlan = settings.resolvedRim(comboCount: 4, widthScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.rimWidthPoints, 4.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedRim(comboCount: 4, widthScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.rimWidthPoints, 2.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: ThomsoniteBoardRimPreferences.storageKey)
        XCTAssertEqual(preferences.load(), ThomsoniteBoardRimSettings())

        let outOfRange = #"{"isEnabled":true,"style":"glow","durationSeconds":99,"rimWidthPoints":-10,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: ThomsoniteBoardRimPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .glow)
        XCTAssertEqual(loaded.durationSeconds, ThomsoniteBoardRimSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.rimWidthPoints, ThomsoniteBoardRimSettings.minRimWidthPoints)
        XCTAssertEqual(loaded.opacity, ThomsoniteBoardRimSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, ThomsoniteBoardRimSettings.minAllowedComboCount)
    }
}
