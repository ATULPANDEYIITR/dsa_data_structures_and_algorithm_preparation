#!/usr/bin/env python3
"""
Memoization: Converting Recursive Problems into Efficient Solutions.

Implements:
1. Fibonacci numbers
2. Climbing stairs
3. Grid path counting
4. Top-down recursive memoization
5. Bottom-up dynamic programming
6. Cache inspection and performance measurement
7. Input validation and edge-case testing

Python 3.10+
"""

from __future__ import annotations

from dataclasses import dataclass, field
from functools import wraps
from time import perf_counter
from typing import Callable, TypeVar, Any
from collections.abc import Hashable


T = TypeVar("T")


# ---------------------------------------------------------
# 1. Validation
# ---------------------------------------------------------

def validate_non_negative_integer(value: int, name: str = "n") -> None:
    if isinstance(value, bool) or not isinstance(value, int):
        raise TypeError(f"{name} must be an integer")

    if value < 0:
        raise ValueError(f"{name} cannot be negative")


# ---------------------------------------------------------
# 2. Memoization statistics
# ---------------------------------------------------------

@dataclass
class CacheStatistics:
    hits: int = 0
    misses: int = 0

    @property
    def total_requests(self) -> int:
        return self.hits + self.misses

    def display(self) -> str:
        return (
            f"Hits={self.hits}, "
            f"Misses={self.misses}, "
            f"Requests={self.total_requests}"
        )


# ---------------------------------------------------------
# 3. Reusable memoization decorator
# ---------------------------------------------------------

def memoize(function: Callable[..., T]) -> Callable[..., T]:
    cache: dict[tuple[Hashable, ...], T] = {}
    statistics = CacheStatistics()

    @wraps(function)
    def wrapper(*args: Any) -> T:
        try:
            key = tuple(args)
            hash(key)
        except TypeError as exc:
            raise TypeError("Memoization arguments must be hashable") from exc

        if key in cache:
            statistics.hits += 1
            return cache[key]

        statistics.misses += 1
        result = function(*args)
        cache[key] = result
        return result

    wrapper.cache = cache
    wrapper.statistics = statistics
    wrapper.clear_cache = lambda: (
        cache.clear(),
        setattr(statistics, "hits", 0),
        setattr(statistics, "misses", 0),
    )

    return wrapper


# ---------------------------------------------------------
# 4. Fibonacci: Recursive baseline
# ---------------------------------------------------------

def fibonacci_recursive(n: int) -> int:
    validate_non_negative_integer(n)

    if n <= 1:
        return n

    return fibonacci_recursive(n - 1) + fibonacci_recursive(n - 2)


# ---------------------------------------------------------
# 5. Fibonacci: Top-down memoization
# ---------------------------------------------------------

@memoize
def fibonacci_memoized(n: int) -> int:
    validate_non_negative_integer(n)

    if n <= 1:
        return n

    return fibonacci_memoized(n - 1) + fibonacci_memoized(n - 2)


# ---------------------------------------------------------
# 6. Fibonacci: Bottom-up dynamic programming
# ---------------------------------------------------------

def fibonacci_tabulated(n: int) -> int:
    validate_non_negative_integer(n)

    if n <= 1:
        return n

    previous, current = 0, 1

    for _ in range(2, n + 1):
        previous, current = current, previous + current

    return current


# ---------------------------------------------------------
# 7. Climbing stairs
# ---------------------------------------------------------

def climbing_stairs_recursive(n: int) -> int:
    """
    Each move can cover one or two stairs.
    Returns the number of distinct ways to reach stair n.
    """

    validate_non_negative_integer(n)

    if n <= 1:
        return 1

    return (
        climbing_stairs_recursive(n - 1)
        + climbing_stairs_recursive(n - 2)
    )


@memoize
def climbing_stairs_memoized(n: int) -> int:
    validate_non_negative_integer(n)

    if n <= 1:
        return 1

    return (
        climbing_stairs_memoized(n - 1)
        + climbing_stairs_memoized(n - 2)
    )


