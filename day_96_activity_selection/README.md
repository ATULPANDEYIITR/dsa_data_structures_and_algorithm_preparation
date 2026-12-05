# Activity Selection Using Greedy Algorithms

## 1. Problem Definition

Activity selection is a classical greedy algorithm problem in which a collection of activities must be scheduled without overlapping time intervals.

Each activity contains:

- An identifier.
- A starting time.
- A finishing time.
- A descriptive name.

The objective is to select the maximum possible number of mutually compatible activities.

An activity is represented by the interval:

`[start, finish)`

This convention means that the starting time is included and the finishing time is excluded.

Two activities are compatible when:

`next_activity.start >= previous_activity.finish`

Consequently, an activity finishing at time 4 can be followed by another activity starting at time 4.

### Practical scenario

An organization has one conference room and several requested activities. Each activity has a fixed starting and finishing time.

The room cannot accommodate overlapping activities. The scheduling system must identify the largest possible set of compatible activities.

The problem is an example of interval scheduling and does not require a search through every possible combination.

## 2. Mathematical Formulation

Let the activity collection be:

`A = {a1, a2, ..., an}`

Each activity is represented as:

`ai = (si, fi)`

Where:

- `si` represents the starting time.
- `fi` represents the finishing time.
- `si < fi`.

The objective is to find a subset `S` such that:

`maximize |S|`

Subject to:

`si >= f(i-1)`

for every consecutive pair of activities after chronological ordering.

The optimization objective concerns the number of selected activities, not their total duration or financial value.

## 3. Greedy Algorithm

A greedy algorithm makes a locally optimal decision at each stage.

For unweighted activity selection, the appropriate decision rule is to choose the compatible activity with the earliest finishing time.

### Algorithm procedure

1. Validate every activity.
2. Sort activities by finishing time.
3. Break finishing-time ties using starting time.
4. Select the first activity.
5. Examine the remaining activities in sorted order.
6. Select an activity when its starting time is greater than or equal to the last selected finishing time.
7. Update the last finishing time.
8. Continue until all activities have been examined.

### Sorting by finishing time

Consider these activities:

| Activity | Start | Finish |
|---|---:|---:|
| A1 | 1 | 4 |
| A2 | 3 | 5 |
| A3 | 0 | 6 |
| A4 | 5 | 7 |
| A5 | 8 | 9 |
| A6 | 5 | 9 |
| A7 | 6 | 10 |
| A8 | 8 | 11 |
| A9 | 2 | 14 |
| A10 | 12 | 16 |

The sorted sequence is:

| Activity | Start | Finish |
|---|---:|---:|
| A1 | 1 | 4 |
| A2 | 3 | 5 |
| A3 | 0 | 6 |
| A4 | 5 | 7 |
| A5 | 8 | 9 |
| A6 | 5 | 9 |
| A7 | 6 | 10 |
| A8 | 8 | 11 |
| A9 | 2 | 14 |
| A10 | 12 | 16 |

### Selection decisions

| Activity | Decision | Reason |
|---|---|---|
| A1 | Selected | Earliest finishing activity |
| A2 | Rejected | Starts before time 4 |
| A3 | Rejected | Starts before time 4 |
| A4 | Selected | Starts at time 5 |
| A5 | Selected | Starts at time 8 |
| A6 | Rejected | Starts before time 9 |
| A7 | Rejected | Starts before time 9 |
| A8 | Rejected | Starts before time 9 |
| A9 | Rejected | Starts before time 9 |
| A10 | Selected | Starts at time 12 |

The resulting schedule is:

`A1 -> A4 -> A5 -> A10`

The maximum number of compatible activities is four.

## 4. Why the Greedy Strategy Works

The earliest-finishing-time strategy has a mathematical optimality property for the unweighted interval scheduling problem.

Its correctness can be understood through the exchange argument.

Let an optimal solution begin with activity `a`, and let the greedy algorithm choose activity `g`.

Since the greedy algorithm chooses the earliest finishing activity:

`finish(g) <= finish(a)`

Replacing `a` with `g` cannot make the remaining activities infeasible because `g` finishes no later than `a`.

Therefore, an optimal solution exists that begins with the greedy choice.

After selecting `g`, the same argument applies to the remaining activities whose starting times are at least `finish(g)`.

By repeatedly applying this argument, the greedy algorithm produces an optimal solution.

This proof applies to maximizing the number of non-overlapping activities when all activities have equal selection value.

## 5. Interval Scheduling and Related Problems

Several scheduling problems use intervals, but their optimization objectives differ.

| Problem | Objective | Appropriate approach |
|---|---|---|
| Activity selection | Maximize selected activity count | Earliest-finish greedy |
| Interval partitioning | Minimize required rooms or resources | Sorting and priority queue |
| Weighted interval scheduling | Maximize total activity value | Dynamic programming |
| Interval intersection | Identify overlapping intervals | Interval comparison |
| Maximum overlap | Find maximum simultaneous activities | Sweep-line algorithm |

