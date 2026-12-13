# Knapsack and Subset Sum

## 1. Project Overview

This project implements five classic dynamic programming problems using Python 3, JavaScript, C++17, Java 17, and PostgreSQL.

The problems belong to the 0/1 Knapsack and Subset Sum family.

Each implementation is independent and demonstrates how dynamic programming can solve optimization, feasibility, partitioning, and counting problems.

## 2. Problems Covered

### 2.1 0/1 Knapsack

Given:
- A list of item weights.
- A list of item values.
- A maximum capacity.

Find the subset of items that maximizes total value without exceeding the capacity.

Each item can be selected at most once.

Example:

Weights: [1, 3, 4, 5]

Values: [1, 4, 5, 7]

Capacity: 7

Expected maximum value: 9

### 2.2 Subset Sum

Determine whether a subset of an integer array adds up to a specified target.

Example:

Numbers: [3, 34, 4, 12, 5, 2]

Target: 9

Expected result: True

A valid subset is [4, 5].

### 2.3 Equal Partition

Determine whether an array can be divided into two subsets having equal sums.

Example:

Numbers: [1, 5, 11, 5]

Expected result: True

Partitions:

- [1, 5, 5]
- [11]

Both subsets have a sum of 11.

### 2.4 Minimum Subset Sum Difference

Divide an array into two subsets such that the absolute difference between their sums is minimized.

Example:

Numbers: [1, 6, 11, 5]

Expected minimum difference: 1

### 2.5 Target Sum

Assign either a positive or negative sign to each array element to obtain a specified target.

Count the number of valid assignments.

Example:

Numbers: [1, 1, 1, 1, 1]

Target: 3

Expected number of assignments: 5

## 3. Dynamic Programming Approach

### 3.1 0/1 Knapsack

Define:

`dp[c]` = maximum value achievable using the processed items with capacity `c`.

Transition:

`dp[c] = max(dp[c], dp[c - weight] + value)`

Process capacities in descending order.

Descending iteration prevents selecting an item multiple times.

### 3.2 Subset Sum

Define:

`dp[s]` = whether a subset with sum `s` exists.

Transition:

`dp[s] = dp[s] OR dp[s - number]`

Initialize:

`dp[0] = True`

Process sums in descending order to enforce 0/1 selection.

Parent arrays store the information needed to reconstruct a valid subset.

### 3.3 Equal Partition

Calculate the total sum.

If the total is odd, equal partitioning is impossible.

Otherwise, the problem becomes:

`SubsetSum(numbers, total / 2)`

Finding one subset with half the total guarantees that the remaining elements form the other half.

### 3.4 Minimum Subset Sum Difference

Let:

- `S` = total sum.
- `s` = sum of the first subset.

The difference is:

`difference = |S - 2s|`

Only sums up to `S / 2` need to be considered.

Find the largest reachable sum not exceeding `S / 2`.

### 3.5 Target Sum

Separate the elements into two groups:

- Positive-sign subset with sum P.
- Negative-sign subset with sum N.

The equations are:

`P - N = target`

`P + N = total`

Therefore:

`P = (total + target) / 2`

The problem becomes counting subsets with the required sum.

The implementation uses arbitrary-precision or sufficiently wide counting types where available.

## 4. Implementation Details

| Language | Main techniques |
|---|---|
| Python 3 | Lists, type validation, dynamic programming |
| JavaScript | Typed arrays, BigInt, strict validation |
| C++17 | Vectors, checked arithmetic, unsigned 128-bit counts |
| Java 17 | Primitive arrays, BigInteger, checked arithmetic |
| PostgreSQL | PL/pgSQL functions, arrays, JSONB |

All five implementations solve the same five problems but use language-specific data structures and features.

### Python

- Uses one-dimensional DP arrays.
- Reconstructs selected items using parent decisions.
- Validates input types.
- Provides structured dictionary results.

### JavaScript

- Uses typed arrays for Boolean DP states.
- Uses BigInt for Target Sum counts.
- Exports functions for reuse in Node.js projects.
- Uses strict mode.

### C++17

- Uses vectors for dynamic programming.
- Checks arithmetic overflow in key calculations.
- Uses unsigned 128-bit integers for Target Sum counts.
- Separates algorithm logic into reusable functions.

### Java 17

- Uses primitive arrays for efficient DP.
- Uses BigInteger for exact Target Sum counting.
- Uses Math.addExact for overflow detection.
- Uses structured result classes.

### PostgreSQL

- Creates a dedicated `dp_toolkit` schema.
- Uses reusable PL/pgSQL functions.
- Returns structured JSONB results.
- Validates array contents and supported DP capacities.
- Uses NUMERIC for Target Sum counting.

## 5. Execution Instructions

### Python 3

Save the Python implementation as:

`knapsack_subset_sum.py`

Run:

`python knapsack_subset_sum.py`

Requirements:

- Python 3.9 or later.
- No external packages required.

### JavaScript

Save as:

`knapsack_subset_sum.js`

Run:

`node knapsack_subset_sum.js`

Requirements:

- Node.js 18 or later.
- No external packages required.

### C++17

Save as:

`knapsack_subset_sum.cpp`

Compile using:

