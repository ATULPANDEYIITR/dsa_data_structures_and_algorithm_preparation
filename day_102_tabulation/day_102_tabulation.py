#!/usr/bin/env python3
"""
Bottom-Up Dynamic Programming: 1D Practice Lab

Learning progression:
1. Recursive solutions
2. Memoization (top-down DP)
3. Tabulation (bottom-up DP)
4. Space-optimized tabulation

Problems:
- Fibonacci Number
- Climbing Stairs
- Min Cost Climbing Stairs
- House Robber
- Coin Change (minimum coins)

Run:
    python tabulation.py
"""

from __future__ import annotations

from dataclasses import dataclass
from enum import Enum
from functools import lru_cache
from math import inf
from time import perf_counter
from typing import Callable, Sequence


class Operation(Enum):
    SUM = "sum"
    MIN = "min"
    MAX = "max"


@dataclass(frozen=True)
class Choice:
    dependencies: tuple[tuple[int, int], ...]


@dataclass
class DPProblem:
    name: str
    size: int
    base_cases: dict[int, int | float]
    operation: Operation
    choices: Callable[[int], list[Choice]]

    def validate(self) -> None:
        if self.size < 0:
            raise ValueError("Problem size cannot be negative.")

        for index in self.base_cases:
            if not 0 <= index <= self.size:
                raise ValueError("Invalid base-case index.")

        if not self.base_cases:
            raise ValueError("At least one base case is required.")

        for index in range(self.size + 1):
            if index not in self.base_cases:
                for choice in self.choices(index):
                    if not choice.dependencies:
                        raise ValueError("Empty recurrence choice.")

                    for previous, _ in choice.dependencies:
                        if previous < 0 or previous >= index:
                            raise ValueError(
                                "Dependencies must refer to earlier states."
                            )

    def evaluate(self, index: int, values: dict[int, int | float]):
        candidates = [
            sum(values[previous] + increment
                for previous, increment in choice.dependencies)
            for choice in self.choices(index)
        ]

        if not candidates:
            return inf if self.operation == Operation.MIN else 0

        if self.operation == Operation.SUM:
            return sum(candidates)
        if self.operation == Operation.MIN:
            return min(candidates)
        return max(candidates)


def recursive(problem: DPProblem, index: int) -> int | float:
    """Plain recursion without caching."""
    problem.validate()

    if index in problem.base_cases:
        return problem.base_cases[index]

    values = {}

    def solve(i: int):
        if i in problem.base_cases:
            return problem.base_cases[i]

        candidates = [
            sum(solve(previous) + increment
                for previous, increment in choice.dependencies)
            for choice in problem.choices(i)
        ]

        if problem.operation == Operation.SUM:
            return sum(candidates)
        if problem.operation == Operation.MIN:
            return min(candidates)
        return max(candidates)

    return solve(index)


def memoized(problem: DPProblem, index: int) -> int | float:
    """Top-down DP using a cache."""
    problem.validate()

    @lru_cache(maxsize=None)
    def solve(i: int):
        if i in problem.base_cases:
            return problem.base_cases[i]

        candidates = [
            sum(solve(previous) + increment
                for previous, increment in choice.dependencies)
            for choice in problem.choices(i)
        ]

        if problem.operation == Operation.SUM:
            return sum(candidates)
        if problem.operation == Operation.MIN:
            return min(candidates)
        return max(candidates)

    return solve(index)


def tabulated(problem: DPProblem) -> list[int | float]:
    """
    Bottom-up DP.

    Build the solution from smaller states toward larger states.
    Each state is calculated only after its dependencies.
    """
    problem.validate()

    dp = [inf] * (problem.size + 1)

    for index, value in problem.base_cases.items():
        dp[index] = value

    for i in range(problem.size + 1):
        if i in problem.base_cases:
            continue

        dp[i] = problem.evaluate(
            i,
            {j: dp[j] for j in range(i)}
        )

    return dp


def fibonacci_problem(n: int) -> DPProblem:
    return DPProblem(
        "Fibonacci",
        n,
        {0: 0, 1: 1} if n >= 1 else {0: 0},
        Operation.SUM,
        lambda i: [
            Choice(((i - 1, 0), (i - 2, 0)))
        ]
    )


def climbing_stairs_problem(n: int) -> DPProblem:
    return DPProblem(
        "Climbing Stairs",
        n,
        {0: 1, 1: 1} if n >= 1 else {0: 1},
        Operation.SUM,
        lambda i: [
            Choice(((i - 1, 0), (i - 2, 0)))
        ]
    )


def min_cost_problem(cost: Sequence[int]) -> DPProblem:
    if any(not isinstance(x, int) or isinstance(x, bool) or x < 0
           for x in cost):
        raise ValueError("Costs must be non-negative integers.")

    n = len(cost)

    return DPProblem(
        "Min Cost Climbing Stairs",
        n,
        {0: 0, 1: 0},
        Operation.MIN,
        lambda i: [
            Choice(((i - 1, cost[i - 1]),)),
            Choice(((i - 2, cost[i - 2]),))
        ]
    )


