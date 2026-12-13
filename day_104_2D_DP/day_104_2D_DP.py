#!/usr/bin/env python3
"""
2D Dynamic Programming Toolkit

Supported problems:
1. UNIQUE_PATHS: Count paths from top-left to bottom-right.
2. MIN_PATH_COST: Find the minimum path cost.
3. MAX_COLLECTION: Find the maximum collected value.

Allowed movements: Right and Down.
"""

import sys
from typing import List, Optional


MAX_CELLS = 1_000_000


def validate_grid(grid: List[List[int]]) -> tuple[int, int]:
    if not isinstance(grid, list) or not grid:
        raise ValueError("Grid must contain at least one row.")

    if not all(isinstance(row, list) and row for row in grid):
        raise ValueError("Every row must contain at least one element.")

    rows = len(grid)
    cols = len(grid[0])

    if rows * cols > MAX_CELLS:
        raise ValueError("Grid exceeds the maximum supported size.")

    if any(len(row) != cols for row in grid):
        raise ValueError("Grid must be rectangular.")

    for row in grid:
        for value in row:
            if isinstance(value, bool) or not isinstance(value, int):
                raise ValueError("Grid values must be integers.")

    return rows, cols


def unique_paths(grid: List[List[int]]) -> int:
    """
    Count unique paths while avoiding blocked cells.

    0 = Available cell
    1 = Blocked cell

    Time: O(rows * cols)
    Space: O(cols)
    """
    rows, cols = validate_grid(grid)

    if any(value not in (0, 1) for row in grid for value in row):
        raise ValueError("Unique paths accepts only 0 and 1.")

    dp = [0] * cols
    dp[0] = 1

    for r in range(rows):
        for c in range(cols):
            if grid[r][c] == 1:
                dp[c] = 0
            elif c > 0:
                dp[c] += dp[c - 1]

    return dp[-1]


def minimum_path_cost(grid: List[List[int]]) -> Optional[int]:
    """
    Find the minimum cost path from top-left to bottom-right.

    Every cell contributes its value to the path cost.

    Time: O(rows * cols)
    Space: O(cols)
    """
    rows, cols = validate_grid(grid)

    dp = [0] * cols

    for r in range(rows):
        for c in range(cols):
            value = grid[r][c]

            if r == 0 and c == 0:
                dp[c] = value
            elif r == 0:
                dp[c] = dp[c - 1] + value
            elif c == 0:
                dp[c] += value
            else:
                dp[c] = min(dp[c], dp[c - 1]) + value

    return dp[-1]


def maximum_collection(grid: List[List[int]]) -> Optional[int]:
    """
    Find the maximum collectible value along a valid path.

    Every visited cell contributes its value.
    Negative values are supported.

    Time: O(rows * cols)
    Space: O(cols)
    """
    rows, cols = validate_grid(grid)

    dp = [0] * cols

    for r in range(rows):
        for c in range(cols):
            value = grid[r][c]

            if r == 0 and c == 0:
                dp[c] = value
            elif r == 0:
                dp[c] = dp[c - 1] + value
            elif c == 0:
                dp[c] += value
            else:
                dp[c] = max(dp[c], dp[c - 1]) + value

    return dp[-1]


def solve(mode: str, grid: List[List[int]]) -> int:
    operations = {
        "UNIQUE_PATHS": unique_paths,
        "MIN_PATH_COST": minimum_path_cost,
        "MAX_COLLECTION": maximum_collection,
    }

    if mode not in operations:
        raise ValueError(f"Unsupported operation: {mode}")

    result = operations[mode](grid)

    if result is None:
        raise ValueError("No valid path exists.")

    return result


def main() -> None:
    try:
        tokens = sys.stdin.read().split()

        if len(tokens) < 3:
            raise ValueError("Expected: MODE ROWS COLS followed by grid values.")

        mode = tokens[0].upper()
        rows = int(tokens[1])
        cols = int(tokens[2])

        if rows <= 0 or cols <= 0:
            raise ValueError("Rows and columns must be positive.")

        if rows * cols > MAX_CELLS:
            raise ValueError("Grid exceeds the maximum supported size.")

        expected = 3 + rows * cols

        if len(tokens) != expected:
            raise ValueError(
                f"Expected {rows * cols} grid values, received "
                f"{len(tokens) - 3}."
            )

        values = list(map(int, tokens[3:]))

        grid = [
            values[r * cols:(r + 1) * cols]
            for r in range(rows)
        ]

        print(solve(mode, grid))

    except (ValueError, OverflowError) as error:
        print(f"Error: {error}", file=sys.stderr)
        sys.exit(1)


if __name__ == "__main__":
    main()
