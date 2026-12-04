# Greedy Fundamentals

## 1. Mathematical foundation

A greedy algorithm constructs a solution incrementally. At each decision point, it selects a locally attractive candidate and retains that decision while constructing the remainder of the solution.

The objective is to achieve a globally optimal or sufficiently good result while respecting all problem constraints.

Let:

- \(S\) represent the current partial solution.
- \(C\) represent the available candidates.
- \(F(S)\) represent the objective value.
- \(G(S)\) represent the set of feasible next choices.

A greedy algorithm repeatedly selects a candidate according to a decision rule:

\[
x^* = \arg\max_{x \in G(S)} h(x,S)
\]

Here, \(h\) is the local selection criterion. It may represent minimum finishing time, maximum value density, minimum cost, or another problem-specific measure.

The selected candidate is incorporated into the partial solution:

\[
S' = S \cup \{x^*\}
\]

The algorithm continues until no further feasible decision exists or a stopping condition is reached.

The important distinction is that maximizing a local criterion does not automatically maximize the global objective.

## 2. The five fundamental concepts

### 2.1 Local choice

A local choice is a decision made using the information relevant to the current step.

Examples include:

- Selecting the activity that finishes earliest.
- Selecting the item with the highest value-to-weight ratio.
- Selecting the edge with the lowest available weight.
- Selecting the task that offers the greatest immediate coverage.

A local decision rule must be connected to the mathematical objective.

Choosing the largest number, smallest cost, or highest ratio without establishing that relationship is not sufficient justification.

### 2.2 Global objective

The global objective specifies what the complete solution must optimize.

Examples include:

| Problem | Global objective |
|---|---|
| Activity selection | Maximize the number of compatible activities |
| Fractional knapsack | Maximize total value within capacity |
| Coin change | Minimize the number of coins |
| Minimum spanning tree | Minimize total edge weight |
| Weighted scheduling | Maximize total activity value |
| Set cover | Cover all required elements at minimum cost |

Two problems can have similar input structures but require different algorithms because their global objectives differ.

For example, maximizing the number of scheduled activities is not equivalent to maximizing their total economic value.

### 2.3 Greedy choice

The greedy choice is the candidate selected by the local decision rule.

A valid greedy strategy needs more than a plausible heuristic.

Its correctness requires an argument showing that making the selected decision does not prevent an optimal solution from being constructed.

The earliest-finish-time rule for ordinary activity selection has this property.

The highest value-to-weight ratio rule is optimal for fractional knapsack because fractional allocation allows the remaining capacity to be filled proportionally.

The same ratio rule does not generally solve indivisible knapsack.

### 2.4 Feasibility

A feasible solution satisfies every constraint imposed by the problem.

Examples include:

- Activities cannot overlap.
- Total selected weight cannot exceed capacity.
- A selected coin must belong to the available denomination set.
- A project allocation cannot exceed its budget.
- Mutually exclusive projects cannot both be selected.

Feasibility must be maintained after every greedy decision.

A locally attractive candidate that violates a constraint cannot be incorporated into the solution.

### 2.5 Exchange-style reasoning

Exchange-style reasoning establishes why a greedy choice can be part of an optimal solution.

Suppose an optimal solution begins with a candidate different from the greedy candidate.

If the greedy candidate can replace the original candidate without violating feasibility or reducing the objective value, an optimal solution exists that begins with the greedy candidate.

The argument can then be applied repeatedly to the remaining problem.

This is a common method for proving greedy correctness.

## 3. Activity selection

### Problem definition

Given a collection of activities, each activity has:

- A starting time.
- A finishing time.
- A positive duration.

The objective is to select the maximum number of mutually compatible activities.

Two activities are compatible when:

\[
finish(A_i) \leq start(A_j)
\]

The implementation treats intervals as half-open intervals. An activity finishing at time 5 is compatible with another activity beginning at time 5.

### Greedy rule

Sort activities by finishing time in ascending order.

