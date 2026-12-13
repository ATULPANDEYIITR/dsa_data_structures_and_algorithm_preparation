# 2D Dynamic Programming

## 1. Overview

This project implements three fundamental grid-based Dynamic Programming problems using five technologies:

1. Python 3
2. JavaScript (Node.js)
3. C++17
4. Java 17
5. PostgreSQL

The implementations solve the same three problems independently.

- Unique Paths
- Minimum Path Cost
- Maximum Collection

The main learning objective is understanding how a two-dimensional grid can be processed using Dynamic Programming states and transitions.

## 2. Problem Definition

Given a matrix with `m` rows and `n` columns, calculate an optimal result by moving from the top-left cell to the bottom-right cell.

Allowed movements:

- Right: `(r, c + 1)`
- Down: `(r + 1, c)`

Diagonal movement is not allowed.

### Problem A: Unique Paths

Count the number of possible paths from the starting cell to the destination.

Grid interpretation:

- `0` represents an available cell.
- `1` represents an obstacle.

A path cannot pass through an obstacle.

DP transition:

`dp[r][c] = dp[r-1][c] + dp[r][c-1]`

If a cell is blocked:

`dp[r][c] = 0`

Initial state:

`dp[0][0] = 1` when the starting cell is available.

Example:

Input grid:

    0 0 0
    0 1 0
    0 0 0

Output:

    2

### Problem B: Minimum Path Cost

Find the minimum total cost of a path from the starting cell to the destination.

Every visited cell contributes its value.

DP transition:

`dp[r][c] = grid[r][c] + min(dp[r-1][c], dp[r][c-1])`

Initial state:

`dp[0][0] = grid[0][0]`

Example:

Input grid:

    1 3 1
    1 5 1
    4 2 1

Output:

    7

The optimal path has a total cost of 7.

### Problem C: Maximum Collection

Find the maximum total value collected along a valid path.

Every visited cell contributes its value.

DP transition:

`dp[r][c] = grid[r][c] + max(dp[r-1][c], dp[r][c-1])`

Initial state:

`dp[0][0] = grid[0][0]`

Example:

Input grid:

    1 2 3
    4 5 6
    7 8 9

Output:

    21

One optimal path is:

    1 → 4 → 7 → 8 → 9

Total:

    29

## 3. Understanding Matrix States

A DP state represents the answer to a smaller subproblem.

For grid problems:

`dp[r][c]`

represents the optimal answer for reaching cell `(r, c)` from the starting cell.

Each cell depends on its previously processed neighbors.

| Previous state | Movement |
|---|---|
| `dp[r-1][c]` | From above |
| `dp[r][c-1]` | From left |

The current state is calculated using these previously established values.

This is called a state transition.

## 4. Row and Column Movement

The algorithms process the matrix from top-left to bottom-right.

For each cell:

1. Identify its row.
2. Identify its column.
3. Read the current cell value.
4. Check the available previous states.
5. Calculate the new DP value.
6. Store the result.

The traversal order matters because a state must be calculated only after its dependencies are available.

## 5. Space Optimization

A traditional two-dimensional DP implementation requires:

`O(rows × columns)` space.

These implementations use a one-dimensional DP array.

Instead of maintaining every previous row, they maintain only the information required for the current row.

For each column:

- The existing `dp[c]` represents the value from above.
- The updated `dp[c-1]` represents the value from the left.

This reduces auxiliary space to:

`O(columns)`

The original input matrix still requires `O(rows × columns)` storage.

## 6. Implementation Details

### Python

File: `main.py`

Features:

- Python lists for matrix representation.
- One-dimensional DP arrays.
- Arbitrary-precision integers.
- Grid dimension validation.
- Rectangular matrix validation.
- Exception handling.

Run:

    python main.py

### JavaScript

File: `main.js`

Features:

- Node.js execution.
- Array-based DP.
- Safe integer validation.
- Overflow detection using `Number.isSafeInteger`.
- Input validation.
- CommonJS exports for reuse.

Run:

    node main.js

### C++17

File: `main.cpp`

Features:

- STL vectors.
- `int64_t` numeric representation.
- Checked integer addition.
- Constant-time DP state updates.
- Exception handling.
- Fast standard input/output.

Compile:

    g++ -std=c++17 -O2 -Wall -Wextra -pedantic main.cpp -o main

Run:

    ./main

On Windows PowerShell:

    g++ -std=c++17 -O2 -Wall -Wextra -pedantic main.cpp -o main.exe

    .\main.exe

### Java 17

File: `Main.java`

Features:

- Java arrays.
- `BigInteger` for unique path counts.
- `long` for path costs and collection values.
- `Math.addExact` for overflow detection.
- StringTokenizer-based input processing.
- Exception handling.

Compile:

    javac Main.java

Run:

    java Main

### PostgreSQL

File: `main.sql`

Features:

- Reusable PL/pgSQL function.
- Two-dimensional PostgreSQL arrays.
- One-dimensional DP storage.
- `NUMERIC` arithmetic.
- Input validation.
- NULL rejection.
- Built-in SQL test cases.

Execute:

    psql -U postgres -d postgres -f main.sql

