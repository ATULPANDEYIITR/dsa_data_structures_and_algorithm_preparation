# Scheduling and Interval Problems

## 1. Problem Domain

Scheduling problems involve assigning activities, jobs, meetings, or other time-dependent operations to available time intervals and resources.

The central computational challenge is to determine which activities can be performed without violating temporal or resource constraints.

This project implements five related problems:

1. Job scheduling with profit maximization.
2. Minimum platforms and resource allocation.
3. Interval merging.
4. Maximum interval selection.
5. Meeting scheduling and availability determination.

All implementations use half-open intervals:

`[start, end)`

The start boundary is included, while the end boundary is excluded. Consequently, an activity ending at 10:00 does not conflict with another activity beginning at 10:00.

The Python, JavaScript, C++17, Java 17, and PostgreSQL implementations use the same fundamental scheduling rules while emphasizing different engineering approaches.

## 2. Mathematical Foundation

An interval is represented by:

`I = [s, e)`

where:

- `s` represents the start time.
- `e` represents the end time.
- `s < e` is a mandatory validity condition.
- Duration is calculated as `e - s`.

Two intervals overlap when:

`a.start < b.end AND b.start < a.end`

For example:

| Interval A | Interval B | Result |
|---|---|---|
| [09:00, 10:00) | [09:30, 10:30) | Overlap |
| [09:00, 10:00) | [10:00, 11:00) | No overlap |
| [09:00, 10:00) | [10:15, 11:00) | No overlap |
| [09:00, 12:00) | [10:00, 11:00) | Overlap |

This convention is important because inconsistent boundary handling can cause incorrect resource allocation and unnecessary scheduling conflicts.

## 3. Job Scheduling

### 3.1 Problem definition

Job scheduling involves selecting activities from a collection of jobs while satisfying temporal constraints.

Each job contains:

- Job identifier.
- Start time.
- End time.
- Expected profit.

The objective is to maximize the total profit without selecting overlapping jobs.

This is the weighted interval scheduling problem.

It differs from ordinary interval selection because each activity has an associated value.

### 3.2 Greedy selection versus dynamic programming

Selecting the activity that finishes earliest is optimal when the objective is maximizing the number of non-overlapping activities.

It is not generally optimal when activities have different profits.

Consider the following example:

| Job | Start | End | Profit |
|---|---:|---:|---:|
| J1 | 1 | 3 | 50 |
| J2 | 2 | 5 | 100 |
| J3 | 4 | 6 | 70 |
| J4 | 6 | 8 | 60 |

Selecting the maximum number of activities and maximizing total profit are different objectives.

The weighted scheduling implementation uses dynamic programming.

### 3.3 Recurrence relation

Sort jobs by their finishing times.

Let:

- `p(i)` represent the last job compatible with job `i`.
- `profit(i)` represent the profit of job `i`.
- `DP(i)` represent the maximum achievable profit using the first `i` jobs.

The recurrence is:

`DP(i) = max(profit(i) + DP(p(i)), DP(i - 1))`

The two alternatives are:

1. Include the current job and add the optimal profit from compatible earlier jobs.
2. Exclude the current job and retain the previous optimal solution.

Binary search determines the last compatible job efficiently.

### 3.4 Implementation differences

| Language | Implementation |
|---|---|
| Python | `bisect_right` and lists |
| JavaScript | Manual binary search and arrays |
| C++17 | `upper_bound` and vectors |
| Java 17 | `Arrays.binarySearch` and primitive arrays |
| PostgreSQL | Relational job data and recursive query evaluation |

### 3.5 Complexity

For `n` jobs:

- Sorting: `O(n log n)`.
- Compatibility searches: `O(n log n)`.
- Dynamic programming: `O(n)`.
- Reconstruction: `O(n)`.

Total time complexity is `O(n log n)`.

The dynamic programming implementation requires `O(n)` auxiliary space.

## 4. Minimum Platforms

### 4.1 Problem definition

The minimum-platform problem determines the minimum number of simultaneously available resources needed to handle a collection of time intervals.

The traditional example involves railway platforms.

Each train occupies a platform during its arrival and departure interval.

The same problem applies to:

- Conference rooms.
- Computing servers.
- Production machines.
- Vehicles.
- Examination halls.
- Operational equipment.

### 4.2 Sweep-line algorithm

