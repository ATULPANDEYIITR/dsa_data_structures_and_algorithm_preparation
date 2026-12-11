# Bottom-Up Dynamic Programming: 1D Tabulation

## 1. Learning Objectives

This project studies the transition from recursive problem solving to dynamic programming and focuses on bottom-up tabulation.

The implementation uses five classical one-dimensional problems:

1. Fibonacci Number
2. Climbing Stairs
3. Minimum Cost Climbing Stairs
4. House Robber
5. Coin Change

The central learning objective is to understand how smaller subproblems contribute to larger solutions and how a DP table stores those intermediate results.

## 2. Dynamic Programming Fundamentals

Dynamic Programming (DP) is an algorithmic technique that solves a problem by dividing it into smaller subproblems and storing their solutions.

Two important properties support this technique.

### Overlapping Subproblems

A problem has overlapping subproblems when the same smaller states are evaluated repeatedly.

For example, the recursive Fibonacci definition is:

\[
F(n)=F(n-1)+F(n-2)
\]

Calculating \(F(5)\) requires \(F(4)\) and \(F(3)\). Calculating \(F(4)\) also requires \(F(3)\).

The state \(F(3)\) is therefore calculated more than once in an ordinary recursive implementation.

### Optimal Substructure

A problem has optimal substructure when its optimal solution can be constructed from optimal solutions to smaller subproblems.

For example, the House Robber problem determines the maximum amount that can be collected without selecting adjacent houses.

The optimal solution for the first \(i\) houses depends on solutions for smaller prefixes.

## 3. Three Implementation Approaches

The project demonstrates three principal stages.

### 3.1 Recursive Approach

Recursion directly expresses the mathematical recurrence.

For Fibonacci:

\[
F(n)=
\begin{cases}
0 & n=0\\
1 & n=1\\
F(n-1)+F(n-2) & n>1
\end{cases}
\]

Characteristics:

- Direct representation of the mathematical definition.
- Repeated calculations of overlapping states.
- Function-call overhead.
- Potential stack overflow for large inputs.

For Fibonacci, the time complexity is exponential:

\[
O(2^n)
\]

The recursive approach is useful for understanding how a problem is divided into smaller states, but it is generally inefficient when subproblems overlap.

### 3.2 Memoization

Memoization is top-down dynamic programming.

It retains recursion but stores previously calculated results.

The execution process is:

1. Request a state.
2. Check whether its result is already stored.
3. Return the cached result if available.
4. Otherwise, calculate the smaller dependencies.
5. Store the result.
6. Return the result.

For Fibonacci, each state is calculated once.

Time complexity:

\[
O(n)
\]

Space complexity:

\[
O(n)
\]

The space requirement includes the cache and recursive call stack.

### 3.3 Tabulation

Tabulation is bottom-up dynamic programming.

Instead of starting with the largest requested state, it starts with the smallest known states and calculates progressively larger states.

For Fibonacci:

\[
dp[0]=0
\]

\[
dp[1]=1
\]

\[
dp[i]=dp[i-1]+dp[i-2]
\]

The implementation follows this order:

| State | Calculation | Result |
|---|---|---:|
| dp[0] | Base case | 0 |
| dp[1] | Base case | 1 |
| dp[2] | dp[1] + dp[0] | 1 |
| dp[3] | dp[2] + dp[1] | 2 |
| dp[4] | dp[3] + dp[2] | 3 |
| dp[5] | dp[4] + dp[3] | 5 |

The dependency relationship determines the calculation order.

Every required smaller state must be available before its dependent state is evaluated.

For ordinary Fibonacci tabulation:

- Time complexity: \(O(n)\)
- Space complexity: \(O(n)\)

Tabulation avoids recursive call-stack overhead.

## 4. Understanding a One-Dimensional DP State

A one-dimensional DP problem generally uses an array:

\[
dp[0],dp[1],dp[2],\ldots,dp[n]
\]

Each position represents the answer to a smaller version of the original problem.

The meaning of the index depends on the problem.

| Problem | Meaning of dp[i] |
|---|---|
| Fibonacci | Fibonacci number at index i |
| Climbing Stairs | Number of ways to reach stair i |
| Minimum Cost Stairs | Minimum cost to reach position i |
| House Robber | Maximum money from the first i houses |
| Coin Change | Minimum coins required for amount i |

A DP array is not simply a collection of previously calculated numbers. Each state must have a precise definition.

## 5. Practice Problem 1: Fibonacci Number

### Problem

Calculate the nth Fibonacci number.

Each number is the sum of the two preceding numbers.

\[
F(n)=F(n-1)+F(n-2)
\]

