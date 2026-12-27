import XCTest
@testable import PuzzleGameCore

final class LapisUndoTrailPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: LapisUndoTrailPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "LapisUndoTrailPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = LapisUndoTrailPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsAndPersistenceRoundTrip() {
        let initial = preferences.load()
        XCTAssertEqual(initial, LapisUndoTrailSettings())

        let custom = LapisUndoTrailSettings(
            isEnabled: true,
            style: .ghost,
            durationMs: 320.0,
            opacity: 0.8,
            arcHeightPoints: 24.0,
            ghostCount: 5,
            respectsReduceMotion: false,
            dimDestinationTile: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), LapisUndoTrailSettings())
    }

    func testClampingGuardsNonFiniteAndNegativeZero() {
        let settings = LapisUndoTrailSettings(
            isEnabled: true,
            style: .ribbon,
            durationMs: .infinity,
            opacity: -.infinity,
            arcHeightPoints: -0.0,
            ghostCount: 99
        )
        XCTAssertEqual(settings.durationMs, LapisUndoTrailSettings.maxDurationMs)
        XCTAssertEqual(settings.opacity, LapisUndoTrailSettings.minOpacity)
        XCTAssertEqual(settings.arcHeightPoints, 0.0)
        XCTAssertEqual(settings.arcHeightPoints.sign, .plus)
        XCTAssertEqual(settings.ghostCount, LapisUndoTrailSettings.maxGhostCount)

        let nanSettings = LapisUndoTrailSettings(
            durationMs: .nan,
            opacity: .nan,
            arcHeightPoints: .nan,
            ghostCount: -5
        )
        XCTAssertEqual(nanSettings.durationMs, LapisUndoTrailSettings.defaultDurationMs)
        XCTAssertEqual(nanSettings.opacity, LapisUndoTrailSettings.defaultOpacity)
        XCTAssertEqual(nanSettings.arcHeightPoints, LapisUndoTrailSettings.defaultArcHeightPoints)
        XCTAssertEqual(nanSettings.ghostCount, LapisUndoTrailSettings.minGhostCount)
    }

    func testEffectivePlanWhenDisabledOrZeroDistance() {
        let disabled = LapisUndoTrailSettings(isEnabled: false, style: .ribbon)
        let disabledPlan = disabled.effectivePlan(distanceTiles: 2.0, isReduceMotionEnabled: false)
        XCTAssertFalse(disabledPlan.isVisible)
        XCTAssertEqual(disabledPlan.style, .off)

        let enabled = LapisUndoTrailSettings(isEnabled: true, style: .ribbon)
        let zeroPlan = enabled.effectivePlan(distanceTiles: -0.0, isReduceMotionEnabled: false)
        XCTAssertFalse(zeroPlan.isVisible)
        XCTAssertEqual(zeroPlan.durationMs, 0.0)
        XCTAssertEqual(zeroPlan.durationMs.sign, .plus)

        let nanDistancePlan = enabled.effectivePlan(distanceTiles: .nan, isReduceMotionEnabled: false)
        XCTAssertFalse(nanDistancePlan.isVisible)
    }

    func testEffectivePlanRespectsReduceMotion() {
        let settings = LapisUndoTrailSettings(
            isEnabled: true,
            style: .ribbon,
            durationMs: 420.0,
            opacity: 0.9,
            arcHeightPoints: 30.0,
            ghostCount: 4,
            respectsReduceMotion: true,
            dimDestinationTile: true
        )
        let plan = settings.effectivePlan(distanceTiles: 3.0, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .ghost)
        XCTAssertEqual(plan.durationMs, 160.0)
        XCTAssertEqual(plan.opacity, 0.45)
        XCTAssertEqual(plan.arcHeightPoints, 0.0)
        XCTAssertEqual(plan.ghostCount, 1)
        XCTAssertFalse(plan.dimDestinationTile)
    }

    func testEffectivePlanScalesWithInfiniteAndFiniteDistance() {
        let settings = LapisUndoTrailSettings(
            isEnabled: true,
            style: .ribbon,
            durationMs: 240.0,
            opacity: 0.65,
            arcHeightPoints: 20.0,
            ghostCount: 3,
            respectsReduceMotion: false,
            dimDestinationTile: true
        )
        let finitePlan = settings.effectivePlan(distanceTiles: 2.0, isReduceMotionEnabled: false)
        XCTAssertTrue(finitePlan.isVisible)
        XCTAssertEqual(finitePlan.durationMs, 280.0)
        XCTAssertEqual(finitePlan.arcHeightPoints, 23.2, accuracy: 0.001)

        let infinitePlan = settings.effectivePlan(distanceTiles: .infinity, isReduceMotionEnabled: false)
        XCTAssertTrue(infinitePlan.isVisible)
        XCTAssertEqual(infinitePlan.durationMs, 400.0)
        XCTAssertEqual(infinitePlan.arcHeightPoints, 32.0, accuracy: 0.001)
    }
}
