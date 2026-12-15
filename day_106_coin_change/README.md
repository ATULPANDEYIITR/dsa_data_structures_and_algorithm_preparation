# Coin Change: Dynamic Programming

## 1. Problem statement

The Coin Change problem is a classic dynamic programming problem involving an unlimited supply of coins of specified denominations.

Given:

- An array of distinct positive integer coin denominations.
- A non-negative integer target amount.
- Unlimited availability of every denomination.

Calculate:

1. The minimum number of coins needed to produce the target.
2. The number of distinct combinations that produce the target.
3. The number of distinct ordered sequences that produce the target.

This project demonstrates unbounded-choice dynamic programming across five programming environments.

## 2. Example

Input:

    3 5
    1 2 5

Available denominations:

    [1, 2, 5]

Target:

    5

Output:

    Minimum coins: 1
    Number of combinations: 4
    Number of permutations: 9

The four combinations are:

    1 + 1 + 1 + 1 + 1
    1 + 1 + 1 + 2
    1 + 2 + 2
    5

The nine permutations count different orders separately.

For example, these are separate permutations:

    1 + 1 + 1 + 2
    1 + 1 + 2 + 1
    1 + 2 + 1 + 1
    2 + 1 + 1 + 1

## 3. Dynamic programming approach

### 3.1 Minimum coins

Define:

    dp[amount] = minimum number of coins required to produce amount

Initialization:

    dp[0] = 0

All other states are initialized to infinity.

Transition:

    dp[amount] = min(dp[amount], dp[amount - coin] + 1)

Process every amount from 1 through the target.

If the target state remains unreachable, return -1.

### 3.2 Number of combinations

Define:

    dp[amount] = number of unordered combinations producing amount

Initialization:

    dp[0] = 1

Process denominations in the outer loop and amounts in ascending order in the inner loop.

Transition:

    dp[amount] += dp[amount - coin]

The denomination-first ordering prevents counting different arrangements of the same coins as separate combinations.

### 3.3 Number of permutations

Define:

    dp[amount] = number of ordered sequences producing amount

Initialization:

    dp[0] = 1

Process amounts in the outer loop and denominations in the inner loop.

Transition:

    dp[amount] += dp[amount - coin]

Different orders are counted separately.

## 4. Combinations versus permutations

This distinction is fundamental.

Consider:

    Coins = [1, 2]
    Target = 3

Combinations:

    1 + 1 + 1
    1 + 2

Total combinations:

    2

Permutations:

    1 + 1 + 1
    1 + 2
    2 + 1

Total permutations:

    3

The combinations algorithm fixes the order in which denominations are introduced.

The permutations algorithm considers every possible final coin for each amount.

| Property | Combinations | Permutations |
|---|---|---|
| Order matters | No | Yes |
| Outer loop | Coins | Amounts |
| Inner loop | Amounts | Coins |
| Duplicate arrangements | Not counted | Counted |
| Typical use | Unordered selections | Ordered sequences |

## 5. Unbounded-choice dynamic programming

Unbounded-choice DP allows a denomination to be selected repeatedly.

For example, with denomination 2 and target 6:

    2 + 2 + 2

The same coin denomination can be used three times.

The ascending amount iteration enables reuse:

    for amount in range(coin, target + 1):
        dp[amount] += dp[amount - coin]

This differs from 0/1 knapsack, where each item can be selected at most once.

In 0/1 knapsack, descending iteration is commonly used to prevent an item from being reused within the same iteration.

## 6. Implementation details

### Python

- Uses lists for DP storage.
- Uses Python integers for arbitrary-precision counting.
- Uses separate functions for each calculation.
- Validates input and denomination uniqueness.

Execution:

    python coin_change.py

### JavaScript

- Uses Node.js.
- Uses arrays for dynamic programming.
- Uses safe integer validation for inputs.
- Uses separate functions for combinations and permutations.

Execution:

    node coin_change.js

Note: JavaScript Number values cannot represent every large integer exactly. Very large counts may lose precision.

### C++17

- Uses vectors for DP arrays.
- Uses unsigned long long for counting.
- Checks arithmetic overflow before addition.
- Uses exceptions for invalid input.

Compilation:

    g++ -std=c++17 -O2 -Wall -Wextra -pedantic coin_change.cpp -o coin_change

Execution:

    ./coin_change

