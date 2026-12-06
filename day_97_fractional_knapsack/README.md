# Fractional Knapsack and 0/1 Knapsack

## 1. Problem Definition

The knapsack problem is an optimization problem in which a collection of items must be selected under a limited capacity.

Each item has two attributes:

- Value: the benefit obtained from selecting the item.
- Weight: the amount of available capacity consumed by the item.

The objective is to maximize total selected value without exceeding the available capacity.

Let:

- \(n\) represent the number of items.
- \(v_i\) represent the value of item \(i\).
- \(w_i\) represent the weight of item \(i\).
- \(W\) represent the knapsack capacity.
- \(x_i\) represent the selected proportion of item \(i\).

The general optimization model is:

\[
\max \sum_{i=1}^{n} v_i x_i
\]

Subject to:

\[
\sum_{i=1}^{n} w_i x_i \leq W
\]

The permitted values of \(x_i\) distinguish fractional knapsack from 0/1 knapsack.

## 2. Value-to-Weight Ratio

The value-to-weight ratio measures how much value an item provides for each unit of capacity consumed.

\[
r_i = \frac{v_i}{w_i}
\]

A higher ratio indicates greater value per unit of weight.

Consider three inventory items:

| Item | Value | Weight | Value-to-weight ratio |
|---|---:|---:|---:|
| Gold | 60 | 10 | 6.00 |
| Silver | 100 | 20 | 5.00 |
| Diamond | 120 | 30 | 4.00 |

Gold provides six units of value per unit of weight. Silver provides five, while Diamond provides four.

For fractional knapsack, items are considered in descending ratio order.

The ratio is a ranking mechanism, not the total value of an item. A high-ratio item may contribute less total value than a heavier item.

## 3. Fractional Knapsack

Fractional knapsack permits an item to be divided.

An allocation can contain:

- An entire item.
- A fraction of an item.
- No portion of an item.

Therefore:

\[
0 \leq x_i \leq 1
\]

The algorithm follows a greedy strategy.

### Greedy ordering

1. Calculate the ratio for every item.
2. Sort items by descending ratio.
3. Select the highest-ratio item.
4. Continue selecting complete items while capacity permits.
5. If the next item exceeds the remaining capacity, select only the required fraction.
6. Stop when capacity is exhausted or all items have been considered.

The fraction selected is:

\[
x_i =
\frac{\text{Selected Weight}}{\text{Original Weight}}
\]

The corresponding allocated value is:

\[
V_i = v_i x_i
\]

### Worked example

Assume the following inventory:

| Item | Value | Weight | Ratio |
|---|---:|---:|---:|
| Gold | 60 | 10 | 6 |
| Silver | 100 | 20 | 5 |
| Diamond | 120 | 30 | 4 |

Available capacity:

\[
W = 50
\]

**First selection: Gold**

Gold is selected completely.

- Weight consumed: 10
- Value obtained: 60
- Remaining capacity: 40

**Second selection: Silver**

Silver is selected completely.

- Weight consumed: 20
- Value obtained: 100
- Remaining capacity: 20

**Third selection: Diamond**

Only 20 units of the 30-unit Diamond item can be selected.

\[
x_3 = \frac{20}{30} = \frac{2}{3}
\]

Allocated value:

\[
120 \times \frac{2}{3} = 80
\]

The final allocation is:

| Item | Selected weight | Selected fraction | Allocated value |
|---|---:|---:|---:|
| Gold | 10 | 100% | 60 |
| Silver | 20 | 100% | 100 |
| Diamond | 20 | 66.67% | 80 |
| **Total** | **50** | | **240** |

The maximum achievable value is:

\[
\boxed{240}
\]

### Why the greedy algorithm works

The fractional problem has a linear objective and a linear capacity constraint.

For every selected unit of weight, choosing the item with the highest remaining value-to-weight ratio provides the greatest possible marginal value.

An exchange argument establishes optimality: if an allocation uses capacity on a lower-ratio item while a higher-ratio item remains available, replacing some lower-ratio weight with higher-ratio weight cannot decrease the objective.

Repeated exchanges produce the descending-ratio allocation.

### Complexity

| Operation | Complexity |
|---|---|
| Calculate ratios | \(O(n)\) |
| Sort items | \(O(n \log n)\) |
| Select items | \(O(n)\) |
| Total time | \(O(n \log n)\) |
| Auxiliary space | \(O(n)\) |

## 4. 0/1 Knapsack

The 0/1 knapsack problem does not permit item division.

An item must either be selected completely or rejected.

The decision variable is restricted to:

\[
x_i \in \{0,1\}
\]

This changes the optimization problem substantially.

A greedy ratio strategy is not guaranteed to find the optimal solution.

### Example

Consider:

| Item | Value | Weight | Ratio |
|---|---:|---:|---:|
| Gold | 60 | 10 | 6 |
| Silver | 100 | 20 | 5 |
| Diamond | 120 | 30 | 4 |

