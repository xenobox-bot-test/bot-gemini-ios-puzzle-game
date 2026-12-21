import XCTest
@testable import PuzzleGameCore

final class TileTransitionAndSwipeTests: XCTestCase {
    func testSwipeMapperIgnoresVectorBelowMinimumDistance() {
        let mapper = SwipeGestureMapper(minimumDistance: 30)

        XCTAssertNil(mapper.direction(for: SwipeVector(dx: 29, dy: 0)))
        XCTAssertNil(mapper.direction(for: SwipeVector(dx: 0, dy: -29)))
        XCTAssertNil(mapper.direction(for: SwipeVector(dx: 10, dy: 15)))
    }

    func testSwipeMapperIgnoresAmbiguousDiagonalVector() {
        let mapper = SwipeGestureMapper(minimumDistance: 20, axisDominanceRatio: 1.25)

        XCTAssertNil(mapper.direction(for: SwipeVector(dx: 40, dy: 38)))
        XCTAssertNil(mapper.direction(for: SwipeVector(dx: -50, dy: 45)))
    }

    func testSwipeMapperResolvesAllFourCardinalDirections() {
        let mapper = SwipeGestureMapper(minimumDistance: 20, axisDominanceRatio: 1.2)

        XCTAssertEqual(mapper.direction(for: SwipeVector(dx: 60, dy: 5)), .right)
        XCTAssertEqual(mapper.direction(for: SwipeVector(dx: -60, dy: -5)), .left)
        XCTAssertEqual(mapper.direction(for: SwipeVector(dx: 4, dy: 60)), .up)
        XCTAssertEqual(mapper.direction(for: SwipeVector(dx: -4, dy: -60)), .down)
    }

    func testSwipeMapperSupportsInvertedVerticalAxis() {
        let mapper = SwipeGestureMapper(minimumDistance: 20, invertedVerticalAxis: true)

        XCTAssertEqual(mapper.direction(for: SwipeVector(dx: 0, dy: -50)), .up)
        XCTAssertEqual(mapper.direction(for: SwipeVector(dx: 0, dy: 50)), .down)
    }

    func testTileTransitionPlannerProducesSlideEvents() {
        let cells = [
            [0, 2, 0, 4],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]

        let transitions = TileTransitionPlanner.planMove(cells: cells, direction: .left)

        XCTAssertEqual(transitions, [
            .slid(from: BoardPosition(row: 0, column: 1), to: BoardPosition(row: 0, column: 0), value: 2),
            .slid(from: BoardPosition(row: 0, column: 3), to: BoardPosition(row: 0, column: 1), value: 4)
        ])
    }

    func testTileTransitionPlannerProducesMergeEventsForFourEqualTiles() {
        let cells = [
            [2, 2, 2, 2],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]

        let transitions = TileTransitionPlanner.planMove(cells: cells, direction: .left)

        XCTAssertEqual(transitions, [
            .merged(
                from: [BoardPosition(row: 0, column: 0), BoardPosition(row: 0, column: 1)],
                to: BoardPosition(row: 0, column: 0),
                value: 4
            ),
            .merged(
                from: [BoardPosition(row: 0, column: 2), BoardPosition(row: 0, column: 3)],
                to: BoardPosition(row: 0, column: 1),
                value: 4
            )
        ])
    }

    func testTileTransitionPlannerSkipsStationaryTiles() {
        let cells = [
            [2, 4, 8, 16],
            [0, 0, 0, 0],
            [0, 0, 0, 0],
            [0, 0, 0, 0]
        ]

        let transitions = TileTransitionPlanner.planMove(cells: cells, direction: .left)

        XCTAssertTrue(transitions.isEmpty)
    }

    func testTileTransitionPlannerVerticalMoveAndSpawn() {
        let cells = [
            [4, 0, 0, 0],
            [0, 0, 0, 0],
            [4, 0, 0, 0],
            [0, 0, 0, 0]
        ]

        let moveTransitions = TileTransitionPlanner.planMove(cells: cells, direction: .down)
        XCTAssertEqual(moveTransitions, [
            .merged(
                from: [BoardPosition(row: 2, column: 0), BoardPosition(row: 0, column: 0)],
                to: BoardPosition(row: 3, column: 0),
                value: 8
            )
        ])

        let spawn = TileTransitionPlanner.planSpawn(at: BoardPosition(row: 1, column: 2), value: 2)
        XCTAssertEqual(spawn, .spawned(at: BoardPosition(row: 1, column: 2), value: 2))
    }
}
