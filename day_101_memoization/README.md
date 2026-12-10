# Memoization: Converting Recursive Problems into Efficient Solutions

## 1. Problem Definition

Memoization is an optimization technique that stores the results of previously solved problems and reuses them when the same problem occurs again.

It is particularly useful for recursive problems containing overlapping subproblems.

A conventional recursive algorithm can repeatedly calculate identical states. Memoization reduces these repeated calculations by maintaining a cache.

The central principle is:

**Calculate each distinct state once, store its result, and reuse that result whenever the state is requested again.**

Memoization is commonly implemented using:

- Dictionaries or hash maps.
- Arrays.
- Sets of computed states.
- Database cache tables.
- Function-level caches.

## 2. Recursive Problems and Overlapping Subproblems

Consider the Fibonacci sequence:

\[
F(n)=F(n-1)+F(n-2)
\]

With the base cases:

\[
F(0)=0,\qquad F(1)=1
\]

The recursive calculation of \(F(5)\) produces:

\[
F(5)=F(4)+F(3)
\]

Both branches require smaller Fibonacci values. The same states appear repeatedly.

Without memoization, the recursive algorithm performs exponential work.

Its time complexity is:

\[
O(2^n)
\]

With memoization, each state is calculated once.

The time complexity becomes:

\[
O(n)
\]

The cache requires:

\[
O(n)
\]

additional space.

## 3. Memoization Mechanism

Memoization follows four operations:

1. Receive the current problem state.
2. Check whether its result exists in the cache.
3. Return the cached result when available.
4. Otherwise, solve the smaller subproblems, store the result, and return it.

### General execution flow

    Recursive Function
           |
           v
      Validate Input
           |
           v
       Check Cache
           |
       +---+---+
       |       |
     Found   Missing
       |       |
       v       v
     Return   Solve Smaller
     Cached   Subproblems
       |       |
       |       v
       |     Store Result
       |       |
       +---+---+
           |
           v
       Return Result

A cache lookup is generally an average \(O(1)\) operation with a hash map.

The total complexity depends on the number of distinct states and the work required to calculate each state.

## 4. Top-Down and Bottom-Up Approaches

Memoization and tabulation are two related dynamic programming approaches.

| Property | Top-down memoization | Bottom-up tabulation |
|---|---|---|
| Execution | Recursive | Iterative |
| Starting point | Original problem | Smallest subproblems |
| Cache | Usually required | DP table or variables |
| Repeated calculations | Avoided | Avoided |
| Stack usage | Uses recursion | No recursive stack |
| State evaluation | Usually on demand | Usually systematic |
| Implementation | Natural for recursive problems | Natural for ordered dependencies |

Top-down memoization preserves the original recursive problem structure.

Bottom-up tabulation computes smaller states first and uses their results to calculate larger states.

Both approaches can achieve the same time complexity, although their memory consumption and execution characteristics may differ.

## 5. Fibonacci Sequence

### Mathematical definition

\[
F(n)=
\begin{cases}
0 & n=0\\
1 & n=1\\
F(n-1)+F(n-2) & n>1
\end{cases}
\]

### Example

| Input | Output |
|---:|---:|
| 0 | 0 |
| 1 | 1 |
| 2 | 1 |
| 3 | 2 |
| 5 | 5 |
| 10 | 55 |
| 20 | 6765 |

### Recursive implementation

The recursive implementation directly represents the mathematical recurrence.

Its disadvantage is repeated evaluation of the same states.

For example, calculating \(F(5)\) requires \(F(3)\) through multiple branches.

### Memoized implementation

The memoized implementation stores previously calculated Fibonacci values.

The first request for a state calculates and stores its result. Subsequent requests retrieve that result.

### Bottom-up implementation

The bottom-up implementation maintains only the previous two values.

It therefore achieves:

- Time complexity: \(O(n)\).
- Auxiliary space complexity: \(O(1)\).

This is more space-efficient than maintaining the complete memoization table when only one Fibonacci result is needed.

## 6. Climbing Stairs

### Problem definition

A person wants to reach the top of a staircase containing \(n\) stairs.

Each movement can cover either one or two stairs.

Determine the number of distinct ways to reach the top.

### Recurrence

\[
W(n)=W(n-1)+W(n-2)
\]

Base cases:

\[
W(0)=1,\qquad W(1)=1
\]

The empty staircase has one valid arrangement: making no movement.

### Example

For five stairs, the valid sequences include:

- 1, 1, 1, 1, 1
- 1, 1, 1, 2
- 1, 1, 2, 1
- 1, 2, 1, 1
- 2, 1, 1, 1
- 1, 2, 2
- 2, 1, 2
- 2, 2, 1

Therefore:

\[
W(5)=8
\]

### Generalized stair transitions

The problem can be extended to allow different movement sizes.