### Java 17

- Uses primitive arrays.
- Uses Math.addExact() for overflow detection.
- Uses HashSet for duplicate detection.
- Separates calculation methods.

Compilation:

    javac Main.java

Execution:

    java Main

### PostgreSQL

- Implements the calculations in a PL/pgSQL function.
- Uses INTEGER arrays for denominations.
- Uses NUMERIC arrays for combination and permutation counts.
- Uses BIGINT for minimum coin counts.
- Raises exceptions for invalid parameters.

Execution:

    psql -U postgres -d your_database -f coin_change.sql

Function call:

    SELECT *
    FROM coin_change_analysis(ARRAY[1, 2, 5], 5);

## 7. Complexity analysis

Let:

- n = number of distinct denominations.
- T = target amount.

| Algorithm | Time complexity | Space complexity |
|---|---|---|
| Minimum coins | O(n × T) | O(T) |
| Combinations | O(n × T) | O(T) |
| Permutations | O(n × T) | O(T) |

All three implementations use one-dimensional DP arrays.

This reduces the memory requirement compared with a two-dimensional DP table.

The total time complexity for running all three calculations is:

    O(n × T)

The total auxiliary space complexity remains:

    O(T)

These bounds describe the number of DP operations. Arbitrary-precision arithmetic can require additional time and memory as counts grow.

## 8. Input validation

All implementations enforce the following rules:

- At least one denomination must be supplied.
- Every denomination must be a positive integer.
- Duplicate denominations are rejected.
- The target must be non-negative.
- The target must not exceed the configured implementation limit.
- The number of denominations must match the supplied input.

The implementations also handle:

- Target equal to zero.
- Targets that cannot be formed.
- Denominations larger than the target.
- Counting overflow in fixed-width integer implementations.

## 9. Edge-case tests

### Test 1: Basic case

    3 5
    1 2 5

Expected:

    Minimum coins: 1
    Number of combinations: 4
    Number of permutations: 9

### Test 2: Unreachable target

    2 3
    2 4

Expected:

    Minimum coins: -1
    Number of combinations: 0
    Number of permutations: 0

### Test 3: Zero target

    3 0
    1 2 5

Expected:

    Minimum coins: 0
    Number of combinations: 1
    Number of permutations: 1

There is exactly one way to produce zero: select no coins.

### Test 4: Minimum coin optimization

    3 6
    1 3 4

Expected:

    Minimum coins: 2
    Number of combinations: 4
    Number of permutations: 8

### Test 5: Single denomination

    1 6
    2

Expected:

    Minimum coins: 3
    Number of combinations: 1
    Number of permutations: 1

## 10. Important technical considerations

### Greedy versus dynamic programming

A greedy algorithm selects the largest available denomination that does not exceed the remaining target.

Greedy approaches are not always optimal.

For example:

    Coins = [1, 3, 4]
    Target = 6

Greedy selection:

    4 + 1 + 1

Three coins are required.

Optimal selection:

    3 + 3

Only two coins are required.

Dynamic programming evaluates the available choices and guarantees the optimal minimum coin count.

### Integer overflow

Combination and permutation counts can grow rapidly.

Python and PostgreSQL NUMERIC support arbitrary-precision integer values.

C++17 and Java use fixed-width integer types in these implementations and detect overflow.

JavaScript uses Number, which has a finite exact integer range.

### Input limits

The configured target limit controls memory usage and execution time.

The DP algorithms require memory proportional to the target, so extremely large targets are not suitable for this array-based approach.

## 11. Learning objectives

After completing this project, you should understand:

1. One-dimensional dynamic programming.
2. Unbounded-choice optimization.
3. Minimum coin change.
4. Counting unordered combinations.
5. Counting ordered permutations.
6. DP initialization and state transitions.
7. Loop ordering and its effect on counting.
8. Greedy algorithm limitations.
9. Time and space complexity.
10. Integer overflow and input validation.

## 12. Final learning takeaway

The most important concept in this problem is not just the recurrence relation.

It is the order of iteration.

- Minimum coins: evaluate every amount and available denomination.
- Combinations: process each denomination before increasing amounts.
- Permutations: process each amount before considering denominations.

Changing the loop order changes the meaning of the result.

Understanding this distinction is essential for solving unbounded knapsack, coin change, counting paths, and other dynamic programming problems.
