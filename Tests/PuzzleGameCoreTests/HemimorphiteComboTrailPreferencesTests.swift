import XCTest
@testable import PuzzleGameCore

final class HemimorphiteComboTrailPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: HemimorphiteComboTrailPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "HemimorphiteComboTrailPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = HemimorphiteComboTrailPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), HemimorphiteComboTrailSettings())

        let custom = HemimorphiteComboTrailSettings(
            isEnabled: true,
            style: .comet,
            durationSeconds: 1.2,
            widthPoints: 9.0,
            opacity: 0.85,
            minComboLength: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), HemimorphiteComboTrailSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = HemimorphiteComboTrailSettings(
            durationSeconds: .infinity,
            widthPoints: -0.0,
            opacity: -.infinity,
            minComboLength: 99
        )
        XCTAssertEqual(extreme.durationSeconds, HemimorphiteComboTrailSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.widthPoints, HemimorphiteComboTrailSettings.minWidthPoints)
        XCTAssertEqual(extreme.widthPoints.sign, .plus)
        XCTAssertEqual(extreme.opacity, HemimorphiteComboTrailSettings.minOpacity)
        XCTAssertEqual(extreme.minComboLength, HemimorphiteComboTrailSettings.maxAllowedComboLength)

        let nanValues = HemimorphiteComboTrailSettings(
            durationSeconds: .nan,
            widthPoints: .nan,
            opacity: .nan,
            minComboLength: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, HemimorphiteComboTrailSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.widthPoints, HemimorphiteComboTrailSettings.defaultWidthPoints)
        XCTAssertEqual(nanValues.opacity, HemimorphiteComboTrailSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minComboLength, HemimorphiteComboTrailSettings.minAllowedComboLength)
    }

    func testResolvedTrailWhenDisabledOffOrBelowThreshold() {
        let disabled = HemimorphiteComboTrailSettings(isEnabled: false, style: .ribbon)
        XCTAssertFalse(disabled.resolvedTrail(comboLength: 5, durationScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = HemimorphiteComboTrailSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedTrail(comboLength: 5, durationScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = HemimorphiteComboTrailSettings(isEnabled: true, style: .wisp, minComboLength: 4)
        let belowPlan = settings.resolvedTrail(comboLength: 2, durationScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
    }

    func testResolvedTrailAdaptsToReduceMotion() {
        let settings = HemimorphiteComboTrailSettings(
            isEnabled: true,
            style: .comet,
            durationSeconds: 0.9,
            widthPoints: 7.0,
            opacity: 0.8,
            minComboLength: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedTrail(comboLength: 4, durationScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .wisp)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.widthPoints, 7.0, accuracy: 0.001)
    }

    func testResolvedTrailHandlesNonFiniteAndNegativeZeroScale() {
        let settings = HemimorphiteComboTrailSettings(
            isEnabled: true,
            style: .ribbon,
            durationSeconds: 0.8,
            widthPoints: 6.0,
            opacity: 0.78,
            minComboLength: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedTrail(comboLength: 4, durationScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.durationSeconds, 1.6, accuracy: 0.001)

        let nanPlan = settings.resolvedTrail(comboLength: 4, durationScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.durationSeconds, 0.8, accuracy: 0.001)

        let negZeroPlan = settings.resolvedTrail(comboLength: 4, durationScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.durationSeconds, 0.4, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: HemimorphiteComboTrailPreferences.storageKey)
        XCTAssertEqual(preferences.load(), HemimorphiteComboTrailSettings())

        let outOfRange = #"{"isEnabled":true,"style":"comet","durationSeconds":99,"widthPoints":-5,"opacity":4,"minComboLength":-2,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: HemimorphiteComboTrailPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .comet)
        XCTAssertEqual(loaded.durationSeconds, HemimorphiteComboTrailSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.widthPoints, HemimorphiteComboTrailSettings.minWidthPoints)
        XCTAssertEqual(loaded.opacity, HemimorphiteComboTrailSettings.maxOpacity)
        XCTAssertEqual(loaded.minComboLength, HemimorphiteComboTrailSettings.minAllowedComboLength)
    }
}