For example:

\[
S=\{1,2,3\}
\]

The recurrence becomes:

\[
W(n)=W(n-1)+W(n-2)+W(n-3)
\]

More generally:

\[
W(n)=\sum_{s\in S,\ s\leq n}W(n-s)
\]

This requires a clearly defined set of allowed transitions.

The implementations validate step sizes and reject zero, negative, or duplicate movements.

## 7. Grid Path Counting

### Problem definition

A grid contains a starting cell at the top-left corner and a destination at the bottom-right corner.

Movement is restricted to:

- Right.
- Down.

The objective is to calculate the number of valid paths.

### Recurrence

Let \(P(r,c)\) represent the number of paths from cell \((r,c)\) to the destination.

Then:

\[
P(r,c)=P(r+1,c)+P(r,c+1)
\]

The destination has one valid path:

\[
P(R-1,C-1)=1
\]

A position outside the grid has zero valid paths.

### Obstacle handling

Some cells can be blocked.

If a cell is blocked:

\[
P(r,c)=0
\]

The recursive algorithm must check blocked cells before calculating their successors.

### Example

For a 3 × 3 grid without obstacles, there are six valid paths.

The possible paths are determined by two downward movements and two rightward movements.

The number of arrangements is:

\[
\frac{4!}{2!2!}=6
\]

When obstacles exist, the recursive memoized implementation avoids calculating the same grid position repeatedly.

The bottom-up implementation uses a one-dimensional DP array, reducing auxiliary space from \(O(RC)\) to \(O(C)\).

## 8. State Representation

A memoization algorithm requires an appropriate state representation.

| Problem | State | Stored result |
|---|---|---|
| Fibonacci | Integer \(n\) | Fibonacci value |
| Climbing stairs | Remaining stairs | Number of valid sequences |
| General stair counting | Remaining stairs and transition policy | Number of valid sequences |
| Grid paths | Row and column | Number of remaining paths |
| Obstacle-aware grid | Grid identifier, row, column | Number of valid paths |

A state must contain all information that affects its result.

For example, grid path calculations with obstacles must distinguish different grid configurations.

Using only row and column as a cache key would be incorrect if the same cache were shared between grids with different obstacles.

## 9. Python Implementation

File: `memoization.py`

The Python implementation provides a reusable memoization decorator and specialized problem-solving classes.

### Important mechanisms

**Memoization decorator**

The `memoize` decorator uses a dictionary to store function results.

Its wrapper performs cache lookup before executing the original function.

It also maintains hit and miss statistics.

**Dataclasses**

`CacheStatistics` represents cache performance measurements.

`GridPathSolver` models a grid, its obstacles, and its cached states.

**Dictionary-based caching**

The dictionary provides average constant-time lookup for hashable keys.

**Set-based obstacle detection**

A set makes blocked-cell membership checks efficient.

**Assertions**

The test functions verify mathematical results, invalid inputs, and agreement between recursive and iterative implementations.

**Performance measurement**

The `perf_counter` function measures execution time with a high-resolution performance clock.

### Important limitation

Python recursive algorithms are constrained by the interpreter's recursion limit.

For large inputs, iterative dynamic programming is generally preferable.

## 10. JavaScript Implementation

File: `memoization.js`

The JavaScript implementation emphasizes event-driven computation and cache management.

### Important mechanisms

**Map-based cache**

The `Map` collection stores computation results.

The implementation includes a bounded least-recently-used cache policy.

When the maximum number of entries is reached, the least recently accessed entry is evicted.

**BigInt arithmetic**

JavaScript's ordinary `Number` type cannot represent every large integer exactly.

The implementations use `BigInt` for exact integer calculations.

**Recursive function factory**

`memoizeRecursive` creates a recursive function whose internal calls pass through the same memoization mechanism.

**Asynchronous memoization**

`AsyncMemoizer` stores pending promises immediately.

This prevents concurrent requests for the same computation from starting duplicate operations.

Failed promises are removed from the cache so that a later request can retry.

### Practical application

Asynchronous memoization is useful when repeated requests depend on expensive operations, such as:

- Remote data retrieval.
- Repeated database reads.
- Shared computation services.
- Concurrent application requests.

Cache keys must represent the complete computation input.

## 11. C++17 Implementation

File: `memoization.cpp`

The C++ implementation emphasizes explicit domain modeling, STL containers, and integer safety.

### Important mechanisms

**unordered_map**

Used by the Fibonacci service for average constant-time cache lookup.

**map**

Used for ordered state storage in the climbing stairs and grid path services.

**set**

Used to represent blocked grid positions.

**Structs**

`CacheStatistics` and `Position` provide explicit data structures.

**Classes**

Separate services manage Fibonacci, stair counting, and grid path calculations.

**Overflow protection**

