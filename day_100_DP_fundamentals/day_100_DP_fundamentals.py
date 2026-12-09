#!/usr/bin/env python3
"""
Dynamic Programming Fundamentals

Demonstrates:
- Overlapping subproblems
- Optimal substructure
- State representation
- State transitions
- Base cases
- Recursion versus dynamic programming
- Memoization (top-down)
- Tabulation (bottom-up)
- Fibonacci numbers
- Minimum coin change
- 0/1 Knapsack optimization
- Grid path counting

Run: python dp_fundamentals.py
"""

from dataclasses import dataclass
from functools import lru_cache
from typing import Optional


class DPError(ValueError):
    """Raised when dynamic programming inputs are invalid."""


@dataclass(frozen=True)
class DPResult:
    value: int
    states_evaluated: int
    algorithm: str


def validate_non_negative(value: int, name: str) -> None:
    if isinstance(value, bool) or not isinstance(value, int):
        raise DPError(f"{name} must be an integer")
    if value < 0:
        raise DPError(f"{name} cannot be negative")


def recursive_fibonacci(n: int) -> int:
    """Naive recursion. Exponential time due to repeated subproblems."""
    validate_non_negative(n, "n")

    if n > 35:
        raise DPError("Naive recursion is restricted to n <= 35")

    if n <= 1:
        return n

    return recursive_fibonacci(n - 1) + recursive_fibonacci(n - 2)


def fibonacci_memoized(n: int) -> DPResult:
    """Top-down dynamic programming using memoization."""
    validate_non_negative(n, "n")

    @lru_cache(maxsize=None)
    def solve(state: int) -> int:
        if state <= 1:
            return state

        return solve(state - 1) + solve(state - 2)

    value = solve(n)

    return DPResult(
        value=value,
        states_evaluated=solve.cache_info().currsize,
        algorithm="Top-down memoization",
    )


def fibonacci_tabulated(n: int) -> DPResult:
    """Bottom-up dynamic programming using tabulation."""
    validate_non_negative(n, "n")

    if n <= 1:
        return DPResult(n, n + 1, "Bottom-up tabulation")

    dp = [0] * (n + 1)
    dp[0] = 0
    dp[1] = 1

    for i in range(2, n + 1):
        dp[i] = dp[i - 1] + dp[i - 2]

    return DPResult(
        value=dp[n],
        states_evaluated=n + 1,
        algorithm="Bottom-up tabulation",
    )


def fibonacci_optimized(n: int) -> DPResult:
    """Space-optimized DP using only two previous states."""
    validate_non_negative(n, "n")

    previous, current = 0, 1

    if n == 0:
        return DPResult(0, 1, "Space-optimized DP")

    for _ in range(2, n + 1):
        previous, current = current, previous + current

    return DPResult(current, n + 1, "Space-optimized DP")


def minimum_coin_change(
    coins: list[int],
    amount: int
) -> Optional[DPResult]:
    """
    Find the minimum number of coins needed to make an amount.

    State:
        dp[x] = minimum coins needed to make amount x.

    Transition:
        dp[x] = min(dp[x - coin] + 1)

    Base case:
        dp[0] = 0.
    """
    validate_non_negative(amount, "amount")

    if not coins:
        raise DPError("At least one coin denomination is required")

    if any(
        isinstance(c, bool) or not isinstance(c, int) or c <= 0
        for c in coins
    ):
        raise DPError("Coin denominations must be positive integers")

    coins = sorted(set(coins))

    infinity = amount + 1
    dp = [infinity] * (amount + 1)
    dp[0] = 0

    for current_amount in range(1, amount + 1):
        for coin in coins:
            if coin > current_amount:
                break

            previous = dp[current_amount - coin]

            if previous != infinity:
                dp[current_amount] = min(
                    dp[current_amount],
                    previous + 1
                )

    if dp[amount] == infinity:
        return None

    return DPResult(
        dp[amount],
        len(dp),
        "Bottom-up minimum coin change",
    )


