# Dynamic Programming Assessment

## 1. Learning objective

Day 108 consolidates Days 100–107. Before coding, define the state, transition, base cases, iteration order, and complexity. Three patterns are implemented in all five languages: unbounded coin change, grid path counting, and Longest Common Subsequence (LCS).

## 2. Problem and state definitions

### Minimum coin change

Given positive denominations and a non-negative amount, return the minimum number of coins when each denomination can be reused. Return -1 when the amount cannot be formed.

State: dp[x] is the fewest coins needed to create x. Base case: dp[0] = 0. Transition: consider each coin c no larger than x and use dp[x-c] + 1.

### Unique paths

Count paths from the top-left to bottom-right of a grid when only right and down moves are allowed. State dp[c] stores the number of paths to the current row's column c. Update it using the cell above plus the cell to the left.

### Longest Common Subsequence

Find the length of the longest subsequence shared by two strings. Matching characters extend the diagonal state. Non-matching characters use the maximum of skipping one character from either string. Two DP rows are enough because no earlier row is needed.

## 3. Complexity

| Problem | Time | Auxiliary space |
|---|---:|---:|
| Minimum coin change | O(amount × coin_count) | O(amount) |
| Unique paths | O(rows × columns) | O(columns) |
| LCS length | O(m × n) | O(n) |

## 4. Run the files

- Python: python day_108_DP_assessment.py
- JavaScript: node day_108_DP_assessment.js
- C++17: g++ -std=c++17 -O2 day_108_DP_assessment.cpp -o day108 && ./day108
- Java 17: javac day_108_DP_assessment.java && java Main
- PostgreSQL: psql -d your_database -f day_108_DP_assessment.sql

The programs include reachable and unreachable coin targets, a one-cell grid, and empty-string LCS checks.

## 5. Assessment checklist

For each unseen DP problem, record the state meaning, transition, base cases, evaluation order, time complexity, space complexity, and one possible optimization. Explain why the transition considers every legal choice.

## 6. Further practice

Try minimum path sum, equal subset partition, target sum, edit distance, and longest increasing subsequence. Compare their state definitions with the three examples above.
