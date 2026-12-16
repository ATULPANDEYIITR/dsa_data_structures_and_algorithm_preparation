# Sequence Dynamic Programming

## 1. Overview

Sequence Dynamic Programming (Sequence DP) is a programming technique used to solve problems involving ordered collections of elements.

The central idea is to define states representing positions or prefixes of sequences and calculate optimal results using previously computed states.

This project implements two important sequence DP algorithms:

1. Longest Common Subsequence (LCS)
2. Longest Increasing Subsequence (LIS)

The implementations are available independently in:

- Python 3
- JavaScript (Node.js)
- C++17
- Java 17
- PostgreSQL

All implementations calculate subsequence lengths and reconstruct one valid optimal subsequence.

## 2. Problem Definition

### 2.1 Longest Common Subsequence

Given two sequences, find the longest subsequence that appears in both sequences while preserving their original relative ordering.

A subsequence does not need to contain consecutive elements.

Example:

First sequence:
[1, 2, 3, 4, 5]

Second sequence:
[2, 4, 5]

Result:
[2, 4, 5]

LCS length:
3

The algorithm must preserve relative ordering but can skip elements.

### 2.2 Longest Increasing Subsequence

Given one sequence, find the longest strictly increasing subsequence.

Example:

Input:
[10, 9, 2, 5, 3, 7, 101, 18]

One valid result:
[2, 3, 7, 18]

LIS length:
4

The selected elements must appear in their original relative order.

For strict LIS, duplicate values cannot extend an increasing subsequence.

## 3. Dynamic Programming Fundamentals

Dynamic programming divides a problem into smaller overlapping subproblems.

A DP solution generally involves:

1. Defining the state.
2. Establishing the transition.
3. Identifying the base case.
4. Computing states in a valid order.
5. Reconstructing the optimal answer when required.

Sequence DP commonly uses indices to represent positions within an input sequence.

## 4. LCS State Definition

Let:

A = First sequence

B = Second sequence

Define:

dp[i][j] = LCS length of the first i elements of A and the first j elements of B.

### Base Cases

dp[0][j] = 0

dp[i][0] = 0

An empty sequence cannot have a nonempty common subsequence.

### Transition

If the current elements match:

dp[i][j] = dp[i-1][j-1] + 1

If they do not match:

dp[i][j] = max(
    dp[i-1][j],
    dp[i][j-1]
)

### Interpretation

The state represents the best answer for two prefixes.

When elements match, both positions contribute one element to the common subsequence.

When elements differ, one of the current positions must be excluded.

### Reconstruction

Start at dp[m][n].

If the elements match, include the element and move diagonally.

Otherwise, move toward the neighboring state with the larger value.

Continue until either sequence reaches its beginning.

Reverse the collected elements to obtain the final subsequence.

## 5. LIS State Definition

There are two common approaches to LIS.

### Approach A: Quadratic Dynamic Programming

Define:

dp[i] = Length of the longest increasing subsequence ending at position i.

Initialize:

dp[i] = 1

Transition:

If j < i and A[j] < A[i]:

dp[i] = max(dp[i], dp[j] + 1)

The final answer is:

max(dp[i])

Complexity:

Time: O(n²)

Space: O(n)

### Approach B: Binary Search Optimization

The implementations use the optimized approach.

Maintain an array called tails.

tails[k] represents the smallest possible ending value of an increasing subsequence of length k + 1 among the processed elements.

For every new element:

1. Find the first position whose tail is greater than or equal to the current value.
2. Replace that tail with the current value.
3. Extend the tails array when no such position exists.

Binary search makes each update O(log n).

The length of tails gives the LIS length.

### Reconstruction

Maintain:

- tails: Minimum ending values.
- tailIndices: Original positions of the selected tail elements.
- previous: Predecessor indices used to reconstruct the answer.

Follow predecessor indices backward from the final tail index.

Reverse the collected elements.

The binary search uses the first position greater than or equal to the current value, ensuring strictly increasing results.

## 6. Implementation Details

### Python

Uses:

- Lists for sequences and DP states.
- Standard integer parsing.
- bisect_left for LIS optimization.
- Predecessor tracking for reconstruction.
- Exception handling for invalid input.

Execution:

python sequence_dp.py

### JavaScript

Uses:

- Arrays for sequence storage.
- Typed arrays for DP values and predecessor indices.
- Binary search for LIS.
- Node.js readline for input processing.
- Safe integer validation.

Execution:

node sequence_dp.js

### C++17

Uses:

- vector for sequence storage.
- Two-dimensional vector for LCS.
- lower_bound for LIS binary search.
- Structured result objects.
- Standard exception handling.

Compilation:

g++ -std=c++17 -O2 -Wall -Wextra -pedantic sequence_dp.cpp -o sequence_dp

Execution:

./sequence_dp

On Windows:

sequence_dp.exe

### Java 17

Uses:

- ArrayList for sequence storage.
- Two-dimensional integer arrays for LCS.
- Primitive arrays for LIS optimization.
- Scanner for input processing.
- NumberFormatException handling.

Compilation:

javac SequenceDP.java

Execution:

java SequenceDP

### PostgreSQL

Uses:

- BIGINT arrays for input sequences.
- PL/pgSQL functions.
- Two-dimensional arrays for LCS.
- Binary search for LIS.
- Array operations for reconstruction.
- Exception handling for invalid inputs.