Unsigned integer addition is checked before execution.

This prevents silent wraparound when results exceed the representable range.

### Compilation

The program can be compiled using:

`g++ -std=c++17 -O2 -Wall -Wextra -pedantic memoization.cpp -o memoization`

Execution:

`./memoization`

The unsigned 64-bit representation imposes a numerical limit. Arbitrarily large results require a different representation, such as a multiprecision integer library.

## 12. Java 17 Implementation

File: `Memoization.java`

The Java implementation uses an enterprise-oriented service structure.

### Important mechanisms

**Records**

`CacheStatistics` and `Cell` represent immutable data values.

**Interfaces**

`TransitionPolicy` separates allowed stair movements from the algorithm that evaluates them.

**Immutable collections**

The transition policy copies and validates its configuration.

Grid obstacle sets are also copied before use.

**Service classes**

Separate service classes handle Fibonacci, climbing stairs, configurable transitions, and grid paths.

**Math.addExact**

This method detects integer overflow instead of silently producing an incorrect result.

**Optional**

The generic cache uses `Optional` to distinguish an absent value from an available value.

### Enterprise design consideration

A production cache may require:

- Thread-safe access.
- Bounded storage.
- Expiration policies.
- Cache invalidation.
- Monitoring.
- Persistent storage.
- Explicit consistency rules.

The example cache synchronizes individual operations, but the recursive problem-solving services are designed for sequential execution rather than concurrent mutation of their internal caches.

## 13. PostgreSQL Implementation

File: `memoization.sql`

The PostgreSQL implementation demonstrates persistent memoization using relational tables and PL/pgSQL functions.

### Database architecture

    memoization
        |
        +-- computation
        |       |
        |       +-- computation registry
        |
        +-- memo_cache
        |       |
        |       +-- stored computation states
        |
        +-- cache_statistics
        |       |
        |       +-- hits and misses
        |
        +-- grid_problem
        |       |
        |       +-- grid_obstacle
        |
        +-- cache_performance_report

### Computation registry

The `computation` table identifies individual problem categories.

Each cache entry references a computation identifier.

This prevents unrelated problem categories from sharing the same cache namespace.

### Persistent memoization cache

The `memo_cache` table stores:

- Computation identifier.
- JSONB state key.
- Computed result.
- Creation timestamp.
- Last-access timestamp.
- Number of repeated accesses.

The composite primary key prevents duplicate entries for the same computation and state.

### JSONB state keys

Fibonacci and climbing stairs use an integer state represented as JSONB.

Grid path counting uses three dimensions:

- Grid identifier.
- Row.
- Column.

Including the grid identifier prevents collisions between different grid configurations.

### Cache statistics

The `cache_statistics` table tracks:

- Cache hits.
- Cache misses.
- Computations.

The `cache_performance_report` view provides an aggregated report.

### Grid integrity

The `grid_problem` table stores grid dimensions.

The `grid_obstacle` table stores blocked coordinates.

A trigger checks that inserted obstacle positions are within the grid boundaries.

### Recursive SQL functions

The PL/pgSQL functions implement:

- `fibonacci_memoized`.
- `fibonacci_tabulated`.
- `climbing_stairs_memoized`.
- `count_general_stairs`.
- `grid_paths_memoized`.

The grid implementation uses a separate recursive state function to evaluate individual cells.

### Transaction handling

The SQL script includes a transaction and savepoint demonstration.

Cache deletion can be executed through the `clear_computation_cache` procedure.

Database-level persistence allows computed states to survive beyond an individual application function call.

### Database concurrency consideration

The example demonstrates persistent state reuse, but concurrent requests can still calculate the same missing state simultaneously.

The primary key and `ON CONFLICT` handling preserve cache integrity, but they do not guarantee that a computation is performed only once across concurrent database sessions.

Production systems requiring single-flight computation need additional transaction coordination or locking.

## 14. Complexity Analysis

Let:

- \(n\) represent the input size.
- \(R\) represent the number of grid rows.
- \(C\) represent the number of grid columns.
- \(K\) represent the number of allowed stair transitions.

| Problem | Naive recursive time | Memoized time | Memoized space |
|---|---:|---:|---:|
| Fibonacci | \(O(2^n)\) | \(O(n)\) | \(O(n)\) |
| Climbing stairs | \(O(2^n)\) | \(O(n)\) | \(O(n)\) |
| General stair counting | Exponential in general | \(O(nK)\) | \(O(n)\) |
| Grid path counting | Exponential in path depth | \(O(RC)\) | \(O(RC)\) |

For the bottom-up implementations:

| Problem | Time | Auxiliary space |
|---|---:|---:|
| Fibonacci | \(O(n)\) | \(O(1)\) |
| Climbing stairs | \(O(n)\) | \(O(1)\) |
| General stair counting | \(O(nK)\) | \(O(n)\) |
| Grid path counting | \(O(RC)\) | \(O(C)\) |