Call the function:

    SELECT grid_dynamic_programming(
        'MIN_PATH_COST',
        ARRAY[
            [1, 3, 1],
            [1, 5, 1],
            [4, 2, 1]
        ]::BIGINT[][]
    );

## 7. Input Format

All four command-line implementations use the same input format.

    MODE ROWS COLS
    GRID_VALUES

The grid values must be supplied in row-major order.

Supported modes:

| Mode | Purpose |
|---|---|
| UNIQUE_PATHS | Count valid paths |
| MIN_PATH_COST | Find minimum total cost |
| MAX_COLLECTION | Find maximum collected value |

### Example 1: Unique Paths

Input:

    UNIQUE_PATHS 3 3
    0 0 0
    0 1 0
    0 0 0

Output:

    2

### Example 2: Minimum Path Cost

Input:

    MIN_PATH_COST 3 3
    1 3 1
    1 5 1
    4 2 1

Output:

    7

### Example 3: Maximum Collection

Input:

    MAX_COLLECTION 3 3
    1 2 3
    4 5 6
    7 8 9

Output:

    29

## 8. Validation and Edge Cases

The implementations address the following conditions:

| Condition | Expected handling |
|---|---|
| Empty matrix | Reject |
| Empty row | Reject |
| Unequal row lengths | Reject |
| Zero dimensions | Reject |
| Excessive grid size | Reject |
| Invalid operation | Reject |
| Missing values | Reject |
| Extra command-line values | Reject |
| Invalid obstacle values | Reject |
| Negative cell values | Supported for cost and collection |
| Single-cell grid | Supported |
| Blocked starting cell | Zero unique paths |
| Blocked destination | Zero unique paths |
| Integer overflow | Detect or prevent |

Maximum supported grid size:

`1,000,000 cells`

Numeric considerations:

- Python supports arbitrary-precision integers.
- JavaScript validates safe integer arithmetic.
- C++17 uses checked signed 64-bit arithmetic.
- Java uses arbitrary-precision integers for path counts and checked 64-bit arithmetic for costs.
- PostgreSQL uses `NUMERIC` for intermediate calculations and results.

## 9. Complexity Analysis

Let:

- `m` = number of rows.
- `n` = number of columns.

Every algorithm processes each cell exactly once.

| Algorithm | Time complexity | Auxiliary space |
|---|---|---|
| Unique Paths | O(m × n) | O(n) |
| Minimum Path Cost | O(m × n) | O(n) |
| Maximum Collection | O(m × n) | O(n) |

Input matrix storage:

`O(m × n)`

Total space including input:

`O(m × n)`

The optimized DP storage is:

`O(n)`

## 10. Important Technical Considerations

### Why use Dynamic Programming?

Grid problems frequently contain overlapping subproblems.

Multiple possible paths can reach the same cell.

Recalculating the optimal result for that cell wastes computation.

Dynamic Programming stores previously calculated results and reuses them.

### Why use a one-dimensional array?

Only the previous row and the already updated current row are needed.

This allows the two-dimensional DP matrix to be compressed into one dimension.

### Why initialize the first cell separately?

The starting cell has no previous row or column.

It establishes the initial DP state from which all subsequent states are calculated.

### Why process from left to right?

The current cell depends on:

- Its previous-row value.
- Its current-row left value.

Processing from left to right ensures that both required states are available.

### Negative values

Minimum path cost and maximum collection support negative cell values because movement is restricted to right and down, preventing cycles.

### Obstacles

The unique-path algorithm treats blocked cells as states that cannot contribute any valid path.

## 11. Suggested Practice Problems

After understanding these implementations, practice the following problems.

| Difficulty | Problem | Platform |
|---|---|---|
| Easy | Unique Paths | LeetCode 62 |
| Medium | Unique Paths II | LeetCode 63 |
| Medium | Minimum Path Sum | LeetCode 64 |
| Medium | Triangle | LeetCode 120 |
| Medium | Minimum Falling Path Sum | LeetCode 931 |
| Medium | Maximal Square | LeetCode 221 |
| Medium | Cherry Pickup II | LeetCode 1463 |
| Hard | Cherry Pickup | LeetCode 741 |
| Hard | Dungeon Game | LeetCode 174 |

## 12. Learning Roadmap

Recommended learning sequence:

1. Understand matrix rows and columns.
2. Understand DP states.
3. Identify valid previous states.
4. Implement grid traversal.
5. Solve Unique Paths.
6. Introduce obstacles.
7. Solve Minimum Path Cost.
8. Solve Maximum Collection.
9. Handle negative values.
10. Optimize two-dimensional DP into one-dimensional DP.
11. Implement the same recurrence in different languages.
12. Analyze time and space complexity.

## 13. Key Takeaways

- A DP state represents a smaller solved problem.
- Grid transitions define how previous states contribute to the current state.
- Row and column traversal determines dependency order.
- Boundary cells require special initialization.
- Obstacles can invalidate individual states.
- Minimum and maximum path problems use different transition operators.
- Space optimization can reduce auxiliary memory from O(m × n) to O(n).
- Numeric limits must be considered when implementing DP across different programming languages.

**Core concept:** Define the state, identify its dependencies, establish the initial conditions, and calculate every state in a valid order.