Select the first activity. For each subsequent activity, select it only when its starting time is at least the finishing time of the last selected activity.

The algorithm is:

1. Validate the activity records.
2. Sort by finishing time.
3. Select the earliest-finishing activity.
4. Reject activities that overlap the selected schedule.
5. Continue until all activities have been examined.

### Exchange proof

Let \(g\) be the activity with the earliest finishing time.

Consider an optimal schedule whose first activity is \(a\).

Since \(g\) has the earliest finishing time:

\[
finish(g) \leq finish(a)
\]

Replace \(a\) with \(g\).

Every activity that was compatible with \(a\) and followed it remains compatible with \(g\), because \(g\) finishes no later than \(a\).

The replacement preserves the number of selected activities and does not introduce a conflict.

Therefore, there exists an optimal schedule beginning with the greedy choice.

After selecting \(g\), the same reasoning applies to the remaining activities that begin at or after its finishing time.

This establishes the optimality of the earliest-finish-time algorithm.

### Complexity

| Operation | Complexity |
|---|---|
| Sorting | \(O(n\log n)\) |
| Selection | \(O(n)\) |
| Total time | \(O(n\log n)\) |
| Auxiliary storage | \(O(n)\) including sorted records |

The selection phase itself requires only the last finishing time and the output collection.

## 4. Fractional knapsack

### Problem definition

A collection of items is available. Every item has a weight and a value.

The objective is to maximize total value subject to a capacity constraint.

Unlike ordinary 0/1 knapsack, fractional knapsack permits taking part of an item.

For each item:

\[
density_i = \frac{value_i}{weight_i}
\]

The greedy rule selects items in descending order of value density.

If the remaining capacity cannot accommodate an entire item, the algorithm takes the fraction that fits.

### Why the greedy choice works

Suppose two items have densities \(d_1\) and \(d_2\), with:

\[
d_1 \geq d_2
\]

If a solution allocates capacity to the second item while leaving part of the first item unused, transferring an equal amount of capacity from the second item to the first cannot reduce the total value.

The transfer either increases the objective or preserves it.

Repeated exchanges produce an allocation that fills the highest-density items first.

Therefore, descending value density is an optimal strategy for fractional knapsack.

### Complexity

Sorting requires \(O(n\log n)\) time, and allocation requires \(O(n)\) time.

Total time complexity is \(O(n\log n)\).

The implementation supports fractional quantities and reports both allocated weight and allocated value.

## 5. When greedy approaches fail

A greedy strategy can fail when a local decision prevents a better global combination.

### 5.1 Coin change counterexample

Consider denominations:

\[
D = \{1,3,4\}
\]

The target amount is:

\[
A = 6
\]

The greedy algorithm selects the largest possible denomination at each step.

| Step | Choice | Remaining amount |
|---|---:|---:|
| 1 | 4 | 2 |
| 2 | 1 | 1 |
| 3 | 1 | 0 |

The greedy solution uses three coins.

The optimal solution is:

\[
3+3=6
\]

It requires only two coins.

The local largest-denomination decision does not produce the global minimum.

The Python, JavaScript, and PostgreSQL implementations demonstrate this failure through comparison with dynamic programming.

### 5.2 Weighted interval scheduling

Ordinary activity selection maximizes the number of activities.

Weighted interval scheduling maximizes the sum of activity values.

Consider:

| Activity | Start | Finish | Value |
|---|---:|---:|---:|
| A | 0 | 3 | 5 |
| B | 3 | 6 | 5 |
| C | 0 | 6 | 15 |

The earliest-finish strategy selects A and B.

Their total value is:

\[
5+5=10
\]

Selecting C produces:

\[
15
\]

The earliest-finish rule remains correct for maximizing activity count, but it does not solve the weighted objective.

The C++ implementation includes an exact weighted interval scheduling solution using dynamic programming.

### 5.3 Indivisible knapsack

Consider a capacity of 50 and the following items:

| Item | Weight | Value | Value density |
|---|---:|---:|---:|
| A | 10 | 60 | 6 |
| B | 20 | 100 | 5 |
| C | 30 | 120 | 4 |

