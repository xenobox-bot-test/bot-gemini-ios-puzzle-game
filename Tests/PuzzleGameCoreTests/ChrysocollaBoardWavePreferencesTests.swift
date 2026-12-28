import XCTest
@testable import PuzzleGameCore

final class ChrysocollaBoardWavePreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var preferences: ChrysocollaBoardWavePreferences!

    override func setUp() {
        super.setUp()
        suiteName = "ChrysocollaBoardWavePreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        preferences = ChrysocollaBoardWavePreferences(userDefaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        preferences = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testDefaultsSaveLoadAndReset() {
        XCTAssertEqual(preferences.load(), ChrysocollaBoardWaveSettings())

        let custom = ChrysocollaBoardWaveSettings(
            isEnabled: true,
            style: .crest,
            durationSeconds: 1.0,
            amplitudePoints: 14.0,
            opacity: 0.86,
            minBoardSize: 4,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try preferences.save(custom).get())
        XCTAssertEqual(preferences.load(), custom)

        preferences.reset()
        XCTAssertEqual(preferences.load(), ChrysocollaBoardWaveSettings())
    }

    func testClampingGuardsInfiniteNaNAndNegativeZero() {
        let extreme = ChrysocollaBoardWaveSettings(
            durationSeconds: .infinity,
            amplitudePoints: -0.0,
            opacity: -.infinity,
            minBoardSize: 99
        )
        XCTAssertEqual(extreme.durationSeconds, ChrysocollaBoardWaveSettings.maxDurationSeconds)
        XCTAssertEqual(extreme.amplitudePoints, ChrysocollaBoardWaveSettings.minAmplitudePoints)
        XCTAssertEqual(extreme.amplitudePoints.sign, .plus)
        XCTAssertEqual(extreme.opacity, ChrysocollaBoardWaveSettings.minOpacity)
        XCTAssertEqual(extreme.minBoardSize, ChrysocollaBoardWaveSettings.maxAllowedBoardSize)

        let nanValues = ChrysocollaBoardWaveSettings(
            durationSeconds: .nan,
            amplitudePoints: .nan,
            opacity: .nan,
            minBoardSize: -3
        )
        XCTAssertEqual(nanValues.durationSeconds, ChrysocollaBoardWaveSettings.defaultDurationSeconds)
        XCTAssertEqual(nanValues.amplitudePoints, ChrysocollaBoardWaveSettings.defaultAmplitudePoints)
        XCTAssertEqual(nanValues.opacity, ChrysocollaBoardWaveSettings.defaultOpacity)
        XCTAssertEqual(nanValues.minBoardSize, ChrysocollaBoardWaveSettings.minAllowedBoardSize)
    }

    func testResolvedWaveWhenDisabledOffOrBelowThreshold() {
        let disabled = ChrysocollaBoardWaveSettings(isEnabled: false, style: .tide)
        XCTAssertFalse(disabled.resolvedWave(boardSize: 4, amplitudeScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = ChrysocollaBoardWaveSettings(isEnabled: true, style: .off)
        XCTAssertFalse(offStyle.resolvedWave(boardSize: 4, amplitudeScale: 1.0, isReduceMotionEnabled: false).isVisible)

        let settings = ChrysocollaBoardWaveSettings(isEnabled: true, style: .ripple, minBoardSize: 5)
        let belowPlan = settings.resolvedWave(boardSize: 4, amplitudeScale: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(belowPlan.isVisible)
        XCTAssertEqual(belowPlan.durationSeconds.sign, .plus)
    }

    func testResolvedWaveAdaptsToReduceMotion() {
        let settings = ChrysocollaBoardWaveSettings(
            isEnabled: true,
            style: .crest,
            durationSeconds: 0.9,
            amplitudePoints: 12.0,
            opacity: 0.8,
            minBoardSize: 3,
            respectsReduceMotion: true
        )
        let plan = settings.resolvedWave(boardSize: 4, amplitudeScale: 1.5, isReduceMotionEnabled: true)
        XCTAssertTrue(plan.isVisible)
        XCTAssertEqual(plan.style, .ripple)
        XCTAssertEqual(plan.durationSeconds, 0.0)
        XCTAssertEqual(plan.amplitudePoints, 0.0)
    }

    func testResolvedWaveHandlesNonFiniteAndNegativeZeroScale() {
        let settings = ChrysocollaBoardWaveSettings(
            isEnabled: true,
            style: .tide,
            durationSeconds: 0.64,
            amplitudePoints: 8.0,
            opacity: 0.72,
            minBoardSize: 3,
            respectsReduceMotion: false
        )
        let infPlan = settings.resolvedWave(boardSize: 4, amplitudeScale: .infinity, isReduceMotionEnabled: false)
        XCTAssertEqual(infPlan.amplitudePoints, 16.0, accuracy: 0.001)

        let nanPlan = settings.resolvedWave(boardSize: 4, amplitudeScale: .nan, isReduceMotionEnabled: false)
        XCTAssertEqual(nanPlan.amplitudePoints, 8.0, accuracy: 0.001)

        let negZeroPlan = settings.resolvedWave(boardSize: 4, amplitudeScale: -0.0, isReduceMotionEnabled: false)
        XCTAssertEqual(negZeroPlan.amplitudePoints, 4.0, accuracy: 0.001)
    }

    func testLoadRecoversFromCorruptedAndOutOfRangeJSON() {
        defaults.set(Data("invalid-json".utf8), forKey: ChrysocollaBoardWavePreferences.storageKey)
        XCTAssertEqual(preferences.load(), ChrysocollaBoardWaveSettings())

        let outOfRange = #"{"isEnabled":true,"style":"tide","durationSeconds":99,"amplitudePoints":-5,"opacity":4,"minBoardSize":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: ChrysocollaBoardWavePreferences.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, .tide)
        XCTAssertEqual(loaded.durationSeconds, ChrysocollaBoardWaveSettings.maxDurationSeconds)
        XCTAssertEqual(loaded.amplitudePoints, ChrysocollaBoardWaveSettings.minAmplitudePoints)
        XCTAssertEqual(loaded.opacity, ChrysocollaBoardWaveSettings.maxOpacity)
        XCTAssertEqual(loaded.minBoardSize, ChrysocollaBoardWaveSettings.minAllowedBoardSize)
    }
}
