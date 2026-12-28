import XCTest
@testable import PuzzleGameCore

final class PeridotBonusRingPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: PeridotBonusRingPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "PeridotBonusRingPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = PeridotBonusRingPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), PeridotBonusRingSettings())

        let custom = PeridotBonusRingSettings(
            isEnabled: true,
            style: .pulse,
            durationSeconds: 1.0,
            thicknessPoints: 5.0,
            opacity: 0.94,
            minBonusPoints: 250,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), PeridotBonusRingSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = PeridotBonusRingSettings(
            durationSeconds: .infinity,
            thicknessPoints: -0.0,
            opacity: -.infinity,
            minBonusPoints: 99999
        )
        XCTAssertEqual(extreme.durationSeconds, PeridotBonusRingSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.thicknessPoints, PeridotBonusRingSettings.minThicknessPoints)
        XCTAssertEqual(extreme.thicknessPoints.sign, .plus)
        XCTAssertEqual(extreme.opacity, PeridotBonusRingSettings.minOpacity)
        XCTAssertEqual(extreme.minBonusPoints, PeridotBonusRingSettings.maxAllowedBonusPoints)

        let nanValues = PeridotBonusRingSettings(
            durationSeconds: .nan,
            thicknessPoints: .nan,
            opacity: .nan,
            minBonusPoints: -50
        )
        XCTAssertEqual(nanValues.durationSeconds, PeridotBonusRingSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.thicknessPoints, PeridotBonusRingSettings.defaultThicknessPoints)
        XCTAssertEqual(nanValues.opacity, PeridotBonusRingSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minBonusPoints, PeridotBonusRingSettings.minAllowedBonusPoints)
    }

    func testResolvedRingWhenDisabledOffOrBelowThreshold() {
        let disabled = PeridotBonusRingSettings(isEnabled: false, style: .crown)
        XCTAssertFalse(disabled.resolvedRing(bonusPoints: 300, thicknessScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = PeridotBonusRingSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedRing(bonusPoints: 300, thicknessScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = PeridotBonusRingSettings(isEnabled: true, style: .lime, minBonusPoints: 500)
        let belowPlan = settings.resolvedRing(bonusPoints: 150, thicknessScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
    }

    func testResolvedRingAdaptsToReduceMotion() {
        let settings = PeridotBonusRingSettings(
            isEnabled: true,
            style: .pulse,
            durationSeconds: 0.85,
            thicknessPoints: 4.5,
            opacity: 0.9,
            minBonusPoints: 100,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedRing(bonusPoints: 200, thicknessScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .lime)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.thicknessPoints, 0.0)
    }

    func testResolvedRingHandlesNonFiniteAndNegativeZeroScale() {
        let settings = PeridotBonusRingSettings(
            isEnabled: true,
            style: .crown,
            durationSeconds: 0.62,
            thicknessPoints: 4.0,
            opacity: 0.84,
            minBonusPoints: 100,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedRing(bonusPoints: 150, thicknessScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.thicknessPoints, 8.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedRing(bonusPoints: 150, thicknessScale: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.thicknessPoints, 4.0, accuracy: 0.001)

        let nanPlan = settings.resolvedRing(bonusPoints: 150, thicknessScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.thicknessPoints, 4.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedRing(bonusPoints: 150, thicknessScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.thicknessPoints, 2.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: PeridotBonusRingPreferences.storageKey)
        XCTAssertEqual(preferences.load(), PeridotBonusRingSettings())

        let outOfRange = #"{"isEnabled":true,"style":"crown","durationSeconds":99,"thicknessPoints":-2,"opacity":4,"minBonusPoints":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: PeridotBonusRingPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .crown)
        XCTAssertEqual(loaded.durationSeconds, PeridotBonusRingSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.thicknessPoints, PeridotBonusRingSettings.minThicknessPoints)
        XCTAssertEqual(loaded.opacity, PeridotBonusRingSettings.maxOpacity)
        XCTAssertEqual(loaded.minBonusPoints, PeridotBonusRingSettings.minAllowedBonusPoints)
    }
}
