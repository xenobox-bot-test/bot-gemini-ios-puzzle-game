import XCTest
@testable import PuzzleGameCore

final class SardonyxTurnTickPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: SardonyxTurnTickPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "SardonyxTurnTickPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = SardonyxTurnTickPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), SardonyxTurnTickSettings())

        let custom = SardonyxTurnTickSettings(
            isEnabled: true,
            style: .dot,
            tickDurationSeconds: 0.4,
            sizePoints: 12.0,
            opacity: 0.75,
            warningThresholdSeconds: 10,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), SardonyxTurnTickSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = SardonyxTurnTickSettings(
            tickDurationSeconds: .infinity,
            sizePoints: -0.0,
            opacity: -.infinity,
            warningThresholdSeconds: 999
        )
        XCTAssertEqual(extreme.tickDurationSeconds, SardonyxTurnTickSettings.maxTickDurationSeconds)
        XCTAssertEqual(extreme.sizePoints, SardonyxTurnTickSettings.minSizePoints)
        XCTAssertEqual(extreme.sizePoints.sign, .plus)
        XCTAssertEqual(extreme.opacity, SardonyxTurnTickSettings.minOpacity)
        XCTAssertEqual(extreme.warningThresholdSeconds, SardonyxTurnTickSettings.maxAllowedWarningThresholdSeconds)

        let nanValues = SardonyxTurnTickSettings(
            tickDurationSeconds: .nan,
            sizePoints: .nan,
            opacity: .nan,
            warningThresholdSeconds: -5
        )
        XCTAssertEqual(nanValues.tickDurationSeconds, SardonyxTurnTickSettings.defaultTickDurationSeconds)
        XCTAssertEqual(nanValues.sizePoints, SardonyxTurnTickSettings.defaultSizePoints)
        XCTAssertEqual(nanValues.opacity, SardonyxTurnTickSettings.defaultOpacity)
        XCTAssertEqual(nanValues.warningThresholdSeconds, SardonyxTurnTickSettings.minAllowedWarningThresholdSeconds)
    }

    func testResolvedTickWhenDisabledOffOrOutsideThreshold() {
        let disabled = SardonyxTurnTickSettings(isEnabled: false, style: .pulse)
        XCTAssertFalse(disabled.resolvedTick(remainingSeconds: 3, urgencyScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = SardonyxTurnTickSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedTick(remainingSeconds: 3, urgencyScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = SardonyxTurnTickSettings(isEnabled: true, style: .bar, warningThresholdSeconds: 5)
        let abovePlan = settings.resolvedTick(remainingSeconds: 8, urgencyScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(abovePlan.isVisible)
        XCTAssertEqual(abovePlan.tickDurationSeconds.sign, .plus)

        let zeroPlan = settings.resolvedTick(remainingSeconds: 0, urgencyScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(zeroPlan.isVisible)
    }

    func testResolvedTickAdaptsToReduceMotion() {
        let settings = SardonyxTurnTickSettings(
            isEnabled: true,
            style: .pulse,
            tickDurationSeconds: 0.3,
            sizePoints: 10.0,
            opacity: 0.9,
            warningThresholdSeconds: 5,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedTick(remainingSeconds: 3, urgencyScale: 1.0, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .bar)
        XCTAssertEqual(plan.tickDurationSeconds, 0.0)
        XCTAssertEqual(plan.sizePoints, 10.0, accuracy: 0.001)
    }

    func testResolvedTickHandlesNonFiniteAndNegativeZeroScale() {
        let settings = SardonyxTurnTickSettings(
            isEnabled: true,
            style: .dot,
            tickDurationSeconds: 0.3,
            sizePoints: 8.0,
            opacity: 0.85,
            warningThresholdSeconds: 5,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedTick(remainingSeconds: 3, urgencyScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.tickDurationSeconds, 0.6, accuracy: 0.001)

        let nanPlan = settings.resolvedTick(remainingSeconds: 3, urgencyScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.tickDurationSeconds, 0.3, accuracy: 0.001)

        let negZeroPlan = settings.resolvedTick(remainingSeconds: 3, urgencyScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.tickDurationSeconds, 0.15, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: SardonyxTurnTickPreferences.storageKey)
        XCTAssertEqual(preferences.load(), SardonyxTurnTickSettings())

        let outOfRange = #"{"isEnabled":true,"style":"dot","tickDurationSeconds":99,"sizePoints":-10,"opacity":4,"warningThresholdSeconds":-12,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: SardonyxTurnTickPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .dot)
        XCTAssertEqual(loaded.tickDurationSeconds, SardonyxTurnTickSettings.maxTickDurationSeconds)
        XCTAssertEqual(loaded.sizePoints, SardonyxTurnTickSettings.minSizePoints)
        XCTAssertEqual(loaded.opacity, SardonyxTurnTickSettings.maxOpacity)
        XCTAssertEqual(loaded.warningThresholdSeconds, SardonyxTurnTickSettings.minAllowedWarningThresholdSeconds)
    }
}
