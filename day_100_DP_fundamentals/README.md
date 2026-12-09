# Dynamic Programming Fundamentals

## 1. Introduction

Dynamic Programming (DP) is an algorithm design technique used to solve problems by dividing them into smaller subproblems and storing previously calculated results.

It is particularly useful when a problem has two important properties:

- Overlapping subproblems.
- Optimal substructure.

Instead of repeatedly solving identical subproblems, dynamic programming calculates their results once and reuses them.

The central objective is to reduce unnecessary computation while preserving correctness.

## 2. Fundamental Concepts

### 2.1 Overlapping Subproblems

Overlapping subproblems occur when solving a problem requires solving the same smaller problems multiple times.

Consider the Fibonacci sequence:

\[
F(n)=F(n-1)+F(n-2)
\]

With base cases:

\[
F(0)=0,\quad F(1)=1
\]

Calculating \(F(5)\) through ordinary recursion produces repeated calculations.

For example:

- \(F(5)\) requires \(F(4)\) and \(F(3)\).
- \(F(4)\) requires \(F(3)\) and \(F(2)\).
- \(F(3)\) is calculated repeatedly.

The same subproblems appear in different branches of the recursion tree.

This repetition is the reason ordinary recursive Fibonacci has exponential time complexity.

Dynamic programming eliminates much of this repetition by retaining previously calculated values.

### 2.2 Optimal Substructure

Optimal substructure means that an optimal solution to a problem can be constructed using optimal solutions to its smaller subproblems.

Consider the minimum coin change problem.

Given denominations:

\[
C=\{1,2,5\}
\]

Find the minimum number of coins needed to produce an amount of 11.

The recurrence is:

\[
dp[x]=1+\min_{c\in C,\ c\leq x}dp[x-c]
\]

The base case is:

\[
dp[0]=0
\]

An optimal solution for a larger amount uses optimal solutions for smaller amounts.

For amount 11, one optimal combination is:

\[
5+5+1=11
\]

The minimum number of coins is three.

A greedy approach is not guaranteed to solve every coin change problem optimally. Dynamic programming evaluates the available alternatives.

### 2.3 State

A state represents a particular subproblem.

It describes the information needed to calculate a result.

Examples:

| Problem | State | Meaning |
|---|---|---|
| Fibonacci | `dp[n]` | Fibonacci value at n |
| Coin change | `dp[x]` | Minimum coins for amount x |
| Knapsack | `dp[i][w]` | Best value using first i items and capacity w |
| Grid paths | `dp[r][c]` | Paths reaching cell r,c |
| LCS | `dp[i][j]` | Longest common subsequence for two prefixes |

A good state representation should contain sufficient information to determine the next calculation.

Poor state design can lead to incorrect transitions, unnecessary memory consumption, or repeated work.

### 2.4 Transition

A transition describes how one state is calculated from previously computed states.

For Fibonacci:

\[
dp[n]=dp[n-1]+dp[n-2]
\]

For grid paths:

\[
dp[r][c]=dp[r-1][c]+dp[r][c-1]
\]

For 0/1 Knapsack:

\[
dp[i][w]=
\max
\begin{cases}
dp[i-1][w]\\
v_i+dp[i-1][w-w_i]
\end{cases}
\]

The second knapsack option is available only when \(w_i\leq w\).

Transitions define the actual computational relationship between subproblems.

### 2.5 Base Case

A base case provides an initial result from which the remaining states can be calculated.

Examples:

**Fibonacci**

\[
dp[0]=0,\quad dp[1]=1
\]

**Coin change**

\[
dp[0]=0
\]

**Grid paths**

Every cell in the first row or first column has exactly one path from the starting cell, assuming a nonempty unobstructed grid.

Base cases prevent infinite recursion and establish the initial values for bottom-up computation.

An incorrect base case can invalidate every subsequent state.

## 3. Recursion Versus Dynamic Programming

Recursion is a programming technique in which a function calls itself to solve smaller instances of a problem.

Dynamic programming is an algorithm design technique that avoids unnecessary repeated calculations by storing subproblem results.

They are not mutually exclusive. Top-down dynamic programming uses recursion.

| Property | Ordinary Recursion | Memoization | Tabulation |
|---|---|---|---|
| Computation | Recursive calls | Recursive calls | Iterative |
| Storage | Usually call stack | Cache | DP table |
| Repeated states | Recalculated | Reused | Reused |
| Evaluation order | Recursive | Demand-driven | Bottom-up |
| Stack dependency | Yes | Yes | No |
| Typical complexity for Fibonacci | Exponential | Linear | Linear |

The distinction is important:

- Recursion describes how a computation is expressed.
- Memoization describes how calculated states are retained.
- Tabulation describes how states are computed systematically from smaller states.

## 4. Two Main Dynamic Programming Approaches

### 4.1 Top-Down Dynamic Programming: Memoization

Memoization starts with the original problem and recursively calculates only the required subproblems.

The process is:

1. Define a recursive function.
2. Check whether the state already exists in the cache.
3. Return the stored result if available.
4. Otherwise calculate the result using smaller states.
5. Store the result.
6. Return the calculated value.

For Fibonacci:

\[
F(n)=F(n-1)+F(n-2)
\]

Each state is calculated once and retained.

**Complexity**

- Time: \(O(n)\)
- Space: \(O(n)\)

The space requirement includes the cache and recursive call stack.

**Advantages**

- Natural representation of recursive problems.
- Calculates only states that are actually needed.
- Useful when the complete state space is large but only a small portion is reachable.

**Limitations**

- Recursive stack consumption.
- Function-call overhead.
- Cache memory requirements.

The Python and JavaScript implementations demonstrate memoization through cached recursive states.

The C++ implementation uses `unordered_map`, while Java uses `HashMap`.

### 4.2 Bottom-Up Dynamic Programming: Tabulation

Tabulation begins with the smallest known states and builds progressively larger solutions.

For Fibonacci:

\[
dp[0]=0
\]

\[
dp[1]=1
\]

Then:

\[
dp[i]=dp[i-1]+dp[i-2]
\]

The algorithm computes states in increasing order.

**Complexity**

- Time: \(O(n)\)
- Space: \(O(n)\)

Tabulation can sometimes reduce memory usage by retaining only the states required for the next transition.

For Fibonacci, only two previous values are necessary.

This produces:

- Time: \(O(n)\)
- Auxiliary space: \(O(1)\)

The Python and C++ implementations demonstrate this space optimization.

## 5. Dynamic Programming Workflow

A systematic approach helps prevent incorrect state definitions and transitions.

The general workflow is:

```text
Identify the original problem
          |
          v
Identify smaller subproblems
          |
          v
Check overlapping subproblems
          |
          v
Verify optimal substructure
          |
          v
Define the state
          |
          v
Establish base cases
          |
          v
Derive the transition
          |
          v
Choose memoization or tabulation
          |
          v
Determine evaluation order
          |
          v
Optimize time and memory
          |
          v
Validate the result
