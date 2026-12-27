import XCTest
@testable import PuzzleGameCore

final class AventurineHintTrailPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: AventurineHintTrailPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "AventurineHintTrailPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = AventurineHintTrailPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), AventurineHintTrailSettings())

        let custom = AventurineHintTrailSettings(
            isEnabled: true,
            style: .beam,
            displaySeconds: 2.2,
            thicknessPoints: 8.5,
            opacity: 0.78,
            idleTriggerSeconds: 15,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), AventurineHintTrailSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = AventurineHintTrailSettings(
            displaySeconds: .infinity,
            thicknessPoints: -0.0,
            opacity: -.infinity,
            idleTriggerSeconds: 999
        )
        XCTAssertEqual(extreme.displaySeconds, AventurineHintTrailSettings.maxDisplaySeconds)
        XCTAssertEqual(extreme.thicknessPoints, AventurineHintTrailSettings.minThicknessPoints)
        XCTAssertEqual(extreme.thicknessPoints.sign, .plus)
        XCTAssertEqual(extreme.opacity, AventurineHintTrailSettings.minOpacity)
        XCTAssertEqual(extreme.idleTriggerSeconds, AventurineHintTrailSettings.maxAllowedIdleTriggerSeconds)

        let nanValues = AventurineHintTrailSettings(
            displaySeconds: .nan,
            thicknessPoints: .nan,
            opacity: .nan,
            idleTriggerSeconds: -2
        )
        XCTAssertEqual(nanValues.displaySeconds, AventurineHintTrailSettings.defaultDisplaySeconds)
        XCTAssertEqual(nanValues.thicknessPoints, AventurineHintTrailSettings.defaultThicknessPoints)
        XCTAssertEqual(nanValues.opacity, AventurineHintTrailSettings.defaultOpacity)
        XCTAssertEqual(nanValues.idleTriggerSeconds, AventurineHintTrailSettings.minAllowedIdleTriggerSeconds)
    }

    func testResolvedTrailWhenDisabledOffOrBelowThreshold() {
        let disabled = AventurineHintTrailSettings(isEnabled: false, style: .ribbon)
        XCTAssertFalse(disabled.resolvedTrail(idleSeconds: 20, durationScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = AventurineHintTrailSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedTrail(idleSeconds: 20, durationScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = AventurineHintTrailSettings(isEnabled: true, style: .dotted, idleTriggerSeconds: 10)
        let belowPlan = settings.resolvedTrail(idleSeconds: 6, durationScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.displaySeconds.sign, .plus)
    }

    func testResolvedTrailAdaptsToReduceMotion() {
        let settings = AventurineHintTrailSettings(
            isEnabled: true,
            style: .beam,
            displaySeconds: 2.0,
            thicknessPoints: 6.0,
            opacity: 0.9,
            idleTriggerSeconds: 5,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedTrail(idleSeconds: 10, durationScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .dotted)
        XCTAssertEqual(plan.displaySeconds, 0.0)
        XCTAssertEqual(plan.thicknessPoints, 6.0, accuracy: 0.001)
    }

    func testResolvedTrailHandlesNonFiniteAndNegativeZeroScale() {
        let settings = AventurineHintTrailSettings(
            isEnabled: true,
            style: .ribbon,
            displaySeconds: 1.6,
            thicknessPoints: 5.0,
            opacity: 0.88,
            idleTriggerSeconds: 5,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedTrail(idleSeconds: 10, durationScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.displaySeconds, 3.2, accuracy: 0.001)

        let nanPlan = settings.resolvedTrail(idleSeconds: 10, durationScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.displaySeconds, 1.6, accuracy: 0.001)

        let negZeroPlan = settings.resolvedTrail(idleSeconds: 10, durationScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.displaySeconds, 0.8, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: AventurineHintTrailPreferences.storageKey)
        XCTAssertEqual(preferences.load(), AventurineHintTrailSettings())

        let outOfRange = #"{"isEnabled":true,"style":"beam","displaySeconds":99,"thicknessPoints":-5,"opacity":3,"idleTriggerSeconds":-10,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: AventurineHintTrailPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .beam)
        XCTAssertEqual(loaded.displaySeconds, AventurineHintTrailSettings.maxDisplaySeconds)
        XCTAssertEqual(loaded.thicknessPoints, AventurineHintTrailSettings.minThicknessPoints)
        XCTAssertEqual(loaded.opacity, AventurineHintTrailSettings.maxOpacity)
        XCTAssertEqual(loaded.idleTriggerSeconds, AventurineHintTrailSettings.minAllowedIdleTriggerSeconds)
    }
}