Base cases:

\[
F(0)=0,\quad F(1)=1
\]

Example:

| n | Fibonacci |
|---:|---:|
| 0 | 0 |
| 1 | 1 |
| 2 | 1 |
| 3 | 2 |
| 4 | 3 |
| 5 | 5 |
| 6 | 8 |
| 7 | 13 |
| 8 | 21 |
| 9 | 34 |
| 10 | 55 |

### Implementation Decision

The Python, JavaScript, C++ and Java implementations provide a general DP model with recursive, memoized and tabulated evaluation.

They also demonstrate an optimized Fibonacci implementation using only two variables.

The optimized recurrence is:

\[
previous=0,\quad current=1
\]

For every iteration:

\[
(previous,current)=(current,previous+current)
\]

Complexity:

| Approach | Time | Auxiliary Space |
|---|---|---|
| Recursive | Exponential | O(n) stack |
| Memoized | O(n) | O(n) |
| Tabulated | O(n) | O(n) |
| Space optimized | O(n) | O(1) |

## 6. Practice Problem 2: Climbing Stairs

### Problem

A person needs to reach stair n.

At each step, the person can climb either one or two stairs.

Calculate the number of different ways to reach the destination.

The recurrence is:

\[
dp[i]=dp[i-1]+dp[i-2]
\]

Base cases:

\[
dp[0]=1
\]

\[
dp[1]=1
\]

The zero-stair state represents one valid way: taking no steps.

Example:

| Stair | Number of ways |
|---:|---:|
| 0 | 1 |
| 1 | 1 |
| 2 | 2 |
| 3 | 3 |
| 4 | 5 |
| 5 | 8 |
| 6 | 13 |

### Important Distinction

Fibonacci and Climbing Stairs have similar recurrences but different base-case meanings.

Fibonacci starts with 0 and 1.

Climbing Stairs starts with 1 and 1 because the empty path is counted as one valid arrangement.

This distinction demonstrates why understanding the state definition is essential.

Complexity:

- Time: O(n)
- Tabulation space: O(n)
- Optimized space: O(1)

## 7. Practice Problem 3: Minimum Cost Climbing Stairs

### Problem

Each stair has an associated cost.

A person can start from stair 0 or stair 1 and move either one or two positions forward.

The objective is to reach the top with minimum total cost.

Example:

`cost = [10, 15, 20]`

The optimal route is to start at stair 1, pay 15, and reach the top.

Answer: 15.

### State Definition

Let:

\[
dp[i]=\text{minimum cost required to reach position }i
\]

The top is represented by position n.

The recurrence is:

\[
dp[i]=\min(
dp[i-1]+cost[i-1],
dp[i-2]+cost[i-2]
)
\]

Base cases:

\[
dp[0]=0,\quad dp[1]=0
\]

### Why This Is Different

Fibonacci and Climbing Stairs combine alternative paths using addition.

Minimum Cost Climbing Stairs chooses the least expensive alternative.

The recurrence therefore uses the minimum operation rather than counting all possible paths.

Complexity:

- Time: O(n)
- Space: O(n)

## 8. Practice Problem 4: House Robber

### Problem

A robber wants to collect the maximum amount of money from a row of houses.

Adjacent houses cannot both be robbed because the security system detects consecutive robberies.

Example:

`houses = [2, 7, 9, 3, 1]`

The optimal selection is:

- House 0: 2
- House 2: 9
- House 4: 1

Maximum amount:

\[
2+9+1=12
\]

### State Definition

\[
dp[i]=\text{maximum money obtainable from the first }i\text{ houses}
\]

At every house, there are two alternatives.

**Option 1: Skip the current house**

\[
dp[i-1]
\]

**Option 2: Rob the current house**

\[
dp[i-2]+nums[i-1]
\]

The recurrence is:

\[
dp[i]=\max(dp[i-1],dp[i-2]+nums[i-1])
\]

Base cases:

\[
dp[0]=0
\]

\[
dp[1]=nums[0]
\]

### Important Concept

House Robber introduces a decision-based recurrence.

The algorithm compares two alternatives and retains the better result.

This is a common pattern in optimization problems.

Complexity:

- Time: O(n)
- Space: O(n)
- Space-optimized implementation: O(1)

## 9. Practice Problem 5: Coin Change

### Problem

Given a collection of coin denominations and a target amount, determine the minimum number of coins required to form that amount.

Each denomination can be used an unlimited number of times.

Example:

`coins = [1, 2, 5]`

`amount = 11`

An optimal combination is:

\[
5+5+1=11
\]

Minimum number of coins:

\[
3
\]