These complexities assume constant-time arithmetic operations. Large integer arithmetic requires additional computational work as the number of digits increases.

## 15. Important Edge Cases

| Condition | Expected behavior |
|---|---|
| Fibonacci input is zero | Return zero |
| Fibonacci input is one | Return one |
| Negative input | Reject |
| Non-integer input | Reject |
| Zero stairs | Return one |
| One stair | Return one |
| Empty transition set | Reject |
| Duplicate transitions | Reject |
| Zero or negative movement | Reject |
| One-cell grid | Return one if unblocked |
| Blocked starting cell | Return zero |
| Blocked destination | Return zero |
| Out-of-range obstacle | Reject |
| Repeated state | Retrieve cached result |
| Integer overflow | Detect or use larger integer representation |
| Failed asynchronous computation | Remove failed pending result |

## 16. Cache Design and Security

Memoization improves performance, but cache management introduces additional engineering concerns.

### Cache correctness

A cache key must include every input that can influence the result.

Incorrect state representation can return results from unrelated computations.

### Memory management

Unbounded caches can consume excessive memory.

Possible controls include:

- Maximum entry counts.
- Least-recently-used eviction.
- Time-based expiration.
- Explicit invalidation.
- Cache partitioning.

### Persistent cache integrity

Database caches should enforce unique state keys and valid result values.

Transactions and appropriate constraints prevent inconsistent stored records.

### Input validation

Input validation prevents invalid states from entering recursive computations.

Large recursive inputs also require explicit operational limits to avoid excessive stack consumption.

### Sensitive information

Cache keys should not contain passwords, authentication tokens, or unnecessary personal information.

Persistent caches should use appropriate access permissions and data-retention controls.

## 17. Testing and Verification

The five implementations include demonstrations or validation of:

- Fibonacci base cases.
- Fibonacci recursive and iterative agreement.
- Climbing stairs base cases.
- General movement combinations.
- Grid path counting.
- Obstacle-aware path counting.
- Invalid inputs.
- Invalid transitions.
- Out-of-range grid positions.
- Cache reuse.
- Integer overflow handling where applicable.

A useful correctness property is:

\[
f_{\text{memoized}}(n)=f_{\text{tabulated}}(n)
\]

For each supported input, the two implementations should return the same mathematical result.

Performance measurements should use identical inputs and equivalent computation conditions. Warm-cache and cold-cache measurements should be distinguished because they measure different execution behavior.

## 18. Execution Instructions

| File | Runtime |
|---|---|
| `memoization.py` | Python 3.10+ |
| `memoization.js` | Node.js 18+ |
| `memoization.cpp` | C++17 compiler |
| `Memoization.java` | Java 17 |
| `memoization.sql` | PostgreSQL 15+ |

Python:

`python memoization.py`

JavaScript:

`node memoization.js`

C++17:

`g++ -std=c++17 -O2 -Wall -Wextra -pedantic memoization.cpp -o memoization`

`./memoization`

Java:

`javac Memoization.java`

`java Memoization`

PostgreSQL:

Execute `memoization.sql` using a PostgreSQL client connected to a database in which the executing role has permission to create schemas, tables, functions, triggers, and procedures.

The SQL script creates its own `memoization` schema.

## 19. Key Terminology

| Term | Meaning |
|---|---|
| Recursion | A function calling itself to solve smaller problems |
| Base case | A condition that terminates recursive evaluation |
| Recursive case | A rule that reduces a problem into smaller states |
| Subproblem | A smaller problem derived from the original problem |
| Overlapping subproblems | Repeated occurrences of identical states |
| Memoization | Storing results of previously solved states |
| Cache hit | A requested result is already stored |
| Cache miss | A requested result must be calculated |
| Cache eviction | Removing stored entries to control memory |
| Dynamic programming | Solving structured problems through reusable subproblem results |
| Top-down | Starting from the original problem and recursively solving dependencies |
| Bottom-up | Calculating smaller states before larger states |
| State transition | A rule connecting one problem state to another |
| State space | The collection of distinct states an algorithm may evaluate |
| Tabulation | Storing results in an iterative DP table |
| LRU | Least Recently Used cache eviction policy |

## 20. Practical Applications

Memoization is useful when a problem has overlapping subproblems and a manageable state space.

Examples include:

- Recursive sequence calculations.
- Path counting.
- Combinatorial counting.
- Resource allocation.
- State-space search.
- Parsing and expression evaluation.
- Repeated configuration evaluation.
- Dependency analysis.
- Optimization problems.
- Repeated data transformation.

The decision to use memoization should consider the number of distinct states, the cost of calculating each state, the memory required to retain results, and whether cached values remain valid for subsequent requests.
