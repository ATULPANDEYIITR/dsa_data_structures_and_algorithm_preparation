#!/usr/bin/env python3
"""
Sequence Dynamic Programming
Algorithms:
1. Longest Common Subsequence (LCS)
2. Longest Increasing Subsequence (LIS)

Input:
    First line: first sequence (space-separated integers)
    Second line: second sequence (space-separated integers)

For LCS, both sequences are used.
For LIS, the first sequence is used.
"""

import sys
from typing import List, Tuple


def longest_common_subsequence(
    first: List[int],
    second: List[int]
) -> Tuple[int, List[int]]:
    """Calculate LCS length and reconstruct one optimal subsequence."""
    m, n = len(first), len(second)

    dp = [[0] * (n + 1) for _ in range(m + 1)]

    for i in range(1, m + 1):
        for j in range(1, n + 1):
            if first[i - 1] == second[j - 1]:
                dp[i][j] = dp[i - 1][j - 1] + 1
            else:
                dp[i][j] = max(dp[i - 1][j], dp[i][j - 1])

    result = []
    i, j = m, n

    while i > 0 and j > 0:
        if first[i - 1] == second[j - 1]:
            result.append(first[i - 1])
            i -= 1
            j -= 1
        elif dp[i - 1][j] >= dp[i][j - 1]:
            i -= 1
        else:
            j -= 1

    result.reverse()
    return dp[m][n], result


def longest_increasing_subsequence(
    sequence: List[int]
) -> Tuple[int, List[int]]:
    """Calculate strict LIS using binary search and reconstruct it."""
    if not sequence:
        return 0, []

    import bisect

    tails = []
    tail_indices = []
    previous = [-1] * len(sequence)

    for i, value in enumerate(sequence):
        position = bisect.bisect_left(tails, value)

        if position > 0:
            previous[i] = tail_indices[position - 1]

        if position == len(tails):
            tails.append(value)
            tail_indices.append(i)
        else:
            tails[position] = value
            tail_indices[position] = i

    result = []
    index = tail_indices[-1]

    while index != -1:
        result.append(sequence[index])
        index = previous[index]

    result.reverse()
    return len(tails), result


def parse_sequence(line: str) -> List[int]:
    """Parse a whitespace-separated integer sequence."""
    try:
        return [int(value) for value in line.split()]
    except ValueError as exc:
        raise ValueError("Sequences must contain valid integers.") from exc


def main() -> None:
    try:
        print("Enter the first sequence:")
        first = parse_sequence(sys.stdin.readline())

        print("Enter the second sequence:")
        second = parse_sequence(sys.stdin.readline())

        if len(first) > 5000 or len(second) > 5000:
            raise ValueError("Sequence length must not exceed 5000.")

        lcs_length, lcs_sequence = longest_common_subsequence(
            first, second
        )

        lis_length, lis_sequence = longest_increasing_subsequence(first)

        print("\nLongest Common Subsequence")
        print("Length:", lcs_length)
        print("Sequence:", lcs_sequence)

        print("\nLongest Increasing Subsequence")
        print("Length:", lis_length)
        print("Sequence:", lis_sequence)

    except ValueError as error:
        print("Input error:", error, file=sys.stderr)
        sys.exit(1)


if __name__ == "__main__":
    main()