def climbing_stairs_tabulated(n: int) -> int:
    validate_non_negative_integer(n)

    if n <= 1:
        return 1

    previous, current = 1, 1

    for _ in range(2, n + 1):
        previous, current = current, previous + current

    return current


# ---------------------------------------------------------
# 8. Climbing stairs with arbitrary allowed steps
# ---------------------------------------------------------

def count_stair_ways(n: int, steps: tuple[int, ...] = (1, 2)) -> int:
    validate_non_negative_integer(n)

    if not steps:
        raise ValueError("At least one step size is required")

    if any(
        isinstance(step, bool) or not isinstance(step, int) or step <= 0
        for step in steps
    ):
        raise ValueError("Step sizes must be positive integers")

    if len(set(steps)) != len(steps):
        raise ValueError("Duplicate step sizes are not allowed")

    allowed_steps = tuple(sorted(steps))
    cache: dict[int, int] = {0: 1}

    def solve(position: int) -> int:
        if position in cache:
            return cache[position]

        total = 0

        for step in allowed_steps:
            if position >= step:
                total += solve(position - step)

        cache[position] = total
        return total

    return solve(n)


# ---------------------------------------------------------
# 9. Grid path counting
# ---------------------------------------------------------

@dataclass
class GridPathSolver:
    rows: int
    columns: int
    blocked: set[tuple[int, int]] = field(default_factory=set)
    cache: dict[tuple[int, int], int] = field(default_factory=dict)

    def __post_init__(self) -> None:
        validate_non_negative_integer(self.rows, "rows")
        validate_non_negative_integer(self.columns, "columns")

        if self.rows == 0 or self.columns == 0:
            raise ValueError("Grid dimensions must be positive")

        for cell in self.blocked:
            if (
                not isinstance(cell, tuple)
                or len(cell) != 2
                or any(
                    isinstance(x, bool) or not isinstance(x, int)
                    for x in cell
                )
            ):
                raise ValueError("Blocked cells must contain integer coordinates")

            row, column = cell

            if not (
                0 <= row < self.rows
                and 0 <= column < self.columns
            ):
                raise ValueError(f"Blocked cell outside grid: {cell}")

    def solve(self, row: int = 0, column: int = 0) -> int:
        if not (
            0 <= row < self.rows
            and 0 <= column < self.columns
        ):
            return 0

        if (row, column) in self.blocked:
            return 0

        if (row, column) == (self.rows - 1, self.columns - 1):
            return 1

        state = (row, column)

        if state in self.cache:
            return self.cache[state]

        # Movement is restricted to right and down.
        result = (
            self.solve(row + 1, column)
            + self.solve(row, column + 1)
        )

        self.cache[state] = result
        return result


# ---------------------------------------------------------
# 10. Grid paths: Bottom-up implementation
# ---------------------------------------------------------

def grid_paths_tabulated(
    rows: int,
    columns: int,
    blocked: set[tuple[int, int]] | None = None,
) -> int:

    validate_non_negative_integer(rows, "rows")
    validate_non_negative_integer(columns, "columns")

    if rows == 0 or columns == 0:
        raise ValueError("Grid dimensions must be positive")

    blocked = blocked or set()

    for cell in blocked:
        if (
            not isinstance(cell, tuple)
            or len(cell) != 2
            or any(
                isinstance(x, bool) or not isinstance(x, int)
                for x in cell
            )
        ):
            raise ValueError("Invalid blocked cell")

        r, c = cell

        if not (0 <= r < rows and 0 <= c < columns):
            raise ValueError("Blocked cell outside grid")

    dp = [[0] * columns for _ in range(rows)]

    for row in range(rows):
        for column in range(columns):

            if (row, column) in blocked:
                continue

            if row == 0 and column == 0:
                dp[row][column] = 1
                continue

            from_top = dp[row - 1][column] if row > 0 else 0
            from_left = dp[row][column - 1] if column > 0 else 0

            dp[row][column] = from_top + from_left

    return dp[-1][-1]


# ---------------------------------------------------------
# 11. Performance measurement
# ---------------------------------------------------------