The implementation creates two events for every interval:

| Event | Change |
|---|---:|
| Arrival | +1 |
| Departure | -1 |

All events are sorted chronologically.

A running counter tracks the number of active intervals.

The maximum counter value is the minimum required number of resources.

For half-open intervals, departure events must be processed before arrival events at the same timestamp.

Example:

| Interval | Start | End |
|---|---:|---:|
| A | 900 | 940 |
| B | 910 | 950 |
| C | 940 | 1000 |

At time 940, activity A ends before activity C begins. Therefore, only two platforms are required.

### 4.3 Complexity

For `n` intervals:

- Event construction: `O(n)`.
- Event sorting: `O(n log n)`.
- Sweep: `O(n)`.

Total time complexity is `O(n log n)`.

Space complexity is `O(n)`.

## 5. Interval Merging

### 5.1 Problem definition

Interval merging combines overlapping intervals into larger continuous intervals.

Consider:

| Original interval |
|---|
| [1, 4) |
| [3, 7) |
| [8, 10) |
| [9, 12) |

The resulting intervals are:

| Merged interval |
|---|
| [1, 7) |
| [8, 12) |

### 5.2 Algorithm

The implementation follows these operations:

1. Sort intervals by starting time.
2. Initialize the result with the first interval.
3. Compare the next interval with the most recently merged interval.
4. Merge when the intervals overlap.
5. Otherwise, add a separate interval.
6. Continue until every interval has been processed.

Two merging policies are supported:

- Strict overlap merging.
- Overlap and adjacent-interval merging.

For example, `[1, 3)` and `[3, 5)` remain separate under strict merging but become `[1, 5)` when adjacency merging is enabled.

### 5.3 Complexity

- Sorting: `O(n log n)`.
- Processing: `O(n)`.
- Result storage: `O(n)`.

Total time complexity is `O(n log n)`.

## 6. Interval Selection

### 6.1 Problem definition

Maximum interval selection aims to select the largest possible number of non-overlapping intervals.

Unlike weighted job scheduling, every selected interval contributes equally to the objective.

The problem is solved using a greedy algorithm.

### 6.2 Earliest finishing time strategy

The algorithm:

1. Sorts intervals by their ending times.
2. Selects the interval finishing earliest.
3. Rejects intervals that overlap the selected interval.
4. Selects the next compatible interval.
5. Continues until the collection is exhausted.

The earliest finishing time strategy leaves the maximum possible remaining time for subsequent activities.

### 6.3 Complexity

- Sorting: `O(n log n)`.
- Selection: `O(n)`.

Total time complexity is `O(n log n)`.

## 7. Meeting Scheduling

### 7.1 Business problem

Meeting scheduling involves assigning meetings to resources while respecting availability and conflict constraints.

A meeting contains:

- Meeting identifier.
- Meeting title.
- Start time.
- End time.
- Participants.
- Resource identifier.
- Booking status.

A resource may represent a conference room, vehicle, machine, or other exclusive resource.

### 7.2 Meeting lifecycle

The implementations support the following basic lifecycle:

`Requested → Validated → Confirmed → Cancelled`

A booking is accepted only when:

- Its identifier is unique.
- Its interval is valid.
- Its title is valid.
- Its resource exists.
- Its participants are valid.
- Its resource has no conflicting confirmed booking.

Cancellation releases the resource for subsequent bookings.

Cancelled meetings remain identifiable rather than being immediately deleted.

### 7.3 Available-slot discovery

The meeting scheduler determines free intervals within specified working hours.

The algorithm:

1. Retrieves confirmed meetings.
2. Restricts relevant meetings to working hours.
3. Merges overlapping busy intervals.
4. Identifies gaps between merged intervals.
5. Rejects gaps shorter than the requested duration.

For example:

Working hours: `[09:00, 18:00)`

Existing meetings:

- `[09:00, 10:00)`
- `[10:30, 11:30)`
- `[13:00, 14:00)`

The available intervals are:

- `[10:00, 10:30)`
- `[11:30, 13:00)`
- `[14:00, 18:00)`

For a 60-minute meeting, the first interval is excluded.

### 7.4 Resource-specific scheduling

The Java implementation maintains independent schedules for individual resources.

The C++ implementation maintains meeting records using an unordered map.

The Python implementation uses a dictionary and exposes JSON persistence.

