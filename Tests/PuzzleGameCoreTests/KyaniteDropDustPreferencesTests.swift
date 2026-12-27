import XCTest
@testable import PuzzleGameCore

final class KyaniteDropDustPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: KyaniteDropDustPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "KyaniteDropDustPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = KyaniteDropDustPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), KyaniteDropDustSettings())

        let custom = KyaniteDropDustSettings(
            isEnabled: true,
            style: .scatter,
            particleCount: 9,
            radiusPoints: 26.0,
            durationMs: 280.0,
            opacity: 0.65,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), KyaniteDropDustSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = KyaniteDropDustSettings(
            particleCount: 99,
            radiusPoints: .infinity,
            durationMs: -.infinity,
            opacity: -0.0
        )
        XCTAssertEqual(extreme.particleCount, KyaniteDropDustSettings.maxParticleCount)
        XCTAssertEqual(extreme.radiusPoints, KyaniteDropDustSettings.maxRadiusPoints)
        XCTAssertEqual(extreme.durationMs, KyaniteDropDustSettings.minDurationMs)
        XCTAssertEqual(extreme.opacity, KyaniteDropDustSettings.minOpacity)
        XCTAssertEqual(extreme.opacity.sign, .plus)

        let nanValues = KyaniteDropDustSettings(
            particleCount: 0,
            radiusPoints: .nan,
            durationMs: .nan,
            opacity: .nan
        )
        XCTAssertEqual(nanValues.particleCount, KyaniteDropDustSettings.minParticleCount)
        XCTAssertEqual(nanValues.radiusPoints, KyaniteDropDustSettings.defaultRadiusPoints)
        XCTAssertEqual(nanValues.durationMs, KyaniteDropDustSettings.defaultDurationMs)
        XCTAssertEqual(nanValues.opacity, KyaniteDropDustSettings.defaultOpacity)
    }

    func testResolvedDustWhenDisabledOffOrZeroDistance() {
        let disabled = KyaniteDropDustSettings(isEnabled: false, style: .puff)
        XCTAssertFalse(disabled.resolvedDust(dropDistanceTiles: 2.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = KyaniteDropDustSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedDust(dropDistanceTiles: 2.0, isReduceMotionEnabled: false).isVisible)

        let zeroPlan = KyaniteDropDustSettings().resolvedDust(dropDistanceTiles: -0.0, isReduceMotionEnabled: false)
        XCTAssertFalse(zeroPlan.isVisible)
        XCTAssertEqual(zeroPlan.radiusPoints.sign, .plus)
    }

    func testResolvedDustRespectsReduceMotion() {
        let settings = KyaniteDropDustSettings(
            isEnabled: true,
            style: .scatter,
            respectsReduceMotion: true
        )
        XCTAssertFalse(settings.resolvedDust(dropDistanceTiles: 3.0, isReduceMotionEnabled: true).isVisible)
    }

    func testResolvedDustHandlesNonFiniteDistance() {
        let settings = KyaniteDropDustSettings(
            isEnabled: true,
            style: .puff,
            particleCount: 5,
            radiusPoints: 20.0,
            durationMs: 200.0,
            opacity: 0.5,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedDust(dropDistanceTiles: .infinity, isReduceMotionEnabled: false)
        XCTAssertTrue(infPlan.isVisible)
        XCTAssertEqual(infPlan.particleCount, 8)
        XCTAssertEqual(infPlan.radiusPoints, 32.0, accuracy: 0.001)
        XCTAssertEqual(infPlan.opacity, 0.575, accuracy: 0.001)

        XCTAssertFalse(settings.resolvedDust(dropDistanceTiles: -.infinity, isReduceMotionEnabled: false).isVisible)
        XCTAssertFalse(settings.resolvedDust(dropDistanceTiles: .nan, isReduceMotionEnabled: false).isVisible)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: KyaniteDropDustPreferences.storageKey)
        XCTAssertEqual(preferences.load(), KyaniteDropDustSettings())

        let outOfRange = #"{"isEnabled":true,"style":"scatter","particleCount":99,"radiusPoints":-5,"durationMs":9999,"opacity":5,"respectsReduceMotion":true}"#
        defaults.set(Data(outOfRange.utf8), forKey: KyaniteDropDustPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .scatter)
        XCTAssertEqual(loaded.particleCount, KyaniteDropDustSettings.maxParticleCount)
        XCTAssertEqual(loaded.radiusPoints, KyaniteDropDustSettings.minRadiusPoints)
        XCTAssertEqual(loaded.durationMs, KyaniteDropDustSettings.maxDurationMs)
        XCTAssertEqual(loaded.opacity, KyaniteDropDustSettings.maxOpacity)
    }
}