Capacity:

\[
W = 50
\]

Selecting Gold and Silver produces:

\[
60 + 100 = 160
\]

Selecting Silver and Diamond would require 50 units and produces:

\[
100 + 120 = 220
\]

The optimal 0/1 selection is Silver and Diamond.

The maximum value is:

\[
\boxed{220}
\]

The fractional solution achieves 240 because it can select part of Diamond after selecting Gold and Silver.

## 5. Dynamic Programming

Dynamic programming solves the 0/1 problem by dividing it into smaller subproblems.

Define:

\[
DP[i][c]
\]

as the maximum value obtainable using the first \(i\) items with capacity \(c\).

There are two possible decisions for each item.

**Decision A: Reject the item**

\[
DP[i-1][c]
\]

**Decision B: Select the item**

This is possible only when:

\[
w_i \leq c
\]

Its value is:

\[
v_i + DP[i-1][c-w_i]
\]

The recurrence is:

\[
DP[i][c] =
\max
\begin{cases}
DP[i-1][c] \\
v_i + DP[i-1][c-w_i]
\end{cases}
\]

When the item is too heavy:

\[
DP[i][c] = DP[i-1][c]
\]

Initial conditions:

\[
DP[0][c] = 0
\]

\[
DP[i][0] = 0
\]

The final answer is:

\[
DP[n][W]
\]

### Complexity

| Measure | Complexity |
|---|---|
| Time | \(O(nW)\) |
| Space | \(O(nW)\) |
| Space with optimized storage | \(O(W)\) |

The dynamic programming complexity is pseudo-polynomial because it depends on the numerical capacity, not only the number of input items.

For very large capacities, this implementation may become impractical.

## 6. Fractional Versus 0/1 Knapsack

| Characteristic | Fractional | 0/1 |
|---|---|---|
| Item division | Allowed | Not allowed |
| Selection variable | \(0 \leq x_i \leq 1\) | \(x_i \in \{0,1\}\) |
| Primary algorithm | Greedy | Dynamic programming |
| Ratio ordering | Optimal strategy | Not generally optimal |
| Time complexity | \(O(n \log n)\) | \(O(nW)\) |
| Capacity type | Continuous | Usually integer in DP |
| Optimality | Greedy produces optimum | DP produces optimum |
| Typical application | Divisible commodities | Indivisible equipment |

For the same inventory and capacity, the optimal fractional value cannot be lower than the optimal 0/1 value.

This follows because every valid 0/1 solution is also a valid fractional solution.

\[
OPT_{\text{fractional}}
\geq
OPT_{\text{0/1}}
\]

## 7. Python Implementation

The Python script implements the mathematical model through domain-specific classes.

### Main components

| Component | Responsibility |
|---|---|
| `Item` | Stores validated inventory data |
| `Selection` | Records selected item proportions |
| `KnapsackResult` | Represents an allocation result |
| `fractional_knapsack()` | Executes greedy optimization |
| `zero_one_knapsack()` | Executes dynamic programming |
| `compare_algorithms()` | Compares optimal values |
| `save_report()` | Writes structured JSON output |
| `run_tests()` | Validates important conditions |

The `Item` dataclass is immutable. This prevents accidental modification of values or weights after validation.

The fractional implementation sorts items using the ratio and uses item identifiers as a deterministic tie-breaker.

The 0/1 implementation stores intermediate results in a two-dimensional table and reconstructs the selected items by examining the previous row.

The reporting component uses a temporary file before replacing the final report, reducing the risk of leaving a partially written JSON report.

## 8. JavaScript Implementation

The JavaScript implementation uses an event-driven allocation architecture.

Its primary components are:

- `KnapsackItem`: immutable item representation.
- `AllocationEventBus`: publishes allocation events.
- `KnapsackEngine`: executes the optimization algorithms.
- `AllocationService`: coordinates algorithm execution.
- `AllocationError`: identifies unsupported operations.
- `ValidationError`: identifies invalid inputs.

Events distinguish allocation stages:

| Event | Meaning |
|---|---|
| `ALLOCATION_STARTED` | An allocation operation has begun |
| `ITEM_SELECTED` | An item or item fraction has been allocated |
| `ALLOCATION_COMPLETED` | The algorithm has completed successfully |

The service uses asynchronous execution to yield to the event loop before computation.

The mathematical algorithms remain synchronous CPU-bound operations. Asynchronous execution does not make the dynamic programming calculation parallel.

The 0/1 implementation uses typed arrays for the dynamic programming rows and applies a resource limit to capacity.

## 9. C++17 Implementation

The C++ program uses a domain-oriented optimization engine.

Its principal structures are:

- `Item`
- `Selection`
- `Result`

The `KnapsackEngine` class owns the inventory and capacity.