def measure(
    name: str,
    function: Callable[..., Any],
    *args: Any,
) -> Any:

    start = perf_counter()

    result = function(*args)

    elapsed = perf_counter() - start

    print(f"{name:<32} Result={result:<20} Time={elapsed:.8f}s")

    return result


# ---------------------------------------------------------
# 12. Demonstration
# ---------------------------------------------------------

def demonstrate_fibonacci() -> None:
    print("\n========== FIBONACCI ==========")

    n = 35

    fibonacci_memoized.clear_cache()

    measure("Recursive Fibonacci", fibonacci_recursive, 10)
    measure("Memoized Fibonacci", fibonacci_memoized, n)
    measure("Tabulated Fibonacci", fibonacci_tabulated, n)

    print("Memoization:", fibonacci_memoized.statistics.display())

    assert fibonacci_memoized(n) == fibonacci_tabulated(n)
    assert fibonacci_memoized(0) == 0
    assert fibonacci_memoized(1) == 1


def demonstrate_climbing_stairs() -> None:
    print("\n========== CLIMBING STAIRS ==========")

    n = 30

    climbing_stairs_memoized.clear_cache()

    measure("Recursive climbing stairs", climbing_stairs_recursive, 10)
    measure("Memoized climbing stairs", climbing_stairs_memoized, n)
    measure("Tabulated climbing stairs", climbing_stairs_tabulated, n)

    print("Memoization:", climbing_stairs_memoized.statistics.display())

    print(
        "Steps (1, 2, 3), stairs 5:",
        count_stair_ways(5, (1, 2, 3)),
    )

    assert climbing_stairs_memoized(n) == climbing_stairs_tabulated(n)
    assert count_stair_ways(0) == 1
    assert count_stair_ways(3) == 3


def demonstrate_grid_paths() -> None:
    print("\n========== GRID PATHS ==========")

    solver = GridPathSolver(
        rows=5,
        columns=5,
        blocked={(1, 2), (2, 2)},
    )

    result = solver.solve()

    print("Memoized paths:", result)
    print("Cached states:", len(solver.cache))

    tabulated_result = grid_paths_tabulated(
        5,
        5,
        {(1, 2), (2, 2)},
    )

    print("Tabulated paths:", tabulated_result)

    assert result == tabulated_result

    assert grid_paths_tabulated(1, 1) == 1
    assert grid_paths_tabulated(2, 2, {(0, 0)}) == 0


# ---------------------------------------------------------
# 13. Automated edge-case tests
# ---------------------------------------------------------

def run_tests() -> None:
    print("\n========== VALIDATION TESTS ==========")

    assert fibonacci_tabulated(0) == 0
    assert fibonacci_tabulated(10) == 55

    assert climbing_stairs_tabulated(0) == 1
    assert climbing_stairs_tabulated(5) == 8

    assert grid_paths_tabulated(3, 3) == 6

    assert count_stair_ways(5, (1, 2, 3)) == 13

    try:
        fibonacci_memoized(-1)
        raise AssertionError("Negative input was accepted")
    except ValueError:
        print("PASS: Negative Fibonacci input rejected")

    try:
        fibonacci_memoized(2.5)
        raise AssertionError("Non-integer input was accepted")
    except TypeError:
        print("PASS: Non-integer input rejected")

    try:
        count_stair_ways(5, (0, 1))
        raise AssertionError("Invalid step size was accepted")
    except ValueError:
        print("PASS: Invalid step size rejected")

    try:
        GridPathSolver(3, 3, {(5, 5)})
        raise AssertionError("Out-of-range blocked cell accepted")
    except ValueError:
        print("PASS: Invalid blocked cell rejected")

    print("All tests passed.")


# ---------------------------------------------------------
# 14. Application entry point
# ---------------------------------------------------------

def main() -> None:
    demonstrate_fibonacci()
    demonstrate_climbing_stairs()
    demonstrate_grid_paths()
    run_tests()

    print("\n========== COMPLETED ==========")


if __name__ == "__main__":
    main()