Execution:

psql -U postgres -d your_database -f sequence_dp.sql

The SQL functions are:

sequence_lcs(first_seq, second_seq)

sequence_lis(input_seq)

Example:

SELECT *
FROM sequence_lcs(
    ARRAY[1, 2, 3, 4]::BIGINT[],
    ARRAY[2, 3, 4]::BIGINT[]
);

SELECT *
FROM sequence_lis(
    ARRAY[10, 9, 2, 5, 3, 7, 101, 18]::BIGINT[]
);

## 7. Input Format

The program accepts two lines of space-separated integers.

Example:

10 9 2 5 3 7 101 18
2 5 7 18

The first line is used for both LIS and LCS.

The second line is used for LCS.

Empty sequences are supported through empty input lines.

The implementations reject malformed integers and sequences exceeding 5000 elements.

JavaScript additionally restricts values to the JavaScript safe integer range.

## 8. Sample Output

Input:

1 2 3 4 5
2 4 5

Expected output:

Longest Common Subsequence
Length: 3
Sequence: [2, 4, 5]

Longest Increasing Subsequence
Length: 5
Sequence: [1, 2, 3, 4, 5]

The exact formatting differs between programming languages.

## 9. Complexity Analysis

Let:

m = Length of the first sequence

n = Length of the second sequence

| Algorithm | Time Complexity | Space Complexity |
|-----------|-----------------|------------------|
| LCS | O(m × n) | O(m × n) |
| LIS with binary search | O(n log n) | O(n) |

### LCS

Every DP state is calculated once.

There are approximately m × n states.

Reconstruction requires at most O(m + n) additional time.

### LIS

Each element requires one binary search over the tails array.

There are n elements, with O(log n) work per element.

Reconstruction takes O(n) time.

## 10. Validation and Edge Cases

The implementations account for:

- Empty sequences.
- Single-element sequences.
- Identical sequences.
- Completely different sequences.
- Negative integers.
- Duplicate values.
- Already increasing sequences.
- Strictly decreasing sequences.
- Large integer values within the language's supported range.
- Invalid integer input.
- Input sequences exceeding the configured limit.

Important LIS cases:

Input:
[5, 5, 5, 5]

Expected LIS length:
1

Input:
[9, 8, 7, 6]

Expected LIS length:
1

Input:
[1, 2, 3, 4, 5]

Expected LIS length:
5

Important LCS cases:

First:
[1, 2, 3]

Second:
[4, 5, 6]

Expected LCS length:
0

First:
[1, 2, 3]

Second:
[1, 2, 3]

Expected LCS length:
3

## 11. Technical Considerations

### Subsequence vs. Subarray

A subsequence preserves relative ordering but allows skipped elements.

A subarray must contain consecutive elements.

LCS and LIS are subsequence problems, not subarray problems.

### Strict vs. Non-Strict LIS

The implemented LIS is strictly increasing.

For a non-decreasing subsequence, replace the lower-bound search with an upper-bound search.

Python:
bisect_right

C++:
upper_bound

JavaScript:
Search for the first element strictly greater than the current value.

Java:
Use the same upper-bound binary search condition.

### Reconstruction

Finding the optimal length and finding an actual optimal sequence are separate tasks.

Predecessor indices allow the algorithms to reconstruct one valid optimal answer without storing a complete sequence in every DP state.

Multiple optimal subsequences may exist. The algorithms return one of them.

### Memory Usage

LCS uses a two-dimensional DP table because reconstruction requires access to previously computed states.

For length-only LCS calculations, rolling arrays can reduce memory usage to O(min(m, n)).

LIS uses linear auxiliary storage and binary search.

### SQL Considerations

The PostgreSQL LCS implementation uses a two-dimensional array and therefore consumes quadratic memory.

The configured input limit helps prevent excessive memory consumption.

The PostgreSQL functions are declared IMMUTABLE because their results depend only on their input arrays.

## 12. Learning Outcomes

After studying this project, you should understand:

1. How DP states represent positions in sequences.
2. How prefix-based states solve LCS.
3. How predecessor relationships reconstruct subsequences.
4. How LIS uses ending positions and increasing subsequence lengths.
5. How binary search improves LIS performance.
6. How strict and non-strict increasing subsequences differ.
7. How to translate DP algorithms across programming languages.
8. How to evaluate time and space complexity.
9. How to handle edge cases in sequence algorithms.

## 13. Further Practice

Recommended exercises:

1. Implement LCS using rolling arrays.
2. Implement LIS using O(n²) dynamic programming.
3. Count the number of longest increasing subsequences.
4. Find the shortest common supersequence.
5. Find the longest palindromic subsequence.
6. Find the longest bitonic subsequence.
7. Find the minimum insertions required to make two sequences identical.
8. Find the longest common substring.
9. Compare the memory usage of different LCS implementations.
10. Implement LIS reconstruction using alternative predecessor strategies.

## 14. Summary of Concepts

LCS uses two-dimensional DP states:

dp[i][j]

LIS uses position-based optimization:

tails[k]

Both algorithms demonstrate how sequence positions, state transitions, and previously computed results can be combined to solve optimization problems efficiently.

These concepts form an important foundation for advanced dynamic programming, string algorithms, competitive programming, and algorithmic problem solving.