The fractional algorithm sorts a copy of the inventory. This preserves the original inventory order.

The 0/1 implementation uses a one-dimensional dynamic programming array and a separate decision matrix for reconstructing the selected items.

Descending capacity iteration is essential.

If capacities were processed in ascending order, an item could be reused multiple times within the same iteration. That would incorrectly convert the 0/1 problem into an unbounded knapsack variant.

The implementation uses STL containers, algorithms, exceptions, and deterministic ordering.

## 10. Java 17 Implementation

The Java implementation models an enterprise allocation service.

Its domain types include:

- `InventoryItem`
- `AllocationRequest`
- `AllocationLine`
- `AllocationResult`

Java records provide immutable data structures for these entities.

The `AllocationPolicy` interface separates algorithm selection from the allocation service.

Two implementations provide different optimization policies:

- `FractionalPolicy`
- `ZeroOnePolicy`

The `AllocationService` selects the correct policy based on the request.

`AllocationAudit` records request initiation, completion, and failure events.

This design separates business-level request management from the underlying mathematical algorithms.

## 11. PostgreSQL Implementation

The SQL implementation models inventory allocation as a relational workflow.

### Relational structure

Inventory items  
→ Allocation requests  
→ Allocation runs  
→ Allocation selections  
→ Performance reports

### Main tables

| Table | Purpose |
|---|---|
| `inventory_items` | Stores item values and weights |
| `allocation_requests` | Stores capacity and algorithm requests |
| `allocation_runs` | Stores execution results |
| `allocation_selections` | Stores individual allocation decisions |

The implementation includes:

- Primary and foreign keys.
- Unique identifiers.
- Positive-value and positive-weight constraints.
- Algorithm and execution-status enumerations.
- Performance-oriented indexes.
- A value-to-weight ratio view.
- A fractional allocation function.
- A 0/1 dynamic programming function.
- Allocation execution procedures.
- A trigger for selection-level integrity validation.
- Reporting and validation queries.

The trigger checks that selected weight, fraction, value, and ratio agree with the inventory record.

It also prevents the total selected weight from exceeding the request capacity.

The procedures execute allocation operations within the transaction controlled by the caller. An exception propagates to the transaction boundary, allowing PostgreSQL to roll back the failed operation.

The SQL 0/1 implementation uses integer capacity and integer item weights. This restriction is necessary for its array-indexed dynamic programming model.

## 12. Important Edge Cases

| Condition | Expected handling |
|---|---|
| Empty inventory | Reject the request |
| Zero or negative weight | Reject the item |
| Zero or negative value | Reject the item |
| Negative capacity | Reject the request |
| Duplicate item identifiers | Reject the inventory |
| Capacity smaller than every item | Select a fraction in fractional mode |
| Capacity larger than total weight | Select every item |
| Equal value-to-weight ratios | Use deterministic tie-breaking |
| Non-integer weight in 0/1 DP | Reject the request |
| Very large DP capacity | Apply a resource limit |
| Invalid allocation fraction | Reject the selection |
| Allocation exceeding capacity | Reject the operation |

Floating-point arithmetic can introduce small numerical differences. The implementations therefore use tolerance checks where appropriate.

For financial or industrial applications, decimal arithmetic and explicitly defined rounding rules are preferable when monetary precision is important.

## 13. Practical Applications

Fractional knapsack is appropriate when resources can genuinely be divided and allocated proportionally.

Examples include:

- Allocation of divisible raw materials.
- Cargo loading involving divisible commodities.
- Distribution of liquid resources.
- Budget allocation under linear marginal returns.
- Storage allocation involving divisible quantities.

0/1 knapsack is appropriate when each object must be accepted or rejected as a complete unit.

Examples include:

- Selecting equipment for transportation.
- Choosing indivisible computing devices.
- Selecting projects under a fixed resource budget.
- Loading complete packages into a vehicle.
- Selecting components for a constrained system.

The mathematical assumptions must match the real operational environment. A physical object that cannot be divided should not be modeled using fractional selection.

## 14. Execution and Expected Results

| Implementation | Runtime |
|---|---|
| Python | Python 3.10+ |
| JavaScript | Node.js 18+ |
| C++ | C++17 compiler |
| Java | Java 17 |
| PostgreSQL | PostgreSQL 14+ |

The three-item demonstration produces the following results:

| Algorithm | Selected items | Total weight | Total value |
|---|---|---:|---:|
| Fractional | Gold, Silver, 2/3 Diamond | 50 | 240 |
| 0/1 | Silver, Diamond | 50 | 220 |

The difference is:

\[
240 - 220 = 20
\]

This difference demonstrates the effect of allowing partial item selection.

The central distinction is that fractional knapsack has a greedy optimal solution, while 0/1 knapsack requires consideration of combinations of indivisible items to guarantee an optimal result.