def knapsack(
    weights: list[int],
    values: list[int],
    capacity: int
) -> tuple[int, list[int]]:
    """
    Solve the 0/1 knapsack problem.

    Each item can be selected at most once.

    State:
        dp[i][w] = maximum value using the first i items
                   with capacity w.

    Transition:
        Exclude item or include item if it fits.
    """
    validate_non_negative(capacity, "capacity")

    if len(weights) != len(values):
        raise DPError("Weights and values must have equal lengths")

    if any(
        isinstance(w, bool) or not isinstance(w, int) or w <= 0
        for w in weights
    ):
        raise DPError("Weights must be positive integers")

    if any(
        isinstance(v, bool) or not isinstance(v, int) or v < 0
        for v in values
    ):
        raise DPError("Values must be non-negative integers")

    count = len(weights)

    dp = [
        [0] * (capacity + 1)
        for _ in range(count + 1)
    ]

    for i in range(1, count + 1):
        weight = weights[i - 1]
        value = values[i - 1]

        for current_capacity in range(capacity + 1):
            excluded = dp[i - 1][current_capacity]
            included = 0

            if weight <= current_capacity:
                included = (
                    value
                    + dp[i - 1][current_capacity - weight]
                )

            dp[i][current_capacity] = max(excluded, included)

    selected = []
    current_capacity = capacity

    for i in range(count, 0, -1):
        if dp[i][current_capacity] != dp[i - 1][current_capacity]:
            selected.append(i - 1)
            current_capacity -= weights[i - 1]

    selected.reverse()

    return dp[count][capacity], selected


def count_grid_paths(rows: int, columns: int) -> int:
    """
    Count paths from top-left to bottom-right.

    Allowed movements: right and down.

    State:
        dp[r][c] = paths reaching cell (r, c).

    Transition:
        dp[r][c] = dp[r-1][c] + dp[r][c-1].
    """
    validate_non_negative(rows, "rows")
    validate_non_negative(columns, "columns")

    if rows == 0 or columns == 0:
        return 0

    dp = [1] * columns

    for _ in range(1, rows):
        for column in range(1, columns):
            dp[column] += dp[column - 1]

    return dp[-1]


def demonstrate() -> None:
    print("=" * 60)
    print("DYNAMIC PROGRAMMING FUNDAMENTALS")
    print("=" * 60)

    n = 10

    print("\n1. Recursion versus Dynamic Programming")
    print(f"Naive recursive Fibonacci({n}):",
          recursive_fibonacci(n))

    print("Memoized Fibonacci:",
          fibonacci_memoized(n))

    print("Tabulated Fibonacci:",
          fibonacci_tabulated(n))

    print("Space-optimized Fibonacci:",
          fibonacci_optimized(n))

    print("\n2. Overlapping Subproblems")
    print("Fibonacci(5) recursively recalculates smaller states.")
    print("Memoization stores each calculated state for reuse.")

    print("\n3. Optimal Substructure")
    print("Minimum coins for amount 11 using [1, 2, 5]:")
    print(minimum_coin_change([1, 2, 5], 11))

    print("\n4. Unreachable Amount")
    print("Amount 3 using [2, 4]:",
          minimum_coin_change([2, 4], 3))

    print("\n5. 0/1 Knapsack")
    weights = [2, 3, 4, 5]
    values = [3, 4, 5, 8]
    capacity = 8

    maximum_value, selected_items = knapsack(
        weights,
        values,
        capacity
    )

    print("Maximum value:", maximum_value)
    print("Selected item indexes:", selected_items)
    print("Selected weights:",
          [weights[i] for i in selected_items])

    print("\n6. Grid Path Counting")
    print("Paths in a 3x4 grid:",
          count_grid_paths(3, 4))

    print("\n7. Base Cases")
    print("Fibonacci(0):", fibonacci_tabulated(0).value)
    print("Fibonacci(1):", fibonacci_tabulated(1).value)
    print("Grid paths in 1x1:", count_grid_paths(1, 1))

    print("\n8. Verification")
    assert recursive_fibonacci(10) == 55
    assert fibonacci_memoized(10).value == 55
    assert fibonacci_tabulated(10).value == 55
    assert fibonacci_optimized(10).value == 55
    assert minimum_coin_change([1, 2, 5], 11).value == 3
    assert minimum_coin_change([2, 4], 3) is None
    assert knapsack([2, 3, 4, 5], [3, 4, 5, 8], 8)[0] == 12
    assert count_grid_paths(3, 4) == 10

    print("All assertions passed.")


if __name__ == "__main__":
    try:
        demonstrate()
    except (DPError, RecursionError) as error:
        raise SystemExit(f"Execution failed: {error}")
