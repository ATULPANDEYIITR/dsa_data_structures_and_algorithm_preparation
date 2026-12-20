#!/usr/bin/env python3
"""Day 108: DP assessment - coin change, unique paths and LCS."""
from math import inf
from typing import Sequence

def min_coins(coins: Sequence[int], amount: int) -> int:
    """Minimum unlimited coins for amount; -1 means unreachable."""
    if amount < 0: raise ValueError("amount must be non-negative")
    if any(coin <= 0 for coin in coins): raise ValueError("coins must be positive")
    dp = [0] + [inf] * amount
    for value in range(1, amount + 1):
        for coin in coins:
            if coin <= value and dp[value - coin] != inf:
                dp[value] = min(dp[value], dp[value - coin] + 1)
    return -1 if dp[amount] == inf else int(dp[amount])

def unique_paths(rows: int, columns: int) -> int:
    """Count right/down grid paths with O(columns) auxiliary space."""
    if rows < 0 or columns < 0: raise ValueError("dimensions must be non-negative")
    if rows == 0 or columns == 0: return 0
    dp = [1] * columns
    for _ in range(1, rows):
        for column in range(1, columns): dp[column] += dp[column - 1]
    return dp[-1]

def lcs_length(first: str, second: str) -> int:
    """Longest common subsequence length using only two DP rows."""
    previous = [0] * (len(second) + 1)
    for char_a in first:
        current = [0] * (len(second) + 1)
        for j, char_b in enumerate(second, 1):
            current[j] = previous[j - 1] + 1 if char_a == char_b else max(previous[j], current[j - 1])
        previous = current
    return previous[-1]

def main() -> None:
    assert min_coins([1, 3, 4], 6) == 2 and min_coins([2], 3) == -1
    assert unique_paths(3, 7) == 28 and unique_paths(1, 1) == 1
    assert lcs_length("ABCBDAB", "BDCABA") == 4 and lcs_length("", "abc") == 0
    print("Minimum coins:", min_coins([1, 3, 4], 6))
    print("Unique paths:", unique_paths(3, 7))
    print("LCS length:", lcs_length("ABCBDAB", "BDCABA"))
    print("All Day 108 checks passed.")

if __name__ == "__main__": main()
