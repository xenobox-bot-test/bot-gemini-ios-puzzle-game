import XCTest
@testable import PuzzleGameCore

final class RhodoniteTileRimPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: RhodoniteTileRimPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "RhodoniteTileRimPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = RhodoniteTileRimPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), RhodoniteTileRimSettings())

        let custom = RhodoniteTileRimSettings(
            isEnabled: true,
            style: .sheen,
            durationSeconds: 0.72,
            widthPoints: 4.5,
            opacity: 0.9,
            minSelectionCount: 2,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), RhodoniteTileRimSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = RhodoniteTileRimSettings(
            durationSeconds: .infinity,
            widthPoints: -0.0,
            opacity: -.infinity,
            minSelectionCount: 99
        )
        XCTAssertEqual(extreme.durationSeconds, RhodoniteTileRimSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.widthPoints, RhodoniteTileRimSettings.minWidthPoints)
        XCTAssertEqual(extreme.widthPoints.sign, .plus)
        XCTAssertEqual(extreme.opacity, RhodoniteTileRimSettings.minOpacity)
        XCTAssertEqual(extreme.minSelectionCount, RhodoniteTileRimSettings.maxAllowedSelectionCount)

        let nanValues = RhodoniteTileRimSettings(
            durationSeconds: .nan,
            widthPoints: .nan,
            opacity: .nan,
            minSelectionCount: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, RhodoniteTileRimSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.widthPoints, RhodoniteTileRimSettings.defaultWidthPoints)
        XCTAssertEqual(nanValues.opacity, RhodoniteTileRimSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minSelectionCount, RhodoniteTileRimSettings.minAllowedSelectionCount)
    }

    func testResolvedRimWhenDisabledOffOrBelowThreshold() {
        let disabled = RhodoniteTileRimSettings(isEnabled: false, style: .bevel)
        XCTAssertFalse(disabled.resolvedRim(selectionCount: 3, widthScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = RhodoniteTileRimSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedRim(selectionCount: 3, widthScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = RhodoniteTileRimSettings(isEnabled: true, style: .rose, minSelectionCount: 5)
        let belowPlan = settings.resolvedRim(selectionCount: 2, widthScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
    }

    func testResolvedRimAdaptsToReduceMotion() {
        let settings = RhodoniteTileRimSettings(
            isEnabled: true,
            style: .sheen,
            durationSeconds: 0.65,
            widthPoints: 3.5,
            opacity: 0.85,
            minSelectionCount: 1,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedRim(selectionCount: 2, widthScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .rose)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.widthPoints, 0.0)
    }

    func testResolvedRimHandlesNonFiniteAndNegativeZeroScale() {
        let settings = RhodoniteTileRimSettings(
            isEnabled: true,
            style: .bevel,
            durationSeconds: 0.4,
            widthPoints: 4.0,
            opacity: 0.78,
            minSelectionCount: 1,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedRim(selectionCount: 2, widthScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.widthPoints, 8.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedRim(selectionCount: 2, widthScale: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.widthPoints, 4.0, accuracy: 0.001)

        let nanPlan = settings.resolvedRim(selectionCount: 2, widthScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.widthPoints, 4.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedRim(selectionCount: 2, widthScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.widthPoints, 2.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: RhodoniteTileRimPreferences.storageKey)
        XCTAssertEqual(preferences.load(), RhodoniteTileRimSettings())

        let outOfRange = #"{"isEnabled":true,"style":"bevel","durationSeconds":99,"widthPoints":-2,"opacity":4,"minSelectionCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: RhodoniteTileRimPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .bevel)
        XCTAssertEqual(loaded.durationSeconds, RhodoniteTileRimSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.widthPoints, RhodoniteTileRimSettings.minWidthPoints)
        XCTAssertEqual(loaded.opacity, RhodoniteTileRimSettings.maxOpacity)
        XCTAssertEqual(loaded.minSelectionCount, RhodoniteTileRimSettings.minAllowedSelectionCount)
    }
}