### State Definition

\[
dp[a]=\text{minimum number of coins needed for amount }a
\]

Base case:

\[
dp[0]=0
\]

For each denomination c:

\[
dp[a]=\min(dp[a],dp[a-c]+1)
\]

The transition is allowed only when:

\[
c\leq a
\]

An unreachable state is represented by infinity in the Python and JavaScript implementations and by a large sentinel value in C++ and Java.

### Unreachable Amounts

Consider:

`coins = [2, 4]`

`amount = 7`

No combination can form 7.

The algorithm must report that the amount is unreachable rather than returning an incorrect minimum.

Complexity:

Let n represent the target amount and k represent the number of distinct denominations.

- Time: O(n × k)
- Space: O(n)

## 10. Comparing the Five Problems

| Problem | Operation | Base State | Typical Time |
|---|---|---|---|
| Fibonacci | Sum | 0, 1 | O(n) |
| Climbing Stairs | Sum | 1, 1 | O(n) |
| Minimum Cost Stairs | Minimum | 0, 0 | O(n) |
| House Robber | Maximum | 0, first house | O(n) |
| Coin Change | Minimum | 0 | O(n × k) |

The five problems represent different DP patterns:

- Counting: Fibonacci and Climbing Stairs.
- Minimum-cost optimization: Minimum Cost Climbing Stairs.
- Choice-based maximization: House Robber.
- Repeated denomination selection: Coin Change.

## 11. General Tabulation Workflow

A practical method for solving a new 1D DP problem is:

### Step 1: Define the State

Determine exactly what `dp[i]` represents.

Do not begin implementation before establishing its meaning.

### Step 2: Identify Base Cases

Find the smallest states whose answers are already known.

### Step 3: Derive the Recurrence

Determine how the current state depends on smaller states.

### Step 4: Determine the Evaluation Order

Identify which states must be calculated first.

For ordinary one-dimensional prefix DP, this is often increasing index order.

### Step 5: Initialize the DP Table

Allocate sufficient space and assign all required base cases.

### Step 6: Fill the Table

Calculate every remaining state using its recurrence.

### Step 7: Return the Correct State

The answer is not always `dp[n-1]`.

For example, Minimum Cost Climbing Stairs and the supplied House Robber implementation use a state representing the first n positions, so their result is `dp[n]`.

### Step 8: Test Edge Cases

Check:

- Empty input.
- A single element.
- Zero target.
- Unreachable states.
- Invalid input values.
- Large inputs.
- Boundary conditions.

## 12. Space Optimization

A full DP table is not always necessary.

If a state depends only on a fixed number of previous states, older values can sometimes be discarded.

For Fibonacci:

\[
dp[i]=dp[i-1]+dp[i-2]
\]

Only two previous values are needed.

Instead of retaining the complete array, maintain:

- `previous`
- `current`

This reduces auxiliary space from O(n) to O(1).

The same approach works for Climbing Stairs.

House Robber also permits O(1) space because each state depends only on the previous two states.

Coin Change is different: each amount may depend on many earlier amounts, so the full one-dimensional table is retained.

Space optimization should preserve the required dependency information.

## 13. Complexity Analysis

| Approach | Time | Space | Main Characteristic |
|---|---|---|---|
| Plain recursion | Often exponential | O(n) stack | Repeated calculations |
| Memoization | Usually polynomial | O(n) cache and stack | Calculates requested states |
| Tabulation | Usually polynomial | O(n) table | Calculates states in order |
| Optimized tabulation | Problem-dependent | Often O(1) | Retains only necessary states |

The precise complexity depends on the recurrence.

For Coin Change, the number of denominations also affects runtime.

The generic recurrence engine in the source implementations evaluates dependency choices. Its complexity includes the number of states and the number of dependencies evaluated per state.

## 14. Implementation Architecture

### Python

The Python implementation uses:

- `dataclass` for problem configuration.
- `Enum` for recurrence operations.
- Dictionaries for base states.
- Lists for tabulation.
- `lru_cache` for memoization.
- Functions for problem construction.
- Assertions for correctness checks.
- `perf_counter` for execution timing.

The `DPProblem` abstraction separates recurrence definitions from evaluation strategies.

### JavaScript

The JavaScript implementation uses:

- Classes for problem modeling.
- `Map` for cached states and base cases.
- Arrays for bottom-up state storage.
- `Set`-equivalent uniqueness through `Set` for coin denominations.
- Promises and asynchronous execution.
- `EventTarget` for an event-driven completion example.
- `performance.now()` for timing.
- Node.js assertions for validation.

The recurrence engine separates policy from execution and demonstrates event-driven integration.