The JavaScript implementation uses a private `Map`, emits booking events, and supports asynchronous file persistence.

The PostgreSQL implementation provides database-backed resource allocation.

## 8. Event-Driven Scheduling in JavaScript

The JavaScript implementation uses Node.js capabilities to demonstrate event-driven booking operations.

`EventEmitter` provides notifications for:

- `meeting:booked`
- `meeting:cancelled`

Consumers can subscribe to these events without being tightly coupled to the scheduling service.

The `bookBatch` operation validates requests against a temporary scheduler before committing the prepared meetings.

This avoids partial booking changes caused by invalid entries during normal single-process execution.

The private `Map` prevents external callers from directly modifying internal booking state.

The implementation also uses:

- `Set` for participant deduplication.
- Promises for asynchronous persistence.
- UUIDs for generated meeting identifiers.
- Object freezing for immutable returned records.

The in-memory batch operation is not a substitute for a transactional database when multiple processes or concurrent clients are involved.

## 9. Resource Governance in C++17

The C++ implementation emphasizes domain modeling and explicit state management.

Its principal types are:

| Type | Responsibility |
|---|---|
| `Interval` | Validated temporal interval |
| `Job` | Job scheduling input |
| `JobResult` | Optimized job selection |
| `Meeting` | Meeting domain record |
| `MeetingStatus` | Meeting lifecycle state |
| `MeetingScheduler` | Booking and resource management |

The scheduler uses:

- `vector` for ordered interval collections.
- `unordered_map` for meeting lookup.
- `set` for participant uniqueness.
- STL sorting and binary-search algorithms.
- Exceptions for invalid operations.

The design separates algorithmic processing from meeting lifecycle management.

## 10. Enterprise Scheduling in Java 17

The Java implementation uses records and service classes to represent enterprise scheduling operations.

Its main domain types are immutable records.

`IntervalPolicy` separates interval validation from the booking service.

`MeetingService` is responsible for:

- Resource-specific booking.
- Duplicate meeting detection.
- Conflict prevention.
- Cancellation.
- Meeting retrieval.
- Availability calculation.

The synchronized service methods protect shared in-memory state when accessed by multiple threads within the same service instance.

They do not provide distributed locking across multiple application instances.

A production enterprise application requires persistent transactions and appropriate database constraints.

## 11. PostgreSQL Data Model

The PostgreSQL implementation uses the `scheduling` schema.

### 11.1 Relational structure

| Table | Purpose |
|---|---|
| `resources` | Rooms, platforms, machines, and other resources |
| `participants` | Employees and meeting participants |
| `jobs` | Jobs with temporal boundaries and expected profit |
| `meetings` | Meeting records and booking status |
| `meeting_participants` | Meeting-to-participant relationships |
| `resource_availability` | Defined resource availability |
| `meeting_audit` | Meeting modification history |

The relationships are:

`Resources → Meetings → Meeting Participants`

`Participants → Meeting Participants`

`Participants → Meetings (Organizer)`

`Jobs` maintains a separate scheduling domain because job-profit optimization and meeting-resource allocation have different business objectives.

### 11.2 Integrity constraints

The database uses:

- Primary keys for record identification.
- Foreign keys for referential integrity.
- Unique constraints for identifiers.
- Check constraints for interval validity.
- Enum types for lifecycle states.
- Indexes for common retrieval patterns.
- Triggers for timestamps and audit records.

### 11.3 Preventing double booking

The PostgreSQL implementation uses a GiST exclusion constraint.

The constraint compares:

- Resource identifiers.
- Time ranges.

It rejects overlapping confirmed meetings assigned to the same resource.

The range expression is:

`tstzrange(start_time, end_time, '[)')`

The overlap operator is:

`&&`

Cancelled meetings are excluded from this constraint.

Unlike application-level conflict checks alone, the exclusion constraint protects against concurrent database transactions attempting to book the same resource.

The `btree_gist` extension provides the required GiST equality operator support for the resource identifier.

### 11.4 Database transactions

The booking function creates the meeting and its participant relationships in one transaction.

If a participant insertion fails, the transaction cannot leave behind a partially completed booking.

The cancellation procedure changes the booking status without deleting the original meeting.

The transaction example demonstrates a savepoint and rollback.

### 11.5 Reporting

