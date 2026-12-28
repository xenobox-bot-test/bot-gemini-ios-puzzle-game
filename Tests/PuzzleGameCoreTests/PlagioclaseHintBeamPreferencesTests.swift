import XCTest
@testable import PuzzleGameCore

final class PlagioclaseHintBeamPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: PlagioclaseHintBeamPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "PlagioclaseHintBeamPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = PlagioclaseHintBeamPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), PlagioclaseHintBeamSettings())

        let custom = PlagioclaseHintBeamSettings(
            isEnabled: true,
            style: .sweep,
            durationSeconds: 1.5,
            beamWidth: 10.0,
            opacity: 0.85,
            minIdleSeconds: 12,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), PlagioclaseHintBeamSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = PlagioclaseHintBeamSettings(
            durationSeconds: .infinity,
            beamWidth: -0.0,
            opacity: -.infinity,
            minIdleSeconds: 999
        )
        XCTAssertEqual(extreme.durationSeconds, PlagioclaseHintBeamSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.beamWidth, PlagioclaseHintBeamSettings.minBeamWidth)
        XCTAssertEqual(extreme.beamWidth.sign, .plus)
        XCTAssertEqual(extreme.opacity, PlagioclaseHintBeamSettings.minOpacity)
        XCTAssertEqual(extreme.minIdleSeconds, PlagioclaseHintBeamSettings.maxAllowedIdleSeconds)

        let nanValues = PlagioclaseHintBeamSettings(
            durationSeconds: .nan,
            beamWidth: .nan,
            opacity: .nan,
            minIdleSeconds: -5
        )
        XCTAssertEqual(nanValues.durationSeconds, PlagioclaseHintBeamSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.beamWidth, PlagioclaseHintBeamSettings.defaultBeamWidth)
        XCTAssertEqual(nanValues.opacity, PlagioclaseHintBeamSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minIdleSeconds, PlagioclaseHintBeamSettings.minAllowedIdleSeconds)
    }

    func testResolvedBeamWhenDisabledOffOrBelowThreshold() {
        let disabled = PlagioclaseHintBeamSettings(isEnabled: false, style: .beam)
        XCTAssertFalse(disabled.resolvedBeam(idleSeconds: 10, widthScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = PlagioclaseHintBeamSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedBeam(idleSeconds: 10, widthScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = PlagioclaseHintBeamSettings(isEnabled: true, style: .soft, minIdleSeconds: 8)
        let belowPlan = settings.resolvedBeam(idleSeconds: 3, widthScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.beamWidth.sign, .plus)
    }

    func testResolvedBeamAdaptsToReduceMotion() {
        let settings = PlagioclaseHintBeamSettings(
            isEnabled: true,
            style: .sweep,
            durationSeconds: 1.8,
            beamWidth: 8.0,
            opacity: 0.8,
            minIdleSeconds: 2,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedBeam(idleSeconds: 6, widthScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .soft)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.beamWidth, 8.0, accuracy: 0.001)
    }

    func testResolvedBeamHandlesNonFiniteAndNegativeZeroScale() {
        let settings = PlagioclaseHintBeamSettings(
            isEnabled: true,
            style: .beam,
            durationSeconds: 0.9,
            beamWidth: 8.0,
            opacity: 0.75,
            minIdleSeconds: 2,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedBeam(idleSeconds: 5, widthScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.beamWidth, 16.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedBeam(idleSeconds: 5, widthScale: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.beamWidth, 4.0, accuracy: 0.001)

        let nanPlan = settings.resolvedBeam(idleSeconds: 5, widthScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.beamWidth, 8.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedBeam(idleSeconds: 5, widthScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.beamWidth, 4.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("broken-json".utf8), forKey: PlagioclaseHintBeamPreferences.storageKey)
        XCTAssertEqual(preferences.load(), PlagioclaseHintBeamSettings())

        let outOfRange = #"{"isEnabled":true,"style":"beam","durationSeconds":90,"beamWidth":-4,"opacity":3,"minIdleSeconds":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: PlagioclaseHintBeamPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .beam)
        XCTAssertEqual(loaded.durationSeconds, PlagioclaseHintBeamSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.beamWidth, PlagioclaseHintBeamSettings.minBeamWidth)
        XCTAssertEqual(loaded.opacity, PlagioclaseHintBeamSettings.maxOpacity)
        XCTAssertEqual(loaded.minIdleSeconds, PlagioclaseHintBeamSettings.minAllowedIdleSeconds)
    }
}
