#!/usr/bin/env python3
"""
Coin Change: Minimum Coins, Number of Combinations,
and Unbounded-Choice Dynamic Programming.

Input:
    First line: n target
    Second line: n positive coin denominations

Example:
    3 5
    1 2 5
"""

import sys


def validate_input(coins, target):
    if not isinstance(target, int) or target < 0:
        raise ValueError("Target must be a non-negative integer.")

    if not coins:
        raise ValueError("At least one coin denomination is required.")

    if any(not isinstance(c, int) or c <= 0 for c in coins):
        raise ValueError("Coin denominations must be positive integers.")

    if len(set(coins)) != len(coins):
        raise ValueError("Duplicate denominations are not allowed.")


def minimum_coins(coins, target):
    """Return the minimum number of coins needed to make target."""
    infinity = target + 1
    dp = [infinity] * (target + 1)
    dp[0] = 0

    for amount in range(1, target + 1):
        for coin in coins:
            if coin <= amount:
                dp[amount] = min(
                    dp[amount],
                    dp[amount - coin] + 1
                )

    return -1 if dp[target] == infinity else dp[target]


def count_combinations(coins, target):
    """
    Count unordered combinations.

    Each denomination is processed outside the amount loop.
    This prevents counting different coin orders separately.
    """
    dp = [0] * (target + 1)
    dp[0] = 1

    for coin in sorted(coins):
        for amount in range(coin, target + 1):
            dp[amount] += dp[amount - coin]

    return dp[target]


def count_permutations(coins, target):
    """
    Count ordered sequences.

    Amount is processed outside the denomination loop.
    """
    dp = [0] * (target + 1)
    dp[0] = 1

    for amount in range(1, target + 1):
        for coin in coins:
            if coin <= amount:
                dp[amount] += dp[amount - coin]

    return dp[target]


def main():
    try:
        first_line = sys.stdin.readline().split()

        if len(first_line) != 2:
            raise ValueError("First line must contain n and target.")

        n, target = map(int, first_line)

        if n <= 0:
            raise ValueError("Number of denominations must be positive.")

        if target < 0:
            raise ValueError("Target cannot be negative.")

        if target > 1_000_000:
            raise ValueError("Target exceeds the supported limit.")

        coin_line = sys.stdin.readline().split()

        if len(coin_line) != n:
            raise ValueError(f"Expected exactly {n} denominations.")

        coins = list(map(int, coin_line))
        validate_input(coins, target)

        print("Minimum coins:", minimum_coins(coins, target))
        print("Number of combinations:", count_combinations(coins, target))
        print("Number of permutations:", count_permutations(coins, target))

    except ValueError as error:
        print("Input error:", error, file=sys.stderr)
        sys.exit(1)


if __name__ == "__main__":
    main()
