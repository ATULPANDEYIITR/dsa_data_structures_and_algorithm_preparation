#!/usr/bin/env python3
"""
1D Dynamic Programming Practice
Problems:
1. Fibonacci
2. Climbing Stairs
3. House Robber
4. Maximum Non-Adjacent Sum

Input:
    python solution.py

The program runs built-in test cases and supports interactive input.
"""

from typing import List, Tuple


def validate_integer(value: int, name: str, minimum: int = 0) -> None:
    if isinstance(value, bool) or not isinstance(value, int):
        raise TypeError(f"{name} must be an integer.")
    if value < minimum:
        raise ValueError(f"{name} must be at least {minimum}.")


def fibonacci(n: int) -> int:
    """Return the nth Fibonacci number using O(1) space."""
    validate_integer(n, "n")

    previous, current = 0, 1

    for _ in range(n):
        previous, current = current, previous + current

    return previous


def climbing_stairs(n: int) -> int:
    """Count ways to climb n stairs using steps of 1 or 2."""
    validate_integer(n, "n")

    if n <= 1:
        return 1

    previous, current = 1, 1

    for _ in range(2, n + 1):
        previous, current = current, previous + current

    return current


def maximum_non_adjacent_sum(numbers: List[int]) -> int:
    """
    Return the maximum sum of non-adjacent elements.

    The empty selection is permitted, so negative values
    do not force a negative result.
    """
    if not isinstance(numbers, list):
        raise TypeError("numbers must be a list.")

    previous_two = 0
    previous_one = 0

    for index, value in enumerate(numbers):
        validate_integer(value, f"numbers[{index}]",
                         minimum=-(10**100))

        current = max(previous_one, previous_two + value)

        previous_two = previous_one
        previous_one = current

    return previous_one


def house_robber(houses: List[int]) -> int:
    """
    Return the maximum money that can be robbed
    without robbing adjacent houses.
    """
    if not isinstance(houses, list):
        raise TypeError("houses must be a list.")

    for index, amount in enumerate(houses):
        if isinstance(amount, bool) or not isinstance(amount, int):
            raise TypeError(f"houses[{index}] must be an integer.")
        if amount < 0:
            raise ValueError("House values cannot be negative.")

    return maximum_non_adjacent_sum(houses)


def run_tests() -> None:
    assert [fibonacci(i) for i in range(8)] == [
        0, 1, 1, 2, 3, 5, 8, 13
    ]

    assert [climbing_stairs(i) for i in range(6)] == [
        1, 1, 2, 3, 5, 8
    ]

    assert maximum_non_adjacent_sum([2, 7, 9, 3, 1]) == 12
    assert maximum_non_adjacent_sum([3, 2, 5, 10, 7]) == 15
    assert maximum_non_adjacent_sum([-5, -2, -8]) == 0
    assert maximum_non_adjacent_sum([]) == 0

    assert house_robber([1, 2, 3, 1]) == 4
    assert house_robber([2, 7, 9, 3, 1]) == 12
    assert house_robber([]) == 0
    assert house_robber([5]) == 5

    print("All tests passed.")


def main() -> None:
    run_tests()

    print("\n1D Dynamic Programming")
    print("1. Fibonacci")
    print("2. Climbing Stairs")
    print("3. House Robber")
    print("4. Maximum Non-Adjacent Sum")

    try:
        choice = input("Select problem (1-4): ").strip()

        if choice == "1":
            n = int(input("Enter n: "))
            print("Result:", fibonacci(n))

        elif choice == "2":
            n = int(input("Enter number of stairs: "))
            print("Result:", climbing_stairs(n))

        elif choice == "3":
            houses = list(map(
                int,
                input("Enter house values separated by spaces: ").split()
            ))
            print("Maximum loot:", house_robber(houses))

        elif choice == "4":
            numbers = list(map(
                int,
                input("Enter array values separated by spaces: ").split()
            ))
            print("Maximum sum:", maximum_non_adjacent_sum(numbers))

        else:
            print("Invalid selection.")

    except (ValueError, TypeError) as error:
        print(f"Input error: {error}")
    except EOFError:
        print("\nNo interactive input supplied.")


if __name__ == "__main__":
    main()
