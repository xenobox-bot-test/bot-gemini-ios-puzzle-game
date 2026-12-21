public enum TileTransition: Equatable, Sendable {
    case slid(from: BoardPosition, to: BoardPosition, value: Int)
    case merged(from: [BoardPosition], to: BoardPosition, value: Int)
    case spawned(at: BoardPosition, value: Int)
}

public struct TileTransitionPlanner: Sendable {
    public static func planMove(cells: [[Int]], direction: MoveDirection) -> [TileTransition] {
        let size = cells.count
        var transitions: [TileTransition] = []

        for lineIndex in 0..<size {
            let entries = extractLineEntries(cells: cells, lineIndex: lineIndex, direction: direction)
            let nonZero = entries.filter { $0.value != 0 }
            var destinationOffset = 0
            var cursor = 0

            while cursor < nonZero.count {
                let first = nonZero[cursor]
                let destination = boardPosition(lineIndex: lineIndex, offset: destinationOffset, size: size, direction: direction)

                if cursor + 1 < nonZero.count && nonZero[cursor + 1].value == first.value {
                    let second = nonZero[cursor + 1]
                    transitions.append(
                        .merged(
                            from: [first.position, second.position],
                            to: destination,
                            value: first.value * 2
                        )
                    )
                    cursor += 2
                } else {
                    if first.position != destination {
                        transitions.append(
                            .slid(from: first.position, to: destination, value: first.value)
                        )
                    }
                    cursor += 1
                }
                destinationOffset += 1
            }
        }

        return transitions
    }

    public static func planSpawn(at position: BoardPosition, value: Int) -> TileTransition {
        .spawned(at: position, value: value)
    }

    private struct LineEntry {
        let position: BoardPosition
        let value: Int
    }

    private static func extractLineEntries(
        cells: [[Int]],
        lineIndex: Int,
        direction: MoveDirection
    ) -> [LineEntry] {
        let size = cells.count
        return (0..<size).map { offset in
            let position = boardPosition(lineIndex: lineIndex, offset: offset, size: size, direction: direction)
            return LineEntry(position: position, value: cells[position.row][position.column])
        }
    }

    private static func boardPosition(
        lineIndex: Int,
        offset: Int,
        size: Int,
        direction: MoveDirection
    ) -> BoardPosition {
        switch direction {
        case .left:
            return BoardPosition(row: lineIndex, column: offset)
        case .right:
            return BoardPosition(row: lineIndex, column: size - 1 - offset)
        case .up:
            return BoardPosition(row: offset, column: lineIndex)
        case .down:
            return BoardPosition(row: size - 1 - offset, column: lineIndex)
        }
    }
}