def house_robber_problem(nums: Sequence[int]) -> DPProblem:
    if any(not isinstance(x, int) or isinstance(x, bool) or x < 0
           for x in nums):
        raise ValueError("House values must be non-negative integers.")

    n = len(nums)
    base = {0: 0}
    if n >= 1:
        base[1] = nums[0]

    return DPProblem(
        "House Robber",
        n,
        base,
        Operation.MAX,
        lambda i: [
            Choice(((i - 1, 0),)),
            Choice(((i - 2, nums[i - 1]),))
        ]
    )


def coin_change_problem(coins: Sequence[int], amount: int) -> DPProblem:
    if amount < 0:
        raise ValueError("Amount cannot be negative.")

    if not coins:
        if amount == 0:
            return DPProblem(
                "Coin Change", 0, {0: 0}, Operation.MIN, lambda i: []
            )
        raise ValueError("At least one coin denomination is required.")

    if any(not isinstance(c, int) or isinstance(c, bool) or c <= 0
           for c in coins):
        raise ValueError("Coin denominations must be positive integers.")

    denominations = tuple(sorted(set(coins)))

    return DPProblem(
        "Coin Change",
        amount,
        {0: 0},
        Operation.MIN,
        lambda i: [
            Choice(((i - coin, 1),))
            for coin in denominations if coin <= i
        ]
    )


def fibonacci_optimized(n: int) -> int:
    """O(1) auxiliary-space bottom-up Fibonacci."""
    if n < 0:
        raise ValueError("n cannot be negative.")

    previous, current = 0, 1

    for _ in range(n):
        previous, current = current, previous + current

    return previous


def climbing_stairs_optimized(n: int) -> int:
    """O(1) auxiliary-space climbing stairs."""
    if n < 0:
        raise ValueError("n cannot be negative.")

    previous, current = 1, 1

    for _ in range(n):
        previous, current = current, previous + current

    return previous


def solve_and_report(problem: DPProblem, target: int | None = None) -> None:
    problem.validate()
    target = problem.size if target is None else target

    if not 0 <= target <= problem.size:
        raise ValueError("Target is outside the DP table.")

    start = perf_counter()
    memo_result = memoized(problem, target)
    memo_time = perf_counter() - start

    start = perf_counter()
    table = tabulated(problem)
    table_time = perf_counter() - start

    bottom_result = table[target]

    assert memo_result == bottom_result, (
        f"Mismatch in {problem.name}: memo={memo_result}, "
        f"tabulation={bottom_result}"
    )

    print(f"\n{problem.name}")
    print("-" * 48)
    print(f"Target state:       {target}")
    print(f"Memoized result:    {memo_result}")
    print(f"Tabulated result:   {bottom_result}")
    print(f"Memoized time:      {memo_time:.8f} seconds")
    print(f"Tabulation time:    {table_time:.8f} seconds")
    print(f"DP table:           {table}")

    if bottom_result == inf:
        print("Status:             Unreachable")
    else:
        print("Status:             Successfully computed")


def run_examples() -> None:
    print("=" * 60)
    print("BOTTOM-UP DYNAMIC PROGRAMMING")
    print("=" * 60)

    # 1. Fibonacci
    fibonacci = fibonacci_problem(10)
    print("\nFibonacci recursive:", recursive(fibonacci, 10))
    solve_and_report(fibonacci)
    print("Fibonacci optimized:", fibonacci_optimized(10))

    # 2. Climbing stairs
    stairs = climbing_stairs_problem(8)
    print("\nStairs recursive:", recursive(stairs, 8))
    solve_and_report(stairs)
    print("Stairs optimized:", climbing_stairs_optimized(8))

    # 3. Minimum climbing cost
    cost = [10, 15, 20]
    solve_and_report(min_cost_problem(cost))

    # 4. House robber
    houses = [2, 7, 9, 3, 1]
    solve_and_report(house_robber_problem(houses))

    # 5. Coin change
    coins = [1, 2, 5]
    amount = 11
    solve_and_report(coin_change_problem(coins, amount))

    # Unreachable coin-change state
    solve_and_report(coin_change_problem([2, 4], 7))

    # Empty input edge cases
    solve_and_report(house_robber_problem([]))
    solve_and_report(min_cost_problem([]))

    print("\nAll demonstration cases completed.")


def run_tests() -> None:
    assert fibonacci_optimized(0) == 0
    assert fibonacci_optimized(10) == 55

    assert climbing_stairs_optimized(0) == 1
    assert climbing_stairs_optimized(5) == 8

    assert tabulated(min_cost_problem([10, 15, 20]))[-1] == 15
    assert tabulated(house_robber_problem([2, 7, 9, 3, 1]))[-1] == 12
    assert tabulated(coin_change_problem([1, 2, 5], 11))[-1] == 3
    assert tabulated(coin_change_problem([2, 4], 7))[-1] == inf
    assert tabulated(house_robber_problem([]))[-1] == 0

    try:
        coin_change_problem([0, 1], 5)
        raise AssertionError("Invalid coin denomination was accepted.")
    except ValueError:
        pass

    try:
        fibonacci_problem(-1)
        raise AssertionError("Negative problem size was accepted.")
    except ValueError:
        pass

    print("All assertions passed.")


if __name__ == "__main__":
    run_tests()
    run_examples()
