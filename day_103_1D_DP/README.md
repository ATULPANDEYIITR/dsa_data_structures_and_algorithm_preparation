# 1D Dynamic Programming

## 1. Overview

This project implements four fundamental Dynamic Programming problems:

1. Fibonacci
2. Climbing Stairs
3. House Robber
4. Maximum Non-Adjacent Sum

Each problem is implemented independently in:

- Python 3
- JavaScript (Node.js)
- C++17
- Java 17
- PostgreSQL

The implementations use iterative dynamic programming and optimize auxiliary memory wherever practical.

## 2. Problem Definitions

### 2.1 Fibonacci

Calculate the nth Fibonacci number.

Mathematical definition:

F(0) = 0

F(1) = 1

F(n) = F(n-1) + F(n-2)

Example:

Input: n = 7

Output: 13

### 2.2 Climbing Stairs

Calculate the number of distinct ways to reach the nth stair when each move can advance either one or two stairs.

Recurrence:

dp[n] = dp[n-1] + dp[n-2]

Base cases:

dp[0] = 1

dp[1] = 1

Example:

Input: n = 5

Output: 8

### 2.3 House Robber

Given an array representing the money available in each house, calculate the maximum amount that can be collected without selecting adjacent houses.

Recurrence:

dp[i] = max(dp[i-1], dp[i-2] + houses[i])

Example:

Input: [2, 7, 9, 3, 1]

Output: 12

Explanation:

Select 2, 9, and 1.

Total = 12.

House values must be non-negative.

### 2.4 Maximum Non-Adjacent Sum

Given an integer array, calculate the maximum possible sum by selecting elements without selecting adjacent positions.

Recurrence:

dp[i] = max(dp[i-1], dp[i-2] + numbers[i])

Example:

Input: [3, 2, 5, 10, 7]

Output: 15

Explanation:

Select 3, 5, and 7.

Total = 15.

The empty selection is permitted. Therefore, an array containing only negative values produces zero.

## 3. Dynamic Programming Approach

### 3.1 Identify the State

The state represents the best answer available after processing a particular position.

For Fibonacci and climbing stairs, the state represents the number of ways or the Fibonacci value at a position.

For House Robber and Maximum Non-Adjacent Sum, the state represents the maximum achievable sum up to the current position.

### 3.2 Identify the Transition

Each problem uses previously calculated states.

Fibonacci:

F(n) = F(n-1) + F(n-2)

Climbing Stairs:

dp[n] = dp[n-1] + dp[n-2]

Maximum Non-Adjacent Sum:

dp[i] = max(dp[i-1], dp[i-2] + numbers[i])

House Robber:

dp[i] = max(dp[i-1], dp[i-2] + houses[i])

### 3.3 Optimize Space

A complete DP array is unnecessary because each transition depends on only the previous two states.

Maintain:

- previousTwo: Result from two positions earlier.
- previousOne: Result from the previous position.
- current: Result at the current position.

This reduces auxiliary space from O(n) to O(1).

## 4. Implementation Details

### Python

- Uses Python integers for arbitrary-precision calculations.
- Uses type validation.
- Uses iterative state transitions.
- Provides built-in test cases.
- Uses lists for input arrays.

Execution:

    python solution.py

### JavaScript

- Uses Node.js.
- Uses BigInt for exact integer calculations.
- Uses readline for interactive input.
- Validates array values and input formats.
- Exports reusable functions.

Execution:

    node solution.js

### C++17

- Uses long long for integer calculations.
- Checks arithmetic overflow.
- Uses vector for array storage.
- Uses standard exception handling.
- Enforces a maximum interactive array size.

Compilation:

    g++ -std=c++17 -O2 -Wall -Wextra -pedantic solution.cpp -o solution

Execution:

    ./solution

Windows PowerShell execution:

    .\solution.exe

The C++ implementation reports overflow instead of returning an incorrect result.

### Java 17

- Uses BigInteger for arbitrary-precision calculations.
- Uses long arrays for input values.
- Uses Scanner for interactive input.
- Uses exception handling and input validation.
- Keeps DP state in constant auxiliary space.

Compilation:

    javac Main.java

Execution:

    java Main

### PostgreSQL

