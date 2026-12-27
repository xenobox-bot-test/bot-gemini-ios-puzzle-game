import XCTest
@testable import PuzzleGameCore

final class LarimarBoardWavePreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: LarimarBoardWavePreferences!

    override func setUp() {
        super.setUp()
        suiteName = "LarimarBoardWavePreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = LarimarBoardWavePreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), LarimarBoardWaveSettings())

        let custom = LarimarBoardWaveSettings(
            isEnabled: true,
            style: .sweep,
            durationSeconds: 1.2,
            amplitudePoints: 18.0,
            opacity: 0.72,
            minRowClears: 3,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), LarimarBoardWaveSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = LarimarBoardWaveSettings(
            durationSeconds: .infinity,
            amplitudePoints: -0.0,
            opacity: -.infinity,
            minRowClears: 50
        )
        XCTAssertEqual(extreme.durationSeconds, LarimarBoardWaveSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.amplitudePoints, LarimarBoardWaveSettings.minAmplitudePoints)
        XCTAssertEqual(extreme.amplitudePoints.sign, .plus)
        XCTAssertEqual(extreme.opacity, LarimarBoardWaveSettings.minOpacity)
        XCTAssertEqual(extreme.minRowClears, LarimarBoardWaveSettings.maxAllowedRowClears)

        let nanValues = LarimarBoardWaveSettings(
            durationSeconds: .nan,
            amplitudePoints: .nan,
            opacity: .nan,
            minRowClears: -4
        )
        XCTAssertEqual(nanValues.durationSeconds, LarimarBoardWaveSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.amplitudePoints, LarimarBoardWaveSettings.defaultAmplitudePoints)
        XCTAssertEqual(nanValues.opacity, LarimarBoardWaveSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minRowClears, LarimarBoardWaveSettings.minAllowedRowClears)
    }

    func testResolvedWaveWhenDisabledOffOrBelowThreshold() {
        let disabled = LarimarBoardWaveSettings(isEnabled: false, style: .crest)
        XCTAssertFalse(disabled.resolvedWave(rowClears: 3, scaleFactor: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = LarimarBoardWaveSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedWave(rowClears: 3, scaleFactor: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = LarimarBoardWaveSettings(isEnabled: true, style: .gentle, minRowClears: 3)
        let belowPlan = settings.resolvedWave(rowClears: 1, scaleFactor: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
    }

    func testResolvedWaveAdaptsToReduceMotion() {
        let settings = LarimarBoardWaveSettings(
            isEnabled: true,
            style: .sweep,
            durationSeconds: 1.0,
            amplitudePoints: 14.0,
            opacity: 0.6,
            minRowClears: 1,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedWave(rowClears: 2, scaleFactor: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .gentle)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.amplitudePoints, 0.0)
    }

    func testResolvedWaveHandlesNonFiniteAndNegativeZeroScale() {
        let settings = LarimarBoardWaveSettings(
            isEnabled: true,
            style: .crest,
            durationSeconds: 0.8,
            amplitudePoints: 12.0,
            opacity: 0.55,
            minRowClears: 1,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedWave(rowClears: 2, scaleFactor: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.amplitudePoints, 24.0, accuracy: 0.001)

        let nanPlan = settings.resolvedWave(rowClears: 2, scaleFactor: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.amplitudePoints, 12.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedWave(rowClears: 2, scaleFactor: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.amplitudePoints, 6.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: LarimarBoardWavePreferences.storageKey)
        XCTAssertEqual(preferences.load(), LarimarBoardWaveSettings())

        let outOfRange = #"{"isEnabled":true,"style":"crest","durationSeconds":99,"amplitudePoints":-5,"opacity":4,"minRowClears":-2,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: LarimarBoardWavePreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .crest)
        XCTAssertEqual(loaded.durationSeconds, LarimarBoardWaveSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.amplitudePoints, LarimarBoardWaveSettings.minAmplitudePoints)
        XCTAssertEqual(loaded.opacity, LarimarBoardWaveSettings.maxOpacity)
        XCTAssertEqual(loaded.minRowClears, LarimarBoardWaveSettings.minAllowedRowClears)
    }
}
