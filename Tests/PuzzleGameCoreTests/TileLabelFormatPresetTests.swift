import Foundation
import XCTest
@testable import PuzzleGameCore

final class TileLabelFormatPresetTests: XCTestCase {
    func testSnapshotFormattingGuardsAndStatusLabels() {
        let standard = TileLabelFormatPresetSnapshot()
        XCTAssertEqual(standard.format, .standard)
        XCTAssertEqual(standard.formattedLabel(forValue: 0), "")
        XCTAssertEqual(standard.formattedLabel(forValue: -8), "")
        XCTAssertEqual(standard.formattedLabel(forValue: 2048), "2048")
        XCTAssertEqual(standard.statusLabel, "Standard")

        let compact = TileLabelFormatPresetSnapshot(format: .compact, uppercaseSuffix: true, showBasePrefix: true)
        XCTAssertEqual(compact.formattedLabel(forValue: 512), "512")
        XCTAssertEqual(compact.formattedLabel(forValue: 2048), "2K")
        XCTAssertEqual(compact.formattedLabel(forValue: 1500), "1500")
        XCTAssertEqual(compact.statusLabel, "Compact (upper)")

        let lowerCompact = TileLabelFormatPresetSnapshot(format: .compact, uppercaseSuffix: false)
        XCTAssertEqual(lowerCompact.formattedLabel(forValue: 4096), "4k")
        XCTAssertEqual(lowerCompact.statusLabel, "Compact")

        let exponent = TileLabelFormatPresetSnapshot(format: .exponent, uppercaseSuffix: true, showBasePrefix: true)
        XCTAssertEqual(exponent.formattedLabel(forValue: 2048), "2^11")
        XCTAssertEqual(exponent.formattedLabel(forValue: 300), "300")
        XCTAssertEqual(exponent.statusLabel, "Exponent (prefix)")

        let bareExponent = TileLabelFormatPresetSnapshot(format: .exponent, showBasePrefix: false)
        XCTAssertEqual(bareExponent.formattedLabel(forValue: 8), "^3")

        let hex = TileLabelFormatPresetSnapshot(format: .shortHex, uppercaseSuffix: true, showBasePrefix: true)
        XCTAssertEqual(hex.formattedLabel(forValue: 2048), "0x800")
        XCTAssertEqual(hex.formattedLabel(forValue: 26), "0x1A")
        XCTAssertEqual(hex.statusLabel, "Short Hex (upper, prefix)")
    }

    func testControllerTransitionsAndNoOpGuards() {
        let controller = TileLabelFormatPresetController()
        XCTAssertFalse(controller.selectFormat(.standard))
        XCTAssertFalse(controller.setUppercaseSuffix(true))
        XCTAssertFalse(controller.setShowBasePrefix(false))

        XCTAssertFalse(controller.setUppercaseSuffix(false))
        XCTAssertFalse(controller.setShowBasePrefix(true))

        XCTAssertTrue(controller.selectFormat(.compact))
        XCTAssertFalse(controller.setShowBasePrefix(true))
        XCTAssertTrue(controller.setUppercaseSuffix(false))
        XCTAssertFalse(controller.snapshot.uppercaseSuffix)

        XCTAssertTrue(controller.selectFormat(.exponent))
        XCTAssertFalse(controller.setUppercaseSuffix(true))
        XCTAssertTrue(controller.setShowBasePrefix(true))
        XCTAssertTrue(controller.snapshot.showBasePrefix)

        XCTAssertTrue(controller.selectFormat(.shortHex))
        XCTAssertTrue(controller.setUppercaseSuffix(true))
        XCTAssertEqual(controller.snapshot.statusLabel, "Short Hex (upper, prefix)")
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "TileLabelFormatPresetTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let key = "puzzle_game.tile_label_format_preset.v1"

        let store = UserDefaultsTileLabelFormatPresetStore(userDefaults: defaults, key: key)
        let controller = TileLabelFormatPresetController(store: store)
        XCTAssertTrue(controller.selectFormat(.exponent))
        XCTAssertTrue(controller.setShowBasePrefix(true))

        let reloaded = TileLabelFormatPresetController(store: store)
        XCTAssertNil(reloaded.lastError)
        XCTAssertEqual(reloaded.snapshot.format, .exponent)
        XCTAssertTrue(reloaded.snapshot.showBasePrefix)

        let payload = Data("not-json".utf8)
        defaults.set(payload, forKey: key)
        let corrupted = TileLabelFormatPresetController(store: store)
        XCTAssertEqual(corrupted.lastError, .corruptedData)
        XCTAssertFalse(corrupted.selectFormat(.compact))
        XCTAssertFalse(corrupted.setUppercaseSuffix(false))
        XCTAssertFalse(corrupted.setShowBasePrefix(false))
        XCTAssertEqual(defaults.data(forKey: key), payload)

        corrupted.reset()
        XCTAssertNil(corrupted.lastError)
        XCTAssertEqual(corrupted.snapshot, TileLabelFormatPresetSnapshot())
    }

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingSaveTileLabelFormatPresetStore: TileLabelFormatPresetStore {
            private(set) var clearCount = 0
            private let snapshot = TileLabelFormatPresetSnapshot()

            func load() throws -> TileLabelFormatPresetSnapshot {
                snapshot
            }

            func save(_ snapshot: TileLabelFormatPresetSnapshot) throws {
                throw TileLabelFormatPresetError.saveFailed
            }

            func clear() {
                clearCount += 1
            }
        }

