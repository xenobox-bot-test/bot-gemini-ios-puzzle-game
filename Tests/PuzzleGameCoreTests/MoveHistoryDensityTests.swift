import Foundation
import XCTest
@testable import PuzzleGameCore

final class MoveHistoryDensityTests: XCTestCase {
    func testModesSnapshotFallbacksAndStatusLabels() {
        XCTAssertLessThan(MoveHistoryLayoutMode.compact.rowHeightPoints, MoveHistoryLayoutMode.standard.rowHeightPoints)
        XCTAssertLessThan(MoveHistoryLayoutMode.standard.rowHeightPoints, MoveHistoryLayoutMode.detailed.rowHeightPoints)

        let defaultSnapshot = MoveHistoryDensitySnapshot()
        XCTAssertEqual(defaultSnapshot.layoutMode, .standard)
        XCTAssertEqual(defaultSnapshot.maxVisibleEntries, 10)
        XCTAssertTrue(defaultSnapshot.showDirectionArrows)
        XCTAssertEqual(defaultSnapshot.statusLabel, "Standard (10 rows, arrows)")

        let fallbackSnapshot = MoveHistoryDensitySnapshot(maxVisibleEntries: 77)
        XCTAssertEqual(fallbackSnapshot.maxVisibleEntries, MoveHistoryDensitySnapshot.defaultMaxVisibleEntries)

        let compactNoArrows = MoveHistoryDensitySnapshot(layoutMode: .compact, maxVisibleEntries: 5, showDirectionArrows: false)
        XCTAssertEqual(compactNoArrows.statusLabel, "Compact (5 rows)")
    }

    func testControllerTransitionsAndBoundaries() {
        let controller = MoveHistoryDensityController()
        XCTAssertFalse(controller.selectLayoutMode(.standard))
        XCTAssertFalse(controller.selectMaxVisibleEntries(10))
        XCTAssertFalse(controller.selectMaxVisibleEntries(15))
        XCTAssertFalse(controller.setShowDirectionArrows(true))

        XCTAssertTrue(controller.selectLayoutMode(.detailed))
        XCTAssertTrue(controller.selectMaxVisibleEntries(50))
        XCTAssertEqual(controller.snapshot.statusLabel, "Detailed (50 rows, arrows)")

        XCTAssertTrue(controller.setShowDirectionArrows(false))
        XCTAssertEqual(controller.snapshot.statusLabel, "Detailed (50 rows)")
    }

    func testUserDefaultsRoundTripAndCorruptedDataGuards() {
        let suiteName = "MoveHistoryDensityTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let key = "puzzle_game.move_history_density.v1"

        let store = UserDefaultsMoveHistoryDensityStore(userDefaults: defaults, key: key)
        let controller = MoveHistoryDensityController(store: store)
        XCTAssertTrue(controller.selectLayoutMode(.compact))
        XCTAssertTrue(controller.selectMaxVisibleEntries(20))

        let reloaded = MoveHistoryDensityController(store: store)
        XCTAssertNil(reloaded.lastError)
        XCTAssertEqual(reloaded.snapshot.layoutMode, .compact)
        XCTAssertEqual(reloaded.snapshot.maxVisibleEntries, 20)

        let invalidPayloads = [
            Data("not-json".utf8),
            Data(#"{"layoutMode":"giant","maxVisibleEntries":10,"showDirectionArrows":true}"#.utf8),
            Data(#"{"layoutMode":"compact","maxVisibleEntries":13,"showDirectionArrows":true}"#.utf8)
        ]
        for payload in invalidPayloads {
            defaults.set(payload, forKey: key)
            let corrupted = MoveHistoryDensityController(store: store)
            XCTAssertEqual(corrupted.lastError, .corruptedData)
            XCTAssertFalse(corrupted.selectLayoutMode(.detailed))
            XCTAssertFalse(corrupted.selectMaxVisibleEntries(50))
            XCTAssertFalse(corrupted.setShowDirectionArrows(false))
            XCTAssertEqual(defaults.data(forKey: key), payload)

            corrupted.reset()
            XCTAssertNil(corrupted.lastError)
            XCTAssertEqual(corrupted.snapshot, MoveHistoryDensitySnapshot())
        }
    }

    #if canImport(SwiftUI)
    @available(macOS 11.0, iOS 14.0, *)
    func testCardViewVisualStatesCallbacksAndErrorBanner() {
        let compactCard = MoveHistoryDensityCardView(
            snapshot: MoveHistoryDensitySnapshot(layoutMode: .compact)
        )
        XCTAssertEqual(compactCard.visualState, .compact)
        _ = compactCard.body

        let standardCard = MoveHistoryDensityCardView(
            snapshot: MoveHistoryDensitySnapshot(layoutMode: .standard)
        )
        XCTAssertEqual(standardCard.visualState, .standard)
        _ = standardCard.body

        var selectedMode: MoveHistoryLayoutMode?
        var selectedMax: Int?
        var toggledArrows = false
        let detailedCard = MoveHistoryDensityCardView(
            snapshot: MoveHistoryDensitySnapshot(layoutMode: .detailed, maxVisibleEntries: 20, showDirectionArrows: true),
            onSelectLayoutMode: { selectedMode = $0 },
            onSelectMaxEntries: { selectedMax = $0 },
            onToggleDirectionArrows: { toggledArrows = true }
        )
        XCTAssertEqual(detailedCard.visualState, .detailed)
        XCTAssertTrue(detailedCard.accessibilitySummary.contains("Direction arrows shown"))
        detailedCard.onSelectLayoutMode?(.compact)
        detailedCard.onSelectMaxEntries?(5)
        detailedCard.onToggleDirectionArrows?()
        XCTAssertEqual(selectedMode, .compact)
        XCTAssertEqual(selectedMax, 5)
        XCTAssertTrue(toggledArrows)
        _ = detailedCard.body

        var didReset = false
        let errorBanner = MoveHistoryDensityErrorBannerView(error: .corruptedData, onReset: { didReset = true })
        errorBanner.onReset?()
        XCTAssertTrue(didReset)
        _ = errorBanner.body
    }
    #endif

    func testSaveFailureSetsLastErrorAndPreservesSnapshot() {
        final class FailingSaveMoveHistoryDensityStore: MoveHistoryDensityStore {
            private(set) var clearCount = 0
            private let snapshot = MoveHistoryDensitySnapshot()

            func load() throws -> MoveHistoryDensitySnapshot {
                snapshot
            }

            func save(_ snapshot: MoveHistoryDensitySnapshot) throws {
                throw MoveHistoryDensityError.saveFailed
            }

            func clear() {
                clearCount += 1
            }
        }

        let store = FailingSaveMoveHistoryDensityStore()
        let controller = MoveHistoryDensityController(store: store)
        let original = controller.snapshot

        XCTAssertFalse(controller.selectLayoutMode(.detailed))
        XCTAssertEqual(controller.lastError, .saveFailed)
        XCTAssertEqual(controller.snapshot, original)

        controller.reset()
        XCTAssertEqual(store.clearCount, 1)
        XCTAssertNil(controller.lastError)
        XCTAssertEqual(controller.snapshot, MoveHistoryDensitySnapshot())
    }
}
