import XCTest
@testable import PuzzleGameCore

final class DiopsideComboRimPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: DiopsideComboRimPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "DiopsideComboRimPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = DiopsideComboRimPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), DiopsideComboRimSettings())

        let custom = DiopsideComboRimSettings(
            isEnabled: true,
            style: .flare,
            durationSeconds: 0.9,
            borderWidth: 4.5,
            opacity: 0.92,
            minComboDepth: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), DiopsideComboRimSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = DiopsideComboRimSettings(
            durationSeconds: .infinity,
            borderWidth: -0.0,
            opacity: -.infinity,
            minComboDepth: 99
        )
        XCTAssertEqual(extreme.durationSeconds, DiopsideComboRimSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.borderWidth, DiopsideComboRimSettings.minBorderWidth)
        XCTAssertEqual(extreme.borderWidth.sign, .plus)
        XCTAssertEqual(extreme.opacity, DiopsideComboRimSettings.minOpacity)
        XCTAssertEqual(extreme.minComboDepth, DiopsideComboRimSettings.maxAllowedComboDepth)

        let nanValues = DiopsideComboRimSettings(
            durationSeconds: .nan,
            borderWidth: .nan,
            opacity: .nan,
            minComboDepth: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, DiopsideComboRimSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.borderWidth, DiopsideComboRimSettings.defaultBorderWidth)
        XCTAssertEqual(nanValues.opacity, DiopsideComboRimSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboDepth, DiopsideComboRimSettings.minAllowedComboDepth)
    }

    func testResolvedRimWhenDisabledOffOrBelowThreshold() {
        let disabled = DiopsideComboRimSettings(isEnabled: false, style: .crisp)
        XCTAssertFalse(disabled.resolvedRim(comboDepth: 4, widthScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = DiopsideComboRimSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedRim(comboDepth: 4, widthScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = DiopsideComboRimSettings(isEnabled: true, style: .emerald, minComboDepth: 6)
        let belowPlan = settings.resolvedRim(comboDepth: 3, widthScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
    }

    func testResolvedRimAdaptsToReduceMotion() {
        let settings = DiopsideComboRimSettings(
            isEnabled: true,
            style: .flare,
            durationSeconds: 0.75,
            borderWidth: 4.0,
            opacity: 0.85,
            minComboDepth: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedRim(comboDepth: 4, widthScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .emerald)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.borderWidth, 0.0)
    }

    func testResolvedRimHandlesNonFiniteAndNegativeZeroScale() {
        let settings = DiopsideComboRimSettings(
            isEnabled: true,
            style: .crisp,
            durationSeconds: 0.5,
            borderWidth: 4.0,
            opacity: 0.8,
            minComboDepth: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedRim(comboDepth: 3, widthScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.borderWidth, 8.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedRim(comboDepth: 3, widthScale: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.borderWidth, 4.0, accuracy: 0.001)

        let nanPlan = settings.resolvedRim(comboDepth: 3, widthScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.borderWidth, 4.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedRim(comboDepth: 3, widthScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.borderWidth, 2.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: DiopsideComboRimPreferences.storageKey)
        XCTAssertEqual(preferences.load(), DiopsideComboRimSettings())

        let outOfRange = #"{"isEnabled":true,"style":"crisp","durationSeconds":99,"borderWidth":-2,"opacity":4,"minComboDepth":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: DiopsideComboRimPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .crisp)
        XCTAssertEqual(loaded.durationSeconds, DiopsideComboRimSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.borderWidth, DiopsideComboRimSettings.minBorderWidth)
        XCTAssertEqual(loaded.opacity, DiopsideComboRimSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboDepth, DiopsideComboRimSettings.minAllowedComboDepth)
    }
}