        let store = FailingSaveTileLabelFormatPresetStore()
        let controller = TileLabelFormatPresetController(store: store)
        let original = controller.snapshot

        XCTAssertFalse(controller.selectFormat(.compact))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, original)

        controller.reset()
        XCTAssertEqual(store.clearCount, 1)
        XCTAssertNil(controller.lastError)
        XCTAssertEqual(controller.snapshot, TileLabelFormatPresetSnapshot())
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesCallbacksAndErrorBanner() {
        let standardCard = TileLabelFormatPresetCardView(
            snapshot: TileLabelFormatPresetSnapshot(format: .standard, uppercaseSuffix: true, showBasePrefix: true)
        )
        XCTAssertEqual(standardCard.visualState, .numeric)
        XCTAssertEqual(standardCard.accessibilitySummary, "Tile label format: Standard")
        XCTAssertEqual(standardCard.uppercaseButtonLabel, "Uppercase: Disabled")
        XCTAssertEqual(standardCard.prefixButtonLabel, "Prefix: Disabled")
        _ = standardCard.body

        let compactCard = TileLabelFormatPresetCardView(
            snapshot: TileLabelFormatPresetSnapshot(format: .compact)
        )
        XCTAssertEqual(compactCard.visualState, .abbreviated)
        XCTAssertEqual(compactCard.uppercaseButtonLabel, "Uppercase: On")
        XCTAssertEqual(compactCard.prefixButtonLabel, "Prefix: Disabled")
        _ = compactCard.body

        let exponentCard = TileLabelFormatPresetCardView(
            snapshot: TileLabelFormatPresetSnapshot(format: .exponent, showBasePrefix: true)
        )
        XCTAssertEqual(exponentCard.uppercaseButtonLabel, "Uppercase: Disabled")
        XCTAssertEqual(exponentCard.prefixButtonLabel, "Prefix: On")
        _ = exponentCard.body

        var selectedFormat: TileLabelFormatOption?
        var toggledUpper = false
        var toggledPrefix = false
        let hexCard = TileLabelFormatPresetCardView(
            snapshot: TileLabelFormatPresetSnapshot(format: .shortHex, uppercaseSuffix: true, showBasePrefix: true),
            onSelectFormat: { selectedFormat = $0 },
            onToggleUppercaseSuffix: { toggledUpper = true },
            onToggleShowBasePrefix: { toggledPrefix = true }
        )
        XCTAssertEqual(hexCard.visualState, .technical)
        XCTAssertEqual(hexCard.uppercaseButtonLabel, "Uppercase: On")
        XCTAssertEqual(hexCard.prefixButtonLabel, "Prefix: On")
        XCTAssertTrue(hexCard.accessibilitySummary.contains("Uppercase suffix enabled"))
        XCTAssertTrue(hexCard.accessibilitySummary.contains("Base prefix enabled"))
        hexCard.onSelectFormat?(.exponent)
        hexCard.onToggleUppercaseSuffix?()
        hexCard.onToggleShowBasePrefix?()
        XCTAssertEqual(selectedFormat, .exponent)
        XCTAssertTrue(toggledUpper)
        XCTAssertTrue(toggledPrefix)
        _ = hexCard.body

        var didReset = false
        let errorBanner = TileLabelFormatPresetErrorBannerView(error: .corruptedData, onReset: { didReset = true })
        errorBanner.onReset?()
        XCTAssertTrue(didReset)
        _ = errorBanner.body
    }
    #endif
}