`g++ -std=c++17 -O2 -Wall -Wextra -pedantic knapsack_subset_sum.cpp -o knapsack_subset_sum`

Run:

`./knapsack_subset_sum`

On Windows PowerShell:

`.\knapsack_subset_sum.exe`

### Java 17

Save as:

`KnapsackSubsetSum.java`

Compile:

`javac KnapsackSubsetSum.java`

Run:

`java KnapsackSubsetSum`

Requirements:

- JDK 17 or later.

### PostgreSQL

Save the SQL implementation as:

`knapsack_subset_sum.sql`

Execute using psql:

`psql -U postgres -d your_database -f knapsack_subset_sum.sql`

The script creates the `dp_toolkit` schema and its five functions.

Example query:

`SELECT dp_toolkit.subset_sum(ARRAY[3,34,4,12,5,2], 9);`

## 6. Validation and Edge Cases

The implementations address the following cases:

| Case | Expected behavior |
|---|---|
| Empty input array | Valid empty problem instance |
| Zero target | Empty subset is a valid solution |
| Zero-weight item | Can be selected once |
| Zero-value item | Does not reduce the optimal knapsack value |
| Target greater than total sum | Subset Sum returns false |
| Odd total sum | Equal Partition returns false |
| Negative array elements | Rejected |
| Negative capacity | Rejected |
| Unequal weights and values | Rejected |
| Target outside achievable range | Target Sum returns zero |
| Duplicate numbers | Each occurrence is treated as a separate item |
| Large counting result | BigInt, BigInteger, or NUMERIC used where implemented |

Important implementation considerations:

- Empty subsets are permitted.
- Every array position represents a separate item, even if values are duplicated.
- Descending DP iteration prevents accidental reuse of an item.
- Target Sum counts different sign assignments, including distinct assignments involving duplicate values.
- The Python, JavaScript, C++, and Java implementations reconstruct selected subsets where applicable.
- PostgreSQL enforces a DP capacity limit to avoid uncontrolled memory allocation.

## 7. Complexity Analysis

Let:

- `n` = number of elements.
- `W` = knapsack capacity.
- `T` = subset sum target.
- `S` = sum of all array elements.

| Problem | Time Complexity | Space Complexity |
|---|---|---|
| 0/1 Knapsack | O(n × W) | O(W) for DP, plus reconstruction storage |
| Subset Sum | O(n × T) | O(T) |
| Equal Partition | O(n × S/2) | O(S/2) |
| Minimum Subset Difference | O(n × S/2) | O(S/2) |
| Target Sum | O(n × (S + target)/2) | O((S + target)/2) |

The reconstruction implementations for Knapsack use additional O(n × W) decision storage.

The algorithms use pseudo-polynomial dynamic programming. Their running time depends on numeric capacity or target values, not only on the number of input elements.

For large numeric targets, alternatives include:

- Meet-in-the-middle algorithms.
- Sparse DP using hash sets or maps.
- Bitset-based subset sum.
- Branch-and-bound for selected optimization cases.

## 8. Important Technical Considerations

### 0/1 Versus Unbounded Knapsack

These implementations solve 0/1 Knapsack.

An item cannot be selected more than once.

For unbounded Knapsack, capacities are generally processed in ascending order so an item can be reused.

### Boolean DP Versus Counting DP

Subset Sum asks whether a solution exists.

Target Sum asks how many solutions exist.

Boolean DP stores reachability, while counting DP stores the number of valid combinations.

### Integer Overflow

Large capacities and large values can cause arithmetic overflow.

Language-specific safeguards are used where appropriate:

- Python integers support arbitrary precision.
- JavaScript uses BigInt for exact Target Sum counts.
- Java uses BigInteger for exact Target Sum counts.
- C++ uses unsigned 128-bit integers for counting, with a finite range.
- PostgreSQL uses NUMERIC for counting.

### Memory Optimization

The implementations use one-dimensional DP arrays instead of maintaining a complete two-dimensional value table.

This reduces the primary DP memory requirement from O(n × W) or O(n × T) to O(W) or O(T).

Reconstruction requires additional memory.

## 9. Learning Outcomes

After completing this project, learners should understand:

1. Dynamic programming state design.
2. State transitions and initialization.
3. Bottom-up tabulation.
4. Space optimization.
5. Descending iteration in 0/1 problems.
6. Subset reconstruction using parent information.
7. Boolean versus counting DP.
8. Partition transformations.
9. Target Sum mathematical reduction.
10. Complexity analysis and numeric limitations.

## 10. Suggested Practice Progression

1. Implement basic Subset Sum.
2. Solve 0/1 Knapsack.
3. Reconstruct selected items.
4. Implement Equal Partition.
5. Implement Minimum Subset Sum Difference.
6. Solve Target Sum.
7. Compare one-dimensional and two-dimensional DP.
8. Implement bitset-based Subset Sum.
9. Implement Meet-in-the-Middle Subset Sum.
10. Benchmark implementations across different input sizes.

## 11. Conclusion

This project provides five independent implementations of fundamental dynamic programming problems across five programming environments.

The shared mathematical foundations demonstrate how one-dimensional DP, state transitions, and problem transformations can solve a broad family of combinatorial optimization and counting problems.
