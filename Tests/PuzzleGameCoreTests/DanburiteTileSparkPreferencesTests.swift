import XCTest
@testable import PuzzleGameCore

final class DanburiteTileSparkPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: DanburiteTileSparkPreferences!

    override func setUp() {
        super.setUp()
        suiteName = "DanburiteTileSparkPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = DanburiteTileSparkPreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), DanburiteTileSparkSettings())

        let custom = DanburiteTileSparkSettings(
            isEnabled: true,
            style: .confetti,
            durationSeconds: 0.9,
            spreadPoints: 40.0,
            opacity: 0.85,
            particleCount: 16,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), DanburiteTileSparkSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = DanburiteTileSparkSettings(
            durationSeconds: .infinity,
            spreadPoints: -0.0,
            opacity: -.infinity,
            particleCount: 999
        )
        XCTAssertEqual(extreme.durationSeconds, DanburiteTileSparkSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.spreadPoints, DanburiteTileSparkSettings.minSpreadPoints)
        XCTAssertEqual(extreme.spreadPoints.sign, .plus)
        XCTAssertEqual(extreme.opacity, DanburiteTileSparkSettings.minOpacity)
        XCTAssertEqual(extreme.particleCount, DanburiteTileSparkSettings.maxAllowedParticleCount)

        let nanValues = DanburiteTileSparkSettings(
            durationSeconds: .nan,
            spreadPoints: .nan,
            opacity: .nan,
            particleCount: -5
        )
        XCTAssertEqual(nanValues.durationSeconds, DanburiteTileSparkSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.spreadPoints, DanburiteTileSparkSettings.defaultSpreadPoints)
        XCTAssertEqual(nanValues.opacity, DanburiteTileSparkSettings.defaultOpacity)
        XCTAssertEqual(nanValues.particleCount, DanburiteTileSparkSettings.minAllowedParticleCount)
    }

    func testResolvedSparkWhenDisabledOrOff() {
        let disabled = DanburiteTileSparkSettings(isEnabled: false, style: .star)
        let disabledPlan = disabled.resolvedSpark(energyScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(disabledPlan.isVisible)
        XCTAssertEqual(disabledPlan.particleCount, 0)
        XCTAssertEqual(disabledPlan.durationSeconds.sign, .plus)

        let offStyle = DanburiteTileSparkSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedSpark(energyScale: 1.0, isReduceMotionEnabled: false).isVisible)
    }

    func testResolvedSparkAdaptsToReduceMotion() {
        let settings = DanburiteTileSparkSettings(
            isEnabled: true,
            style: .confetti,
            durationSeconds: 0.7,
            spreadPoints: 30.0,
            opacity: 0.9,
            particleCount: 12,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedSpark(energyScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .glint)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.spreadPoints, 0.0)
        XCTAssertEqual(plan.particleCount, DanburiteTileSparkSettings.minAllowedParticleCount)
    }

    func testResolvedSparkHandlesNonFiniteAndNegativeZeroScale() {
        let settings = DanburiteTileSparkSettings(
            isEnabled: true,
            style: .star,
            durationSeconds: 0.5,
            spreadPoints: 20.0,
            opacity: 0.85,
            particleCount: 8,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedSpark(energyScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.spreadPoints, 40.0, accuracy: 0.001)

        let nanPlan = settings.resolvedSpark(energyScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.spreadPoints, 20.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedSpark(energyScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.spreadPoints, 10.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: DanburiteTileSparkPreferences.storageKey)
        XCTAssertEqual(preferences.load(), DanburiteTileSparkSettings())

        let outOfRange = #"{"isEnabled":true,"style":"star","durationSeconds":99,"spreadPoints":-10,"opacity":5,"particleCount":-3,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: DanburiteTileSparkPreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .star)
        XCTAssertEqual(loaded.durationSeconds, DanburiteTileSparkSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.spreadPoints, DanburiteTileSparkSettings.minSpreadPoints)
        XCTAssertEqual(loaded.opacity, DanburiteTileSparkSettings.maxOpacity)
        XCTAssertEqual(loaded.particleCount, DanburiteTileSparkSettings.minAllowedParticleCount)
    }
}