The ratio-based greedy algorithm selects A and B.

Its total value is:

\[
60+100=160
\]

The optimal indivisible solution selects B and C:

\[
100+120=220
\]

The ratio-based strategy fails because items cannot be divided to fill the remaining capacity.

This differs fundamentally from fractional knapsack.

## 6. Choosing the correct algorithm

A greedy approach should be selected only after identifying the problem structure and the conditions under which local decisions preserve global optimality.

| Problem | Appropriate approach | Greedy guarantee |
|---|---|---|
| Ordinary activity selection | Earliest-finish greedy | Optimal |
| Fractional knapsack | Highest value density | Optimal |
| Arbitrary coin change | Dynamic programming | Greedy not guaranteed |
| Weighted interval scheduling | Dynamic programming | Earliest-finish greedy not guaranteed |
| 0/1 knapsack | Dynamic programming or approximation | Ratio greedy not guaranteed |
| Set cover | Greedy marginal coverage per cost | Approximation, not general exact optimality |

The distinction between an optimal greedy algorithm and a greedy approximation is important.

For example, repeatedly selecting the control with the greatest newly covered elements per unit cost is a useful set-cover heuristic. It does not generally produce the minimum-cost set cover.

## 7. Implementation architecture

The five implementations approach the same subject from different engineering perspectives.

| File | Main responsibility | Important mechanisms |
|---|---|---|
| Python | Repository-independent algorithm simulation | Dataclasses, enums, validation, exchange verification, dynamic programming |
| JavaScript | Event-driven resource coverage | EventEmitter, Sets, asynchronous execution, policy evaluation |
| C++17 | Scheduling and optimization engine | STL algorithms, domain modeling, exhaustive verification, dynamic programming |
| Java 17 | Enterprise resource allocation | Records, interfaces, policies, immutable results, service classes |
| PostgreSQL | Persistent greedy decision processing | Constraints, indexes, functions, procedures, triggers, views, transactions |

### Python implementation

The Python program implements three distinct algorithmic problems.

**Activity selection**

`activity_selection()` sorts activities by finishing time and constructs a feasible schedule.

The `Selection` dataclass records whether an activity was selected or rejected and provides a reason for the decision.

**Fractional knapsack**

`fractional_knapsack()` computes value density and allocates partial item quantities when necessary.

**Coin change**

`coin_change_greedy()` demonstrates a locally optimal denomination choice.

`coin_change_optimal()` uses dynamic programming to determine the minimum number of coins.

`verify_exchange_property()` provides an exhaustive benchmark for small activity sets. It enumerates subsets and checks whether the greedy schedule achieves the maximum feasible activity count.

Exhaustive verification is intended for testing rather than large production workloads.

### JavaScript implementation

The JavaScript implementation uses a security-monitoring coverage scenario.

The planner evaluates available controls based on their marginal coverage per unit cost.

A `CoveragePlanner` maintains:

- Required risk categories.
- Available monitoring controls.
- Selected controls.
- Covered categories.
- Total expenditure.

The `EventEmitter` publishes selection, rejection, and completion events.

Asynchronous execution yields between decisions, making the model suitable for an event-driven workflow.

The implementation also includes an activity-selection function and a coin-change comparison.

The coverage strategy is a heuristic rather than an exact minimum-cost set-cover solver.

### C++17 implementation

The C++ implementation provides a scheduling engine through `GovernanceEngine`.

It separates domain data from algorithmic behavior using structures and a dedicated service class.

Two scheduling methods are implemented:

- `schedule()` uses earliest-finish greedy selection.
- `optimalWeightedSchedule()` uses dynamic programming.

The second algorithm calculates the previous compatible activity for each sorted interval using binary search.

It then calculates the optimal value for progressively larger activity sets and reconstructs the selected schedule.

The brute-force verifier enumerates feasible subsets for small datasets.

This provides an independent correctness benchmark for ordinary activity selection.