- Uses PL/pgSQL functions.
- Uses NUMERIC for exact integer arithmetic.
- Uses schema dp_practice.
- Implements iterative state transitions.
- Includes assertions for automated verification.
- Rejects NULL array elements and invalid input.

Execution:

    psql -U postgres -d your_database -f solution.sql

Example:

    SELECT dp_practice.fibonacci(10);

    SELECT dp_practice.climbing_stairs(5);

    SELECT dp_practice.house_robber(
        ARRAY[2, 7, 9, 3, 1]::NUMERIC[]
    );

    SELECT dp_practice.maximum_non_adjacent_sum(
        ARRAY[3, 2, 5, 10, 7]::NUMERIC[]
    );

## 5. Complexity Analysis

Let n represent the integer input for Fibonacci and climbing stairs.

Let n represent the number of elements in the input array for House Robber and Maximum Non-Adjacent Sum.

| Problem | Time Complexity | Auxiliary Space |
|---|---|---|
| Fibonacci | O(n) | O(1) |
| Climbing Stairs | O(n) | O(1) |
| House Robber | O(n) | O(1) |
| Maximum Non-Adjacent Sum | O(n) | O(1) |

These complexity values describe the number of state transitions and auxiliary DP variables.

For arbitrary-precision implementations, actual arithmetic cost also depends on the number of digits in the calculated values.

## 6. Validation and Edge Cases

The implementations account for:

- Zero input.
- One-element arrays.
- Empty arrays.
- Negative values in maximum non-adjacent sum.
- Negative house values.
- Invalid menu selections.
- Invalid integer input.
- NULL SQL arrays.
- NULL SQL array elements.
- Integer overflow in C++.
- Large integer calculations in Python, JavaScript, Java, and PostgreSQL.
- Excessive input sizes where explicit limits are enforced.

Expected results:

| Input | Problem | Expected |
|---|---|---|
| 0 | Fibonacci | 0 |
| 1 | Fibonacci | 1 |
| 7 | Fibonacci | 13 |
| 0 | Climbing Stairs | 1 |
| 5 | Climbing Stairs | 8 |
| [1, 2, 3, 1] | House Robber | 4 |
| [2, 7, 9, 3, 1] | House Robber | 12 |
| [3, 2, 5, 10, 7] | Maximum Non-Adjacent Sum | 15 |
| [-5, -2, -8] | Maximum Non-Adjacent Sum | 0 |
| [] | Maximum Non-Adjacent Sum | 0 |

## 7. Security and Reliability

- Validate external input before computation.
- Reject invalid numeric values.
- Avoid unnecessary memory allocation.
- Use arbitrary-precision types where available.
- Check arithmetic overflow in fixed-width integer implementations.
- Enforce input size limits in interactive implementations.
- Use PostgreSQL functions with explicit validation.
- Avoid dynamic SQL execution.
- Keep computation deterministic and side-effect free.

## 8. Learning Roadmap

Recommended practice sequence:

1. Understand Fibonacci recursion.
2. Convert Fibonacci recursion into iterative DP.
3. Understand the climbing stairs recurrence.
4. Implement climbing stairs with two variables.
5. Understand the take-or-skip decision.
6. Solve House Robber.
7. Generalize House Robber into Maximum Non-Adjacent Sum.
8. Compare array-based DP with space-optimized DP.
9. Analyze time and auxiliary space complexity.
10. Implement the same recurrence in multiple languages.

## 9. Key Concepts Learned

- One-dimensional Dynamic Programming.
- State definition.
- Base conditions.
- State transitions.
- Iterative computation.
- Memoization versus tabulation.
- Space optimization.
- Take-or-skip decisions.
- Non-adjacent element selection.
- Integer overflow handling.
- Cross-language algorithm implementation.

## 10. Final Learning Objective

The objective is to understand how a problem can be divided into smaller overlapping subproblems and how previously calculated results can be reused.

Mastering these four problems establishes a foundation for:

- Minimum Cost Climbing Stairs.
- Delete and Earn.
- Maximum Product Subarray.
- Decode Ways.
- Longest Increasing Subsequence.
- Coin Change.
- Partition Equal Subset Sum.
- Circular House Robber.

These problems extend the same fundamental Dynamic Programming principles.
