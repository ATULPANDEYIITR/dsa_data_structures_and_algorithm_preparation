#!/usr/bin/env python3
"""
Knapsack and Subset Sum Toolkit

Implements:
1. 0/1 Knapsack
2. Subset Sum
3. Equal Partition
4. Minimum Subset Sum Difference
5. Target Sum

All algorithms use dynamic programming with input validation.
"""

from typing import List, Dict, Any


def validate_numbers(numbers: List[int]) -> None:
    if not isinstance(numbers, list):
        raise TypeError("Input must be a list.")
    if any(type(x) is not int or x < 0 for x in numbers):
        raise ValueError("All numbers must be non-negative integers.")


def knapsack_01(weights: List[int], values: List[int],
                capacity: int) -> Dict[str, Any]:
    if len(weights) != len(values):
        raise ValueError("Weights and values must have equal lengths.")
    validate_numbers(weights)

    if any(type(v) is not int or v < 0 for v in values):
        raise ValueError("Values must be non-negative integers.")
    if type(capacity) is not int or capacity < 0:
        raise ValueError("Capacity must be a non-negative integer.")

    n = len(weights)
    dp = [0] * (capacity + 1)
    decisions = [[False] * (capacity + 1) for _ in range(n)]

    for i in range(n):
        weight, value = weights[i], values[i]

        for current_capacity in range(capacity, weight - 1, -1):
            candidate = dp[current_capacity - weight] + value

            if candidate > dp[current_capacity]:
                dp[current_capacity] = candidate
                decisions[i][current_capacity] = True

    selected = []
    remaining = capacity

    for i in range(n - 1, -1, -1):
        if decisions[i][remaining]:
            selected.append(i)
            remaining -= weights[i]

    selected.reverse()

    return {
        "maximum_value": dp[capacity],
        "selected_indices": selected,
        "selected_weights": [weights[i] for i in selected],
        "selected_values": [values[i] for i in selected],
        "total_weight": sum(weights[i] for i in selected)
    }


def subset_sum(numbers: List[int], target: int) -> Dict[str, Any]:
    validate_numbers(numbers)

    if type(target) is not int or target < 0:
        raise ValueError("Target must be a non-negative integer.")

    if target > sum(numbers):
        return {"exists": False, "selected_indices": []}

    reachable = [False] * (target + 1)
    reachable[0] = True

    parent = [None] * (target + 1)

    for i, number in enumerate(numbers):
        for current in range(target, number - 1, -1):
            if not reachable[current] and reachable[current - number]:
                reachable[current] = True
                parent[current] = (current - number, i)

    if not reachable[target]:
        return {"exists": False, "selected_indices": []}

    selected = []
    current = target

    while current > 0:
        previous, index = parent[current]
        selected.append(index)
        current = previous

    selected.reverse()

    return {
        "exists": True,
        "selected_indices": selected,
        "selected_values": [numbers[i] for i in selected],
        "sum": target
    }


def equal_partition(numbers: List[int]) -> Dict[str, Any]:
    validate_numbers(numbers)

    total = sum(numbers)

    if total % 2 != 0:
        return {"can_partition": False, "partition": None}

    result = subset_sum(numbers, total // 2)

    if not result["exists"]:
        return {"can_partition": False, "partition": None}

    selected = set(result["selected_indices"])
    first = [numbers[i] for i in range(len(numbers)) if i in selected]
    second = [numbers[i] for i in range(len(numbers)) if i not in selected]

    return {
        "can_partition": True,
        "partition": [first, second]
    }


def minimum_subset_difference(numbers: List[int]) -> Dict[str, Any]:
    validate_numbers(numbers)

    total = sum(numbers)
    half = total // 2

    reachable = [False] * (half + 1)
    reachable[0] = True

    for number in numbers:
        for current in range(half, number - 1, -1):
            reachable[current] |= reachable[current - number]

    best = max(i for i, exists in enumerate(reachable) if exists)

    return {
        "minimum_difference": total - 2 * best,
        "subset_sum": best
    }


def target_sum(numbers: List[int], target: int) -> Dict[str, Any]:
    validate_numbers(numbers)

    if type(target) is not int:
        raise ValueError("Target must be an integer.")

    total = sum(numbers)

    if abs(target) > total or (total + target) % 2 != 0:
        return {"ways": 0}

    required = (total + target) // 2

    dp = [0] * (required + 1)
    dp[0] = 1

    for number in numbers:
        for current in range(required, number - 1, -1):
            dp[current] += dp[current - number]

    return {"ways": dp[required]}


def main():
    print("KNAPSACK AND SUBSET SUM TOOLKIT")

    weights = [1, 3, 4, 5]
    values = [1, 4, 5, 7]
    capacity = 7

    print("\n1. 0/1 Knapsack")
    print(knapsack_01(weights, values, capacity))

    numbers = [3, 34, 4, 12, 5, 2]

    print("\n2. Subset Sum")
    print(subset_sum(numbers, 9))

    print("\n3. Equal Partition")
    print(equal_partition([1, 5, 11, 5]))

    print("\n4. Minimum Subset Difference")
    print(minimum_subset_difference([1, 6, 11, 5]))

    print("\n5. Target Sum")
    print(target_sum([1, 1, 1, 1, 1], 3))


if __name__ == "__main__":
    main()
