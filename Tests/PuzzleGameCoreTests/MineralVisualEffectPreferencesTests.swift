import XCTest
@testable import PuzzleGameCore

final class MineralVisualEffectPreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!

    override func setUp() {
        super.setUp()
        suiteName = "MineralVisualEffectPreferencesTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testCatalogHasTwelveUniqueSpecsAndValidBounds() {
        let allCases = MineralVisualEffectID.allCases
        XCTAssertEqual(allCases.count, 12)
        XCTAssertEqual(Set(allCases.map { $0.spec.storageKey }).count, 12)
        XCTAssertEqual(Set(allCases.map(\.rawValue)).count, 12)

        for id in allCases {
            let spec = id.spec
            XCTAssertFalse(spec.storageKey.isEmpty)
            XCTAssertFalse(spec.metricName.isEmpty)
            XCTAssertEqual(spec.allowedStyles.first, "off")
            XCTAssertGreaterThanOrEqual(spec.allowedStyles.count, 4)
            XCTAssertLessThanOrEqual(spec.durationBounds.minValue, spec.durationBounds.defaultValue)
            XCTAssertLessThanOrEqual(spec.durationBounds.defaultValue, spec.durationBounds.maxValue)
            XCTAssertLessThanOrEqual(spec.dimensionBounds.minValue, spec.dimensionBounds.defaultValue)
            XCTAssertLessThanOrEqual(spec.dimensionBounds.defaultValue, spec.dimensionBounds.maxValue)
            XCTAssertLessThanOrEqual(spec.opacityBounds.minValue, spec.opacityBounds.defaultValue)
            XCTAssertLessThanOrEqual(spec.opacityBounds.defaultValue, spec.opacityBounds.maxValue)
            XCTAssertLessThanOrEqual(spec.minComboBounds.minValue, spec.minComboBounds.defaultValue)
            XCTAssertLessThanOrEqual(spec.minComboBounds.defaultValue, spec.minComboBounds.maxValue)
        }
    }

    func testDefaultsSaveLoadAndResetForAllEffects() {
        for id in MineralVisualEffectID.allCases {
            let preferences = MineralVisualEffectPreferences(id: id, userDefaults: defaults)
            let spec = id.spec
            let expectedDefault = spec.defaultSettings()
            XCTAssertEqual(preferences.load(), expectedDefault)

            let custom = MineralVisualEffectSettings(
                isEnabled: true,
                style: spec.allowedStyles[spec.allowedStyles.count - 1],
                durationSeconds: min(spec.durationBounds.defaultValue + 0.5, spec.durationBounds.maxValue),
                dimension: min(spec.dimensionBounds.defaultValue + 2.0, spec.dimensionBounds.maxValue),
                opacity: min(spec.opacityBounds.defaultValue + 0.04, spec.opacityBounds.maxValue),
                minComboCount: spec.minComboBounds.defaultValue + 1,
                respectsReduceMotion: false
            )
            XCTAssertNoThrow(try preferences.save(custom).get())
            XCTAssertEqual(preferences.load(), custom)

            preferences.reset()
            XCTAssertEqual(preferences.load(), expectedDefault)
        }
    }

    func testClampingAndPlanSanitizeInfiniteNaNAndNegativeZero() {
        let spec = MineralVisualEffectID.brazilianiteBoardGlow.spec

        let extreme = MineralVisualEffectSettings(
            isEnabled: true,
            style: "invalid-style",
            durationSeconds: .infinity,
            dimension: -0.0,
            opacity: -.infinity,
            minComboCount: 999,
            respectsReduceMotion: true
        ).normalized(for: spec)

        XCTAssertEqual(extreme.style, spec.defaultStyle)
        XCTAssertEqual(extreme.durationSeconds, spec.durationBounds.maxValue)
        XCTAssertEqual(extreme.dimension, spec.dimensionBounds.minValue)
        XCTAssertEqual(extreme.dimension.sign, .plus)
        XCTAssertEqual(extreme.opacity, spec.opacityBounds.minValue)
        XCTAssertEqual(extreme.minComboCount, spec.minComboBounds.maxValue)

        let nanSettings = MineralVisualEffectSettings(
            isEnabled: true,
            style: "glow",
            durationSeconds: .nan,
            dimension: .nan,
            opacity: .nan,
            minComboCount: -5,
            respectsReduceMotion: false
        ).normalized(for: spec)

        XCTAssertEqual(nanSettings.durationSeconds, spec.durationBounds.defaultValue)
        XCTAssertEqual(nanSettings.dimension, spec.dimensionBounds.defaultValue)
        XCTAssertEqual(nanSettings.opacity, spec.opacityBounds.defaultValue)
        XCTAssertEqual(nanSettings.minComboCount, spec.minComboBounds.minValue)

        let directPlan = MineralVisualEffectPlan(
            isVisible: true,
            style: "glow",
            durationSeconds: .nan,
            dimension: -.infinity,
            opacity: -0.0
        )
        XCTAssertEqual(directPlan.durationSeconds, 0.0)
        XCTAssertEqual(directPlan.durationSeconds.sign, .plus)
        XCTAssertEqual(directPlan.dimension, 0.0)
        XCTAssertEqual(directPlan.dimension.sign, .plus)
        XCTAssertEqual(directPlan.opacity, 0.0)
        XCTAssertEqual(directPlan.opacity.sign, .plus)
    }

    func testResolvedPlanWhenDisabledOffOrBelowThreshold() {
        let spec = MineralVisualEffectID.creediteComboEdge.spec
        let disabled = MineralVisualEffectSettings(
            isEnabled: false,
            style: spec.allowedStyles[2],
            durationSeconds: spec.durationBounds.defaultValue,
            dimension: spec.dimensionBounds.defaultValue,
            opacity: spec.opacityBounds.defaultValue,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        XCTAssertFalse(disabled.resolvedPlan(for: spec, comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let offStyle = MineralVisualEffectSettings(
            isEnabled: true,
            style: "off",
            durationSeconds: spec.durationBounds.defaultValue,
            dimension: spec.dimensionBounds.defaultValue,
            opacity: spec.opacityBounds.defaultValue,
            minComboCount: 2,
            respectsReduceMotion: true
        )
        XCTAssertFalse(offStyle.resolvedPlan(for: spec, comboCount: 5, scaleMultiplier: 1.0, isReduceMotionEnabled: false).isVisible)

        let threshold = MineralVisualEffectSettings(
            isEnabled: true,
            style: spec.defaultStyle,
            durationSeconds: spec.durationBounds.defaultValue,
            dimension: spec.dimensionBounds.defaultValue,
            opacity: spec.opacityBounds.defaultValue,
            minComboCount: 4,
            respectsReduceMotion: true
        )
        let below = threshold.resolvedPlan(for: spec, comboCount: 2, scaleMultiplier: 1.0, isReduceMotionEnabled: false)
        XCTAssertFalse(below.isVisible)
        XCTAssertEqual(below.style, "off")
        XCTAssertEqual(below.durationSeconds.sign, .plus)
        XCTAssertEqual(below.dimension.sign, .plus)
        XCTAssertEqual(below.opacity.sign, .plus)
    }

    func testResolvedPlanAdaptsToReduceMotion() {
        for id in MineralVisualEffectID.allCases {
            let spec = id.spec
            let settings = MineralVisualEffectSettings(
                isEnabled: true,
                style: spec.allowedStyles[spec.allowedStyles.count - 1],
                durationSeconds: 1.4,
                dimension: 7.0,
                opacity: 0.92,
                minComboCount: 2,
                respectsReduceMotion: true
            )
            let plan = settings.resolvedPlan(for: spec, comboCount: 5, scaleMultiplier: 1.5, isReduceMotionEnabled: true)
            XCTAssertTrue(plan.isVisible)
            XCTAssertEqual(plan.style, spec.defaultStyle)
            XCTAssertEqual(plan.durationSeconds, 0.0)
            XCTAssertEqual(plan.dimension, 7.0)
        }
    }

    func testResolvedPlanHandlesNonFiniteAndNegativeZeroScale() {
        for id in MineralVisualEffectID.allCases {
            let spec = id.spec
            let settings = MineralVisualEffectSettings(
                isEnabled: true,
                style: spec.allowedStyles[2],
                durationSeconds: spec.durationBounds.defaultValue,
                dimension: 6.0,
                opacity: spec.opacityBounds.defaultValue,
                minComboCount: 2,
                respectsReduceMotion: false
            )
            let infPlan = settings.resolvedPlan(for: spec, comboCount: 4, scaleMultiplier: .infinity, isReduceMotionEnabled: false)
            XCTAssertEqual(infPlan.dimension, min(12.0, spec.dimensionBounds.maxValue), accuracy: 0.001)

            let negInfPlan = settings.resolvedPlan(for: spec, comboCount: 4, scaleMultiplier: -.infinity, isReduceMotionEnabled: false)
            XCTAssertEqual(negInfPlan.dimension, max(3.0, spec.dimensionBounds.minValue), accuracy: 0.001)

            let nanPlan = settings.resolvedPlan(for: spec, comboCount: 4, scaleMultiplier: .nan, isReduceMotionEnabled: false)
            XCTAssertEqual(nanPlan.dimension, 6.0, accuracy: 0.001)

            let negZeroPlan = settings.resolvedPlan(for: spec, comboCount: 4, scaleMultiplier: -0.0, isReduceMotionEnabled: false)
            XCTAssertEqual(negZeroPlan.dimension, max(3.0, spec.dimensionBounds.minValue), accuracy: 0.001)
        }
    }

    func testLoadRecoversFromCorruptPartialOutOfRangeAndUnknownStyleJSON() {
        let id = MineralVisualEffectID.ceruleiteScoreHalo
        let spec = id.spec
        let preferences = MineralVisualEffectPreferences(id: id, userDefaults: defaults)

        defaults.set(Data("corrupt".utf8), forKey: spec.storageKey)
        XCTAssertEqual(preferences.load(), spec.defaultSettings())

        let partial = #"{"isEnabled":false,"style":"unknown-style"}"#
        defaults.set(Data(partial.utf8), forKey: spec.storageKey)
        let partialLoaded = preferences.load()
        XCTAssertFalse(partialLoaded.isEnabled)
        XCTAssertEqual(partialLoaded.style, spec.defaultStyle)
        XCTAssertEqual(partialLoaded.durationSeconds, spec.durationBounds.defaultValue)
        XCTAssertEqual(partialLoaded.dimension, spec.dimensionBounds.defaultValue)
        XCTAssertEqual(partialLoaded.opacity, spec.opacityBounds.defaultValue)
        XCTAssertEqual(partialLoaded.minComboCount, spec.minComboBounds.defaultValue)

        let outOfRange = #"{"isEnabled":true,"style":"halo","durationSeconds":25,"dimension":0.1,"opacity":4,"minComboCount":0,"respectsReduceMotion":false}"#
        defaults.set(Data(outOfRange.utf8), forKey: spec.storageKey)
        let loaded = preferences.load()
        XCTAssertEqual(loaded.style, "halo")
        XCTAssertEqual(loaded.durationSeconds, spec.durationBounds.maxValue)
        XCTAssertEqual(loaded.dimension, spec.dimensionBounds.minValue)
        XCTAssertEqual(loaded.opacity, spec.opacityBounds.maxValue)
        XCTAssertEqual(loaded.minComboCount, spec.minComboBounds.minValue)
    }

    func testCustomStorageKeyIsolation() {
        let first = MineralVisualEffectPreferences(
            id: .caledoniteHintArc,
            userDefaults: defaults,
            storageKey: "com.puzzlegame.test.first"
        )
        let second = MineralVisualEffectPreferences(
            id: .caledoniteHintArc,
            userDefaults: defaults,
            storageKey: "com.puzzlegame.test.second"
        )
        let custom = MineralVisualEffectSettings(
            isEnabled: false,
            style: "teal",
            durationSeconds: 1.5,
            dimension: 8.0,
            opacity: 0.5,
            minComboCount: 5,
            respectsReduceMotion: false
        )
        XCTAssertNoThrow(try first.save(custom).get())
        XCTAssertEqual(first.load(), custom)
        XCTAssertEqual(second.load(), MineralVisualEffectID.caledoniteHintArc.spec.defaultSettings())
    }
}