### Java 17 implementation

The Java implementation models enterprise resource allocation.

Its domain types represent projects, decisions, project states, and allocation results.

The `AllocationPolicy` interface separates feasibility rules from allocation logic.

`EnterprisePolicy` prevents two projects belonging to the same exclusion group from being selected together.

`AllocationService` implements two allocation strategies:

- Value-to-cost ratio greedy allocation.
- Exact dynamic programming for the unrestricted 0/1 knapsack case.

The greedy implementation checks the budget and exclusion policy before accepting each candidate.

The exact dynamic programming implementation provides a comparison for the indivisible-project counterexample.

The two implementations deliberately use different decision mechanisms because their objectives and guarantees differ.

### PostgreSQL implementation

The database implementation stores scenarios, activities, items, and decision records.

The `activities` table enforces valid time intervals and unique activity codes within each scenario.

The `items` table enforces positive weights and nonnegative values.

A trigger performs additional activity validation.

The `select_activities()` function executes the earliest-finish selection rule and returns the selected activities.

The `execute_activity_selection()` procedure records decisions for reporting and audit purposes.

The `fractional_knapsack()` function performs value-density allocation.

The `optimal_coin_change()` function provides an exact dynamic programming comparison.

Views provide structured access to activity schedules and recorded decisions.

Indexes support scenario-based retrieval and ordered activity processing.

The script uses transactions to keep workflow operations consistent.

## 8. Greedy algorithm correctness checklist

Before accepting a greedy algorithm as correct, establish the following properties.

| Property | Verification question |
|---|---|
| Objective | Is the global objective precisely defined? |
| Candidate set | Are all possible next decisions identifiable? |
| Feasibility | Does every selected candidate preserve all constraints? |
| Local rule | Is the selection criterion mathematically justified? |
| Exchange property | Can a different optimal first choice be replaced by the greedy choice? |
| Optimal substructure | Does the remaining problem retain the structure needed for the proof? |
| Termination | Does each iteration make progress toward completion? |
| Failure cases | Are there inputs where the local decision produces a suboptimal result? |
| Complexity | Is the computational cost acceptable for the input size? |

A greedy algorithm may still be useful without an exact optimality guarantee. In that situation, its approximation behavior, feasibility guarantees, and performance should be evaluated separately.

## 9. Practical limitations and engineering considerations

### Input validation

Algorithms must reject invalid intervals, negative capacities, duplicate identifiers, invalid denominations, and nonpositive weights.

Validation prevents malformed data from silently influencing the selection process.

### Deterministic decisions

When multiple candidates have identical scores, deterministic tie-breaking makes results reproducible.

The implementations use secondary ordering criteria such as activity identifiers and item names.

### Numerical precision

Floating-point arithmetic can introduce rounding errors when calculating ratios and fractional allocations.

Financial applications should use decimal arithmetic or fixed-point representations with an explicitly defined rounding policy.

The PostgreSQL fractional allocation implementation uses `NUMERIC`.

### Scalability

Sorting-based greedy algorithms generally scale better than exhaustive enumeration.

For large datasets:

- Avoid repeated sorting inside selection loops.
- Use priority queues when candidates are inserted dynamically.
- Use indexes for ordered database retrieval.
- Avoid exhaustive verification beyond small test datasets.
- Consider approximation algorithms when exact optimization becomes expensive.

### Security and data integrity

Production allocation systems should validate input at the application and database boundaries.

Database constraints should enforce essential invariants even when an application performs its own validation.

Audit records should identify the input scenario, decision rule, selected candidates, rejected candidates, and execution time.

For reproducible results, retain the original input dataset and the exact algorithm configuration.

### Algorithmic guarantees

The most important engineering decision is to identify what a strategy actually guarantees.

A feasible solution is not necessarily optimal.

A high local score is not necessarily a high global objective.

An algorithm that is optimal for fractional allocation may fail for indivisible allocation.

A proof of correctness must match the exact problem definition, constraints, and objective function.