### C++17

The C++ implementation uses:

- Structs for recurrence dependencies.
- Enums for calculation operations.
- STL vectors and maps.
- Lambda expressions for recurrence definitions.
- `std::function` for recursive evaluation.
- Exceptions for invalid inputs.
- Assertions for testing.
- `steady_clock` for timing.

The C++ design emphasizes explicit state management and efficient indexed storage.

### Java 17

The Java implementation uses:

- Records for immutable dependency and choice types.
- Interfaces for recurrence definitions.
- Enums for operations.
- Collections for DP states.
- Streams for recurrence alternatives.
- Immutable base-case maps.
- Custom exceptions.
- `Math.addExact` for overflow detection.

The domain model separates recurrence definitions from evaluation services.

### PostgreSQL

The SQL implementation uses:

- A dedicated `dp_lab` schema.
- A problem catalog.
- Practice-case records.
- Execution records.
- Individual DP-state records.
- PL/pgSQL functions for tabulation.
- Recursive CTEs for recursive Fibonacci.
- Procedures for recording executions.
- Constraints for data integrity.
- Indexes for retrieval.
- Views for reporting.
- Transactions for execution validation.

The database implementation demonstrates how DP results can be stored, inspected, compared and reported.

## 15. PostgreSQL Data Model

The relational structure is:

    problem_catalog
          |
          | 1:N
          |
      practice_case

    problem_catalog
          |
          | 1:N
          |
        dp_run
          |
          | 1:N
          |
        dp_state

Each execution records:

- The problem being evaluated.
- The input values.
- The target state.
- The calculated result.
- The execution status.
- The execution duration.
- The execution timestamp.

Individual state records retain the intermediate results.

This makes the progression through a DP table inspectable instead of storing only the final answer.

## 16. Validation and Failure Handling

The implementations include meaningful input checks.

| Failure | Expected Handling |
|---|---|
| Negative DP size | Reject input |
| Negative target amount | Reject input |
| Zero coin denomination | Reject input |
| Negative cost | Reject input |
| Invalid base-state index | Reject problem definition |
| Forward dependency | Reject recurrence |
| Unreachable coin amount | Return unreachable result |
| Arithmetic overflow | Detect where supported |
| Empty house array | Return zero |
| Empty stair-cost array | Return zero |

The implementations also compare memoized and tabulated results to identify recurrence or evaluation errors.

A production implementation should also define explicit limits for input size, execution time, memory consumption and numeric range.

## 17. Correctness Considerations

Tabulation correctness depends on three conditions.

**Base-case correctness**

Every initialized state must represent a valid solution to the corresponding subproblem.

**Recurrence correctness**

The recurrence must account for every valid alternative without introducing invalid transitions.

**Evaluation-order correctness**

Every dependency must be calculated before the state that uses it.

For these implementations, dependencies refer only to earlier indices. Consequently, processing states in increasing order produces the required evaluation order.

The recurrence validation in the source files enforces this property.

The test cases also compare memoization and tabulation for the same target.

## 18. Important Limitations

- The general recurrence engine is designed for acyclic, backward-dependent one-dimensional states.
- Not every DP problem can be represented by a single array.
- Some problems require two-dimensional tables or additional state dimensions.
- Fibonacci and Climbing Stairs use fixed-width integer implementations in Java, C++ and PostgreSQL, so large values require a wider numeric representation or arbitrary-precision arithmetic.
- The recursive implementations can exceed practical stack limits for sufficiently large inputs.
- Timing results depend on runtime conditions and should not be treated as formal performance benchmarks.
- Coin Change uses the standard unbounded minimum-coins recurrence and does not reconstruct the selected coin combination.

## 19. Final Conceptual Distinction

The transition from recursion to tabulation is primarily a change in evaluation strategy.

| Feature | Recursive | Memoized | Tabulated |
|---|---|---|---|
| Evaluation direction | Top-down | Top-down | Bottom-up |
| Stores previous results | No | Yes | Yes |
| Recursion required | Yes | Yes | No |
| Repeated calculations | Yes | Avoided | Avoided |
| State calculation order | Demand-driven | Demand-driven | Explicit |

The central principle is:

\[
\boxed{
\text{Identify states}
\rightarrow
\text{Define recurrence}
\rightarrow
\text{Initialize base cases}
\rightarrow
\text{Fill the table}
\rightarrow
\text{Return the answer}
}
\]

Bottom-up tabulation turns a recursive dependency structure into an ordered sequence of calculations. Its effectiveness depends on defining states correctly, deriving valid transitions and selecting an evaluation order that respects all dependencies.
