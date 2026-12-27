import XCTest
@testable import PuzzleGameCore

final class KrokoiteComboArcPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: KrokoiteComboArcPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "KrokoiteComboArcPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = KrokoiteComboArcPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), KrokoiteComboArcSettings())

        let custom = KrokoiteComboArcSettings(
            isEnabled: true,
            style: .comet,
            durationSeconds: 0.9,
            thicknessPoints: 7.5,
            opacity: 0.88,
            minComboLength: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), KrokoiteComboArcSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = KrokoiteComboArcSettings(
            durationSeconds: .infinity,
            thicknessPoints: -0.0,
            opacity: -.infinity,
            minComboLength: 99
        )
        XCTAssertEqual(extreme.durationSeconds, KrokoiteComboArcSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.thicknessPoints, KrokoiteComboArcSettings.minThicknessPoints)
        XCTAssertEqual(extreme.thicknessPoints.sign, .plus)
        XCTAssertEqual(extreme.opacity, KrokoiteComboArcSettings.minOpacity)
        XCTAssertEqual(extreme.minComboLength, KrokoiteComboArcSettings.maxAllowedComboLength)

        let nanValues = KrokoiteComboArcSettings(
            durationSeconds: .nan,
            thicknessPoints: .nan,
            opacity: .nan,
            minComboLength: -2
        )
        XCTAssertEqual(nanValues.durationSeconds, KrokoiteComboArcSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.thicknessPoints, KrokoiteComboArcSettings.defaultThicknessPoints)
        XCTAssertEqual(nanValues.opacity, KrokoiteComboArcSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboLength, KrokoiteComboArcSettings.minAllowedComboLength)
    }

    func testResolvedArcWhenDisabledOffOrBelowThreshold() {
        let disabled = KrokoiteComboArcSettings(isEnabled: false, style: .ribbon)
        XCTAssertFalse(disabled.resolvedArc(comboLength: 5, thicknessScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = KrokoiteComboArcSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedArc(comboLength: 5, thicknessScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = KrokoiteComboArcSettings(isEnabled: true, style: .thin, minComboLength: 4)
        let belowPlan = settings.resolvedArc(comboLength: 2, thicknessScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
    }

    func testResolvedArcAdaptsToReduceMotion() {
        let settings = KrokoiteComboArcSettings(
            isEnabled: true,
            style: .comet,
            durationSeconds: 0.85,
            thicknessPoints: 6.0,
            opacity: 0.82,
            minComboLength: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedArc(comboLength: 4, thicknessScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .thin)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.thicknessPoints, 6.0, accuracy: 0.001)
    }

    func testResolvedArcHandlesNonFiniteAndNegativeZeroScale() {
        let settings = KrokoiteComboArcSettings(
            isEnabled: true,
            style: .ribbon,
            durationSeconds: 0.56,
            thicknessPoints: 4.0,
            opacity: 0.78,
            minComboLength: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedArc(comboLength: 4, thicknessScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.thicknessPoints, 8.0, accuracy: 0.001)

        let nanPlan = settings.resolvedArc(comboLength: 4, thicknessScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.thicknessPoints, 4.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedArc(comboLength: 4, thicknessScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.thicknessPoints, 2.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: KrokoiteComboArcPreferences.storageKey)
        XCTAssertEqual(preferences.load(), KrokoiteComboArcSettings())

        let outOfRange = #"{"isEnabled":true,"style":"ribbon","durationSeconds":99,"thicknessPoints":-5,"opacity":4,"minComboLength":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: KrokoiteComboArcPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .ribbon)
        XCTAssertEqual(loaded.durationSeconds, KrokoiteComboArcSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.thicknessPoints, KrokoiteComboArcSettings.minThicknessPoints)
        XCTAssertEqual(loaded.opacity, KrokoiteComboArcSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboLength, KrokoiteComboArcSettings.minAllowedComboLength)
    }
}
