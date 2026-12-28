import XCTest
@testable import PuzzleGameCore

final class VlasoviteBoardBloomPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: VlasoviteBoardBloomPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "VlasoviteBoardBloomPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = VlasoviteBoardBloomPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), VlasoviteBoardBloomSettings())

        let custom = VlasoviteBoardBloomSettings(
            isEnabled: true,
            style: .flare,
            durationSeconds: 1.4,
            bloomSpread: 34.0,
            opacity: 0.9,
            minScoreDelta: 120,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), VlasoviteBoardBloomSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = VlasoviteBoardBloomSettings(
            durationSeconds: .infinity,
            bloomSpread: -0.0,
            opacity: -.infinity,
            minScoreDelta: 99999
        )
        XCTAssertEqual(extreme.durationSeconds, VlasoviteBoardBloomSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.bloomSpread, VlasoviteBoardBloomSettings.minBloomSpread)
        XCTAssertEqual(extreme.bloomSpread.sign, .plus)
        XCTAssertEqual(extreme.opacity, VlasoviteBoardBloomSettings.minOpacity)
        XCTAssertEqual(extreme.minScoreDelta, VlasoviteBoardBloomSettings.maxAllowedScoreDelta)

        let nanValues = VlasoviteBoardBloomSettings(
            durationSeconds: .nan,
            bloomSpread: .nan,
            opacity: .nan,
            minScoreDelta: -5
        )
        XCTAssertEqual(nanValues.durationSeconds, VlasoviteBoardBloomSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.bloomSpread, VlasoviteBoardBloomSettings.defaultBloomSpread)
        XCTAssertEqual(nanValues.opacity, VlasoviteBoardBloomSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minScoreDelta, VlasoviteBoardBloomSettings.minAllowedScoreDelta)
    }

    func testResolvedBloomWhenDisabledOffOrBelowThreshold() {
        let disabled = VlasoviteBoardBloomSettings(isEnabled: false, style: .glow)
        XCTAssertFalse(disabled.resolvedBloom(scoreDelta: 200, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = VlasoviteBoardBloomSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedBloom(scoreDelta: 200, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = VlasoviteBoardBloomSettings(isEnabled: true, style: .soft, minScoreDelta: 100)
        let belowPlan = settings.resolvedBloom(scoreDelta: 40, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(belowPlan.bloomSpread.sign, .plus)
        XCTAssertEqual(belowPlan.opacity.sign, .plus)
    }

    func testResolvedBloomAdaptsToReduceMotion() {
        let settings = VlasoviteBoardBloomSettings(
            isEnabled: true,
            style: .flare,
            durationSeconds: 1.5,
            bloomSpread: 26.0,
            opacity: 0.85,
            minScoreDelta: 20,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedBloom(scoreDelta: 150, scaleMultiplier: 1.8, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .soft)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.bloomSpread, 26.0)
    }

    func testResolvedBloomHandlesNonFiniteAndNegativeZeroScale() {
        let settings = VlasoviteBoardBloomSettings(
            isEnabled: true,
            style: .glow,
            durationSeconds: 0.68,
            bloomSpread: 20.0,
            opacity: 0.66,
            minScoreDelta: 20,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedBloom(scoreDelta: 100, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.bloomSpread, 40.0, accuracy: 0.001)

        let negInfPlan = settings.resolvedBloom(scoreDelta: 100, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(negInfPlan.bloomSpread, 10.0, accuracy: 0.001)

        let nanPlan = settings.resolvedBloom(scoreDelta: 100, scaleMultiplier: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.bloomSpread, 20.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedBloom(scoreDelta: 100, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.bloomSpread, 10.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("corrupt".utf8), forKey: VlasoviteBoardBloomPreferences.storageKey)
        XCTAssertEqual(preferences.load(), VlasoviteBoardBloomSettings())

        let outOfRange = #"{"isEnabled":true,"style":"glow","durationSeconds":25,"bloomSpread":0.5,"opacity":4,"minScoreDelta":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: VlasoviteBoardBloomPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .glow)
        XCTAssertEqual(loaded.durationSeconds, VlasoviteBoardBloomSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.bloomSpread, VlasoviteBoardBloomSettings.minBloomSpread)
        XCTAssertEqual(loaded.opacity, VlasoviteBoardBloomSettings.maxOpacity)
        XCTAssertEqual(loaded.minScoreDelta, VlasoviteBoardBloomSettings.minAllowedScoreDelta)
    }
}
