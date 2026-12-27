import XCTest
@testable import PuzzleGameCore

final class PhenakiteMatchBeamPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: PhenakiteMatchBeamPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "PhenakiteMatchBeamPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = PhenakiteMatchBeamPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), PhenakiteMatchBeamSettings())

        let custom = PhenakiteMatchBeamSettings(
            isEnabled: true,
            style: .laser,
            durationSeconds: 0.75,
            widthPoints: 10.0,
            opacity: 0.92,
            minMatchCount: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), PhenakiteMatchBeamSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = PhenakiteMatchBeamSettings(
            durationSeconds: .infinity,
            widthPoints: -0.0,
            opacity: -.infinity,
            minMatchCount: 50
        )
        XCTAssertEqual(extreme.durationSeconds, PhenakiteMatchBeamSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.widthPoints, PhenakiteMatchBeamSettings.minWidthPoints)
        XCTAssertEqual(extreme.widthPoints.sign, .plus)
        XCTAssertEqual(extreme.opacity, PhenakiteMatchBeamSettings.minOpacity)
        XCTAssertEqual(extreme.minMatchCount, PhenakiteMatchBeamSettings.maxAllowedMatchCount)

        let nanValues = PhenakiteMatchBeamSettings(
            durationSeconds: .nan,
            widthPoints: .nan,
            opacity: .nan,
            minMatchCount: 0
        )
        XCTAssertEqual(nanValues.durationSeconds, PhenakiteMatchBeamSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.widthPoints, PhenakiteMatchBeamSettings.defaultWidthPoints)
        XCTAssertEqual(nanValues.opacity, PhenakiteMatchBeamSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minMatchCount, PhenakiteMatchBeamSettings.minAllowedMatchCount)
    }

    func testResolvedBeamWhenDisabledOffOrBelowThreshold() {
        let disabled = PhenakiteMatchBeamSettings(isEnabled: false, style: .ribbon)
        XCTAssertFalse(disabled.resolvedBeam(matchCount: 5, durationScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = PhenakiteMatchBeamSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedBeam(matchCount: 5, durationScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = PhenakiteMatchBeamSettings(isEnabled: true, style: .line, minMatchCount: 4)
        let belowPlan = settings.resolvedBeam(matchCount: 3, durationScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
    }

    func testResolvedBeamAdaptsToReduceMotion() {
        let settings = PhenakiteMatchBeamSettings(
            isEnabled: true,
            style: .laser,
            durationSeconds: 0.6,
            widthPoints: 8.0,
            opacity: 0.9,
            minMatchCount: 3,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedBeam(matchCount: 4, durationScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .line)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.widthPoints, 8.0, accuracy: 0.001)
    }

    func testResolvedBeamHandlesNonFiniteAndNegativeZeroScale() {
        let settings = PhenakiteMatchBeamSettings(
            isEnabled: true,
            style: .ribbon,
            durationSeconds: 0.5,
            widthPoints: 6.0,
            opacity: 0.85,
            minMatchCount: 3,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedBeam(matchCount: 4, durationScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.durationSeconds, 1.0, accuracy: 0.001)

        let nanPlan = settings.resolvedBeam(matchCount: 4, durationScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.durationSeconds, 0.5, accuracy: 0.001)

        let negZeroPlan = settings.resolvedBeam(matchCount: 4, durationScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.durationSeconds, 0.25, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: PhenakiteMatchBeamPreferences.storageKey)
        XCTAssertEqual(preferences.load(), PhenakiteMatchBeamSettings())

        let outOfRange = #"{"isEnabled":true,"style":"laser","durationSeconds":99,"widthPoints":-5,"opacity":4,"minMatchCount":-2,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: PhenakiteMatchBeamPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .laser)
        XCTAssertEqual(loaded.durationSeconds, PhenakiteMatchBeamSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.widthPoints, PhenakiteMatchBeamSettings.minWidthPoints)
        XCTAssertEqual(loaded.opacity, PhenakiteMatchBeamSettings.maxOpacity)
        XCTAssertEqual(loaded.minMatchCount, PhenakiteMatchBeamSettings.minAllowedMatchCount)
    }
}
