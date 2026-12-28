import XCTest
@testable import PuzzleGameCore

final class UlexiteComboGlintPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: UlexiteComboGlintPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "UlexiteComboGlintPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = UlexiteComboGlintPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), UlexiteComboGlintSettings())

        let custom = UlexiteComboGlintSettings(
            isEnabled: true,
            style: .sheen,
            durationSeconds: 0.9,
            streakLengthPoints: 40.0,
            opacity: 0.88,
            minComboCount: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), UlexiteComboGlintSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = UlexiteComboGlintSettings(
            durationSeconds: .infinity,
            streakLengthPoints: -0.0,
            opacity: -.infinity,
            minComboCount: 99
        )
        XCTAssertEqual(extreme.durationSeconds, UlexiteComboGlintSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.streakLengthPoints, UlexiteComboGlintSettings.minStreakLengthPoints)
        XCTAssertEqual(extreme.streakLengthPoints.sign, .plus)
        XCTAssertEqual(extreme.opacity, UlexiteComboGlintSettings.minOpacity)
        XCTAssertEqual(extreme.minComboCount, UlexiteComboGlintSettings.maxAllowedComboCount)

        let nanValues = UlexiteComboGlintSettings(
            durationSeconds: .nan,
            streakLengthPoints: .nan,
            opacity: .nan,
            minComboCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, UlexiteComboGlintSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.streakLengthPoints, UlexiteComboGlintSettings.defaultStreakLengthPoints)
        XCTAssertEqual(nanValues.opacity, UlexiteComboGlintSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboCount, UlexiteComboGlintSettings.minAllowedComboCount)
    }

    func testResolvedGlintWhenDisabledOffOrBelowThreshold() {
        let disabled = UlexiteComboGlintSettings(isEnabled: false, style: .fiber)
        XCTAssertFalse(disabled.resolvedGlint(comboCount: 5, lengthScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = UlexiteComboGlintSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedGlint(comboCount: 5, lengthScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = UlexiteComboGlintSettings(isEnabled: true, style: .soft, minComboCount: 6)
        let belowPlan = settings.resolvedGlint(comboCount: 3, lengthScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
    }

    func testResolvedGlintAdaptsToReduceMotion() {
        let settings = UlexiteComboGlintSettings(
            isEnabled: true,
            style: .sheen,
            durationSeconds: 0.72,
            streakLengthPoints: 32.0,
            opacity: 0.84,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedGlint(comboCount: 4, lengthScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .soft)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.streakLengthPoints, 0.0)
    }

    func testResolvedGlintHandlesNonFiniteAndNegativeZeroScale() {
        let settings = UlexiteComboGlintSettings(
            isEnabled: true,
            style: .fiber,
            durationSeconds: 0.5,
            streakLengthPoints: 24.0,
            opacity: 0.74,
            minComboCount: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedGlint(comboCount: 4, lengthScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.streakLengthPoints, 48.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedGlint(comboCount: 4, lengthScale: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.streakLengthPoints, 24.0, accuracy: 0.001)

        let nanPlan = settings.resolvedGlint(comboCount: 4, lengthScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.streakLengthPoints, 24.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedGlint(comboCount: 4, lengthScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.streakLengthPoints, 12.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: UlexiteComboGlintPreferences.storageKey)
        XCTAssertEqual(preferences.load(), UlexiteComboGlintSettings())

        let outOfRange = #"{"isEnabled":true,"style":"fiber","durationSeconds":99,"streakLengthPoints":-10,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: UlexiteComboGlintPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .fiber)
        XCTAssertEqual(loaded.durationSeconds, UlexiteComboGlintSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.streakLengthPoints, UlexiteComboGlintSettings.minStreakLengthPoints)
        XCTAssertEqual(loaded.opacity, UlexiteComboGlintSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboCount, UlexiteComboGlintSettings.minAllowedComboCount)
    }
}