The earliest-finish greedy algorithm should not be applied indiscriminately to weighted scheduling.

For example, an activity lasting ten hours might have a value of 100, while several shorter activities might have a combined value of 60.

If maximizing value rather than activity count is the objective, the problem requires a different algorithm.

## 6. Python Implementation

The Python implementation is organized around three main components.

### Activity

The immutable `Activity` dataclass represents an individual interval.

Its validation checks:

- Non-empty identifiers.
- Non-empty activity names.
- Numeric starting and finishing times.
- Finite time values.
- Valid interval boundaries.

The frozen dataclass prevents accidental modification after activity creation.

### ActivitySelector

The `ActivitySelector` class implements the greedy algorithm.

Its `validate()` method checks identifier uniqueness.

Its `select()` method sorts the activities using:

`(end, start, activity_id)`

The selection loop maintains `last_finish` and accepts an activity only when its starting time is compatible.

The deterministic tie-breaking rule makes repeated executions predictable.

### Testing and file handling

The Python script includes:

- JSON input support.
- Command-line arguments.
- Duplicate identifier validation.
- Invalid interval detection.
- Non-finite value detection.
- Empty input testing.
- Single activity testing.
- Boundary compatibility testing.
- Schedule compatibility verification.

The program uses standard-library modules and does not require third-party packages.

## 7. JavaScript Implementation

The JavaScript implementation uses an event-driven scheduling architecture.

### Activity objects

The `Activity` class validates the input and freezes each activity object.

Freezing prevents changes to activity boundaries after registration.

### ActivityScheduler

The scheduler extends Node.js `EventEmitter`.

Its internal `Map` maintains activities using their identifiers as keys.

This provides efficient activity lookup and duplicate detection.

The scheduler emits events for:

- `activityAdded`
- `activityRemoved`
- `activitySelected`
- `activityRejected`
- `scheduleCompleted`

Other application components can subscribe to these events without being directly coupled to the selection algorithm.

### Asynchronous execution

The `evaluateAsync()` method provides a Promise-based interface.

This supports integration with larger asynchronous application workflows.

The underlying sorting and selection operations remain synchronous CPU operations. Using a Promise does not make the algorithm execute in parallel.

### Input processing

The implementation supports:

- Structured JavaScript records.
- JSON file loading.
- Validation failures.
- Empty schedules.
- Activity removal.
- Result verification.

The internal activity collection is not directly exposed for modification.

## 8. C++17 Implementation

The C++ implementation uses explicit domain structures and a dedicated selection engine.

### Domain structures

The `Activity` structure represents an interval.

The `ActivityStatus` enumeration distinguishes:

- `Selected`
- `Rejected`

The `SelectionResult` structure maintains:

- Selected activities.
- Individual scheduling decisions.
- Total occupied duration.

### ActivityValidator

The validator uses an `unordered_set` to detect duplicate identifiers.

It also checks:

- Empty identifiers.
- Empty names.
- Invalid intervals.
- Infinite values.
- NaN values.

### ActivitySelectionEngine

The engine sorts activities using the C++ Standard Library.

Its comparator orders activities by:

1. Finishing time.
2. Starting time.
3. Activity identifier.

The selection loop performs one compatibility comparison per activity.

The implementation separates scheduling decisions from reporting, making the engine reusable in other applications.

### ScheduleReporter

The reporting component presents the selected and rejected activities.

The implementation also includes assertions for boundary cases, overlapping intervals, invalid values, and duplicate identifiers.

## 9. Java 17 Enterprise Implementation

The Java implementation uses an enterprise-oriented service architecture.

### Domain model

The principal domain types are:

- `Activity`
- `ActivityDecision`
- `ScheduleResult`
- `Decision`
- `ScheduleStatus`

Java records represent immutable activity and result objects.

This reduces the risk of accidental modification during scheduling operations.

### Selection strategy interface

`ActivitySelectionStrategy` defines the scheduling contract.

`GreedyActivitySelection` implements the earliest-finishing-time strategy.

The interface allows another scheduling strategy to be introduced without changing the service interface.

### SchedulingService

The service coordinates:

1. Input validation.
2. Strategy execution.
3. Schedule verification.
4. State transitions.
5. Event notification.

The schedule status distinguishes creation, validation, completion, and failure.

Listener exceptions are isolated so that an individual reporting component cannot invalidate an already completed schedule.

### Result verification

The service independently verifies that:

- Selected activities do not overlap.
- The calculated duration matches the reported duration.

This provides a validation boundary between the scheduling algorithm and enterprise application consumers.

## 10. PostgreSQL Relational Implementation

The SQL implementation models scheduling data using relational structures.

### Database relationships

The principal relationships are:

`Activities -> Selected Activities <- Schedule Runs`

An activity can participate in different schedule runs.

A schedule run can contain multiple selected activities.

The `selected_activities` table records the result of each execution.

### Activities table

Stores the original activity definitions.