The `meeting_report` view combines meeting, resource, organizer, and participant information.

The aggregation queries calculate:

- Total meetings.
- Confirmed meetings.
- Cancelled meetings.
- Resource utilization in minutes.
- Participant counts.

The available-slot function uses interval grouping to identify free time between existing reservations.

## 12. Implementation Comparison

| Problem | Python | JavaScript | C++17 | Java 17 | PostgreSQL |
|---|---|---|---|---|---|
| Job scheduling | Dynamic programming | Dynamic programming | Dynamic programming | Dynamic programming | Recursive query |
| Minimum platforms | Sweep line | Sweep line | Sweep line | Sweep line | Window functions |
| Interval merging | Sorting | Sorting | STL sorting | Collections | Range operations |
| Interval selection | Greedy | Greedy | Greedy | Greedy | PL/pgSQL |
| Meeting booking | Class and dictionary | Event-driven service | Domain class | Enterprise service | Transactional function |
| Availability | Gap calculation | Gap calculation | Gap calculation | Gap calculation | SQL function |

The algorithms are shared conceptually, but their implementations reflect the strengths of each execution environment.

## 13. Complexity Reference

Let `n` represent the number of intervals or jobs.

| Algorithm | Time complexity | Auxiliary space |
|---|---|---|
| Interval merging | `O(n log n)` | `O(n)` |
| Minimum platforms | `O(n log n)` | `O(n)` |
| Greedy interval selection | `O(n log n)` | `O(n)` |
| Weighted job scheduling | `O(n log n)` | `O(n)` |
| Meeting availability | `O(n log n)` | `O(n)` |

These complexities assume comparison-based sorting and ordinary in-memory collections.

Database performance also depends on indexes, row counts, query plans, transaction contention, and the distribution of time ranges.

## 14. Validation and Failure Conditions

The implementations address the following conditions:

| Condition | Expected behavior |
|---|---|
| Start time equals end time | Reject interval |
| Start time exceeds end time | Reject interval |
| Negative job profit | Reject job |
| Duplicate job identifier | Reject duplicate |
| Empty meeting title | Reject booking |
| Empty participant collection | Reject booking |
| Duplicate meeting identifier | Reject booking |
| Conflicting active resource booking | Reject booking |
| Cancel unknown meeting | Return unsuccessful result |
| Cancel an already cancelled meeting | Return unsuccessful result |
| Non-positive requested duration | Reject availability request |
| Empty interval collection | Return an empty result or zero |
| Adjacent intervals | Apply half-open boundary rules |

Validation must occur at the application boundary and, where appropriate, at the database boundary.

## 15. Security and Production Considerations

A production scheduling system must account for more than algorithmic correctness.

Important controls include:

- Authenticate booking users.
- Authorize users for individual resources.
- Validate all external input.
- Use parameterized database statements.
- Enforce unique booking identifiers.
- Protect participant information.
- Maintain audit records.
- Use database transactions.
- Handle simultaneous booking attempts.
- Define time zones consistently.
- Restrict database permissions.
- Apply appropriate retention rules.

The Python and JavaScript file persistence examples are educational mechanisms, not multi-user booking databases.

The C++ and Java implementations use in-memory storage.

The PostgreSQL implementation provides persistent relational storage and database-level protection against overlapping confirmed reservations.

## 16. Important Limitations

The implementations deliberately use integer time boundaries in the in-memory examples.

These values represent abstract time units or minutes from a defined reference point.

They do not independently represent calendar dates, daylight-saving transitions, or recurring meetings.

The PostgreSQL implementation uses `TIMESTAMPTZ` for calendar-aware timestamps.

Other limitations include:

- Weighted job scheduling optimizes profit, not every possible business priority.
- Minimum platform calculation assumes each interval requires one exclusive resource.
- Greedy interval selection maximizes the number of activities, not their combined value.
- Basic meeting scheduling assumes one exclusive resource per meeting.
- Participant availability is not independently enforced in the sample booking services.
- Recurring bookings, reservation expiry, distributed coordination, and approval workflows are outside the implemented scope.
- The PostgreSQL weighted optimization routine uses recursive query processing and is intended for a compact learning dataset rather than very large production job collections.

The algorithms provide a foundation for understanding the relationship between interval mathematics, optimization, resource allocation, and transactional scheduling.