The primary key identifies each activity.

The interval constraint ensures that the starting time precedes the finishing time.

The category and priority fields support classification and reporting.

### Schedule runs table

Stores execution information.

Important attributes include:

- Algorithm name.
- Execution status.
- Input count.
- Selected count.
- Total occupied duration.
- Creation time.
- Completion time.

This provides an execution history rather than storing only the latest schedule.

### Selected activities table

Stores the selected activities and their order within each schedule run.

Its unique constraints prevent:

- Selecting the same activity twice in one run.
- Assigning the same position to two activities in one run.

Foreign keys preserve referential integrity.

### Selection function

The PostgreSQL function `select_activities()` performs the greedy algorithm.

It:

1. Validates the schedule run.
2. Marks the execution as running.
3. Removes previous selection records.
4. Retrieves activities ordered by finishing time.
5. Checks interval compatibility.
6. Inserts selected activities.
7. Calculates the occupied duration.
8. Updates execution statistics.

The function executes inside the caller's transaction.

If an error occurs, PostgreSQL can roll back the transaction instead of retaining partially committed selection records.

### Reporting and evaluation

The SQL script demonstrates:

- Selected activity retrieval.
- Complete activity retrieval.
- Interval compatibility validation.
- Schedule performance aggregation.
- Category-based reporting.
- Rejected activity identification.
- Greedy algorithm eligibility reporting.
- Query-plan inspection.
- Transactional re-execution.

Window functions, CTEs, aggregate functions, indexes, constraints, and procedural SQL are used for different database responsibilities.

## 11. Complexity Analysis

Let `n` represent the number of activities.

| Operation | Time complexity |
|---|---|
| Input validation | O(n) |
| Sorting by finishing time | O(n log n) |
| Greedy selection | O(n) |
| Compatibility verification | O(n log n) when sorting is required |
| Complete algorithm | O(n log n) |
| Additional storage | O(n) |

Sorting dominates the execution time.

Once the activities are sorted, the selection procedure requires only one pass.

The algorithm is efficient for large collections because it avoids evaluating every possible subset of activities.

## 12. Edge Cases and Failure Conditions

| Condition | Expected behavior |
|---|---|
| Empty input | Return an empty schedule |
| One activity | Select the activity |
| Duplicate identifiers | Reject the input |
| Start equals finish | Reject the activity |
| Start exceeds finish | Reject the activity |
| NaN or infinity | Reject the activity |
| Unsorted input | Sort before selection |
| Overlapping activities | Reject incompatible activities |
| Touching boundaries | Permit both activities |
| Identical finishing times | Apply deterministic tie-breaking |
| Invalid JSON | Report an input error |
| Missing input file | Report a file error |
| Database constraint violation | Reject the database operation |

An important boundary distinction is that intervals are treated as half-open.

For example:

- Activity A: `[1, 3)`
- Activity B: `[3, 5)`

Both activities can be selected.

If the application requires a mandatory gap between activities, the compatibility condition must be modified to account for the required transition time.

## 13. Practical Applications

The algorithm can be applied to:

- Conference room scheduling.
- Classroom timetables.
- Interview appointment allocation.
- Meeting scheduling.
- Training session allocation.
- Laboratory equipment reservations.
- Non-overlapping machine operations.
- Single-resource maintenance scheduling.
- Examination session planning.

The single-resource assumption is important.

When multiple rooms, machines, or independent resources are available, interval partitioning or other scheduling models may be more appropriate.

## 14. Implementation Comparison

| Dimension | Python | JavaScript | C++17 | Java 17 | PostgreSQL |
|---|---|---|---|---|---|
| Main responsibility | Algorithm simulation | Event-driven scheduling | Selection engine | Enterprise service | Relational workflow |
| Activity storage | List | Map | Vector | List | Relational tables |
| Validation | Dataclass and exceptions | Constructors and exceptions | Dedicated validator | Domain validation | Constraints |
| Ordering | Sorted | Array sort | STL sort | Comparator and streams | ORDER BY |
| State handling | Selection result | Events and private state | Result structure | Service state | Execution records |
| Testing | Assertions | Console assertions | Assertions | Test methods | Validation queries |

## 15. Important Limitations

The implementations assume that:

- Every activity has a fixed start and finish.
- All activities use the same time scale.
- Only one resource is being scheduled.
- Every activity has equal selection value.
- Activities cannot be interrupted.
- The objective is to maximize the number of selected activities.

The basic algorithm does not optimize activity priorities, revenue, resource costs, or participant preferences.

It also does not resolve uncertain activity durations or dynamically changing reservations.

The PostgreSQL implementation processes the activity collection as one scheduling run. Concurrent modifications to the activity master data require an appropriate transaction isolation and application-level coordination strategy when a consistent snapshot is required.

For decimal time values, the implementations use numeric representations. Production systems dealing with actual dates and times should use appropriate timestamp types and explicitly define time zones and daylight-saving behavior.
