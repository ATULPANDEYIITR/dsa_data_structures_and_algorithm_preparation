# Kruskal's Algorithm: Minimum Spanning Tree and Disjoint Set Union

## 1. Problem Definition

Kruskal's algorithm is a greedy algorithm for finding a Minimum Spanning Tree (MST) of a connected, weighted, undirected graph.

A spanning tree connects every vertex in a graph without containing a cycle. A graph containing V vertices has exactly V - 1 edges in every spanning tree.

The objective is to minimize the sum of the selected edge weights.

For a graph G = (V, E), the optimization problem is:

Minimize:

    MST Weight = Σ w(e), for every selected edge e

Subject to:

- Every vertex belongs to the spanning tree.
- The selected edges connect all vertices.
- The selected edges contain no cycle.
- Exactly V - 1 edges are selected when V > 0.

Kruskal's algorithm is particularly useful for sparse graphs and network-design problems.

## 2. Core Concepts

### 2.1 Edge Sorting

Kruskal's algorithm starts by sorting all graph edges in ascending order of weight.

For example:

| Edge | Weight |
|---|---:|
| B-C | 1 |
| B-D | 2 |
| D-E | 2 |
| A-C | 3 |
| E-F | 3 |
| A-B | 4 |
| C-D | 4 |
| C-E | 5 |
| D-F | 6 |

The smallest edge is evaluated first.

Sorting establishes the greedy processing order. It does not establish that every edge will be selected.

For E edges, comparison-based sorting requires O(E log E) time.

### 2.2 Greedy Selection

The algorithm considers edges in ascending weight order.

An edge is selected when it connects two different connected components.

An edge is rejected when its endpoints already belong to the same component.

The greedy decision is locally optimal because an edge connecting two separate components is a safe candidate for extending a minimum spanning forest.

The algorithm does not reconsider previously accepted edges.

### 2.3 Cycle Prevention

A cycle occurs when a path already exists between the two endpoints of a candidate edge.

Adding that edge would create a cycle.

For example:

- A-B has been selected.
- B-C has been selected.
- A-C is subsequently considered.

A and C are already connected through A-B-C. Selecting A-C would create a cycle.

Kruskal's algorithm therefore rejects A-C.

Cycle prevention is essential because a spanning tree must remain acyclic.

### 2.4 Disjoint Set Union

Disjoint Set Union (DSU), also called Union-Find, maintains a collection of non-overlapping sets.

Each connected component is represented by a separate set.

DSU provides two fundamental operations:

| Operation | Purpose |
|---|---|
| Find(x) | Identify the representative of x's component |
| Union(a, b) | Combine two different components |

If Find(a) and Find(b) return the same representative, the vertices are already connected.

Consequently, their edge must be rejected.

If the representatives differ, Union combines the components and the edge can be selected.

## 3. DSU Optimization Techniques

### 3.1 Path Compression

Without optimization, repeated Find operations may traverse long parent chains.

Path compression updates the parent of each visited vertex to point directly to the component representative.

This reduces the depth of the DSU structure.

Its effect becomes increasingly important when processing large edge collections.

### 3.2 Union by Rank

Union by rank attaches the root of a shallower tree below the root of a deeper tree.

The rank approximates tree height.

When both roots have equal rank, one becomes the parent and its rank increases.

### 3.3 Union by Size

Union by size attaches the smaller component below the larger component.

The size of the resulting component is updated after every successful union.

Union by size and union by rank are alternative balancing techniques. They should not be confused with the greedy edge-selection rule.

### 3.4 Amortized Complexity

With path compression and union by rank or size, DSU operations have nearly constant amortized complexity.

The inverse Ackermann function, α(V), describes this bound.

For practical graph sizes, α(V) grows extremely slowly.

## 4. Algorithm Workflow

The processing sequence is:

    Input Weighted Undirected Graph
                 |
                 v
          Validate Vertices
                 |
                 v
           Validate Edges
                 |
                 v
          Sort Edges by Weight
                 |
                 v
            Initialize DSU
                 |
                 v
          Read Next Smallest Edge
                 |
                 v
          Find Both Representatives
                 |
          +------+------+
          |             |
       Different       Same
       Components      Component
          |             |
          v             v
       Select         Reject
        Edge          Edge
          |             |
          v             |
       Union             |
       Components        |
          |              |
          +-------+------+
                  |
                  v
          Check Selected Edge Count
                  |
          +-------+-------+
          |               |
       V - 1 Reached   More Edges
          |               |
          v               v
       Stop          Process Next Edge
          |
          v
       Calculate Total Weight
          |
          v
       Return MST or Forest

The process stops when V - 1 edges have been selected for a non-empty connected graph.

If all available edges have been processed without reaching this count, the graph is disconnected.

## 5. Worked Example

Consider the following weighted graph.

| Edge | Weight |
|---|---:|
| A-B | 4 |
| A-C | 3 |
| B-C | 1 |
| B-D | 2 |
| C-D | 4 |
| C-E | 5 |
| D-E | 2 |
| D-F | 6 |
| E-F | 3 |

There are six vertices and nine edges.

The sorted order is:

1. B-C: 1
2. B-D: 2
3. D-E: 2
4. A-C: 3
5. E-F: 3
6. A-B: 4
7. C-D: 4
8. C-E: 5
9. D-F: 6

### 5.1 Edge Evaluation

| Edge | Weight | Decision | Reason |
|---|---:|---|---|
| B-C | 1 | Select | Different components |
| B-D | 2 | Select | Different components |
| D-E | 2 | Select | Different components |
| A-C | 3 | Select | Different components |
| E-F | 3 | Select | Different components |
| A-B | 4 | Reject | Cycle would form |

At this point, five edges have been selected.

Since V = 6:

    Required MST edges = V - 1 = 5

The algorithm terminates.

### 5.2 Minimum Spanning Tree

Selected edges:

- B-C: 1
- B-D: 2
- D-E: 2
- A-C: 3
- E-F: 3

Total weight:

    1 + 2 + 2 + 3 + 3 = 11

The resulting MST connects all six vertices with five edges and contains no cycle.

## 6. Correctness Principles

Kruskal's algorithm relies on the cut property of minimum spanning trees.

A cut divides the vertices of a graph into two non-overlapping sets.

A light edge crossing a cut is a safe candidate for inclusion in some minimum spanning tree when the cut respects the edges already selected.

The algorithm progressively combines connected components using minimum-weight eligible edges.

The cycle property provides another useful perspective: an edge that is strictly the unique maximum-weight edge on a cycle cannot belong to any MST.

The greedy algorithm and DSU together preserve the forest structure throughout execution.

### Important Distinction

Kruskal's algorithm does not select every globally smallest edge.

It selects the smallest edge that connects two different components.

An edge with a small weight can still be rejected when it creates a cycle.

## 7. Minimum Spanning Tree Versus Minimum Spanning Forest

A Minimum Spanning Tree requires a connected input graph.

A Minimum Spanning Forest is produced when the input graph contains multiple connected components.

| Property | MST | Minimum Spanning Forest |
|---|---|---|
| Input | Connected graph | Connected or disconnected graph |
| Connectivity | One component | Multiple components possible |
| Cycles | None | None |
| Selected edges | V - 1 | V - C |
| Optimization | Minimum total weight | Minimum total weight within components |

Here, C represents the number of connected components.

For an empty graph, the implementation defines the result as an empty spanning forest with zero components.

A single-vertex graph has a valid spanning tree with zero edges.

## 8. Implementation Architecture

The five source files implement the same algorithm using different engineering approaches.

### 8.1 Python

The Python implementation uses:

- `Edge` as an immutable dataclass.
- `EdgeDecision` as an enumeration.
- `WeightedUndirectedGraph` as the graph abstraction.
- `DisjointSetUnion` for connectivity tracking.
- `MSTResult` for the execution result.
- Custom exceptions for invalid and disconnected graphs.
- `unittest` for executable validation.

The implementation uses dictionaries for DSU parent and rank mappings, sets for vertex uniqueness, and lists for edge storage.

Iterative path compression avoids recursive call-depth concerns.

The graph can return either an MST or a minimum spanning forest through the `require_connected` parameter.

### 8.2 JavaScript

The JavaScript implementation introduces an event-driven execution model.

Its main components are:

| Component | Responsibility |
|---|---|
| `Edge` | Validated immutable edge |
| `DisjointSet` | Union-Find operations |
| `WeightedGraph` | Graph state and revision management |
| `ConnectivityPolicy` | Connectivity requirement |
| `KruskalEngine` | Asynchronous execution |

The graph extends Node.js `EventEmitter`.

Events distinguish:

- Vertex registration.
- Edge registration.
- Edge selection.
- Cycle rejection.
- Algorithm completion.

The engine takes a graph snapshot before processing.

This prevents subsequent graph modifications from changing the input of an ongoing computation.

An `AbortSignal` supports cooperative cancellation between edge evaluations.

Periodic event-loop yielding improves responsiveness for larger inputs. It does not make the sorting or DSU operations parallel.

### 8.3 C++17

The C++ implementation uses compact integer indexing to represent arbitrary string-labelled vertices.

Its DSU uses:

- `vector<int>` for parent references.
- `vector<int>` for rank values.
- Iterative path compression.
- Union by rank.

The graph uses STL containers:

- `set` for unique vertices.
- `vector` for edges.
- `unordered_map` for vertex-to-index mapping.
- `sort` for greedy edge ordering.

`EdgeEvaluation` records whether an edge was selected or rejected.

The additional validation service checks the structural requirements of a spanning tree.

The implementation avoids external libraries and uses standard C++17 facilities.

### 8.4 Java 17

The Java implementation models an enterprise-oriented graph-processing service.

Its architecture separates graph storage, connectivity policy, algorithm execution, and reporting.

| Type | Responsibility |
|---|---|
| `Edge` | Validated edge record |
| `GraphSnapshot` | Immutable computation input |
| `DisjointSet` | Connectivity management |
| `GraphValidationPolicy` | Validation contract |
| `ConnectivityPolicy` | MST versus forest policy |
| `KruskalService` | Algorithm execution |
| `GraphReportingService` | Execution reporting |

Java records represent immutable domain values.

The graph uses synchronized mutation and snapshot operations to provide a consistent input view.

`AtomicLong` maintains the graph revision.

The service accepts an explicit connectivity policy rather than embedding application requirements directly into the sorting or DSU implementation.

## 9. PostgreSQL Data Model

The PostgreSQL implementation models graph storage, algorithm executions, selected edges, and edge-processing decisions.

The database schema is `kruskal_lab`.

### 9.1 Relational Structure

    graph
      |
      +---- vertex
      |       |
      |       +---- graph_edge
      |                 |
      |                 +---- mst_edge
      |                 |
      |                 +---- edge_evaluation
      |
      +---- mst_run
                 |
                 +---- mst_edge
                 |
                 +---- edge_evaluation

### 9.2 Tables

| Table | Purpose |
|---|---|
| `graph` | Graph definitions |
| `vertex` | Vertices belonging to graphs |
| `graph_edge` | Weighted undirected edges |
| `mst_run` | Algorithm execution metadata |
| `mst_edge` | Selected minimum spanning forest edges |
| `edge_evaluation` | Selected and rejected edge decisions |

Composite foreign keys ensure that edge endpoints belong to the same graph.

The database prevents self-loops through a check constraint.

Parallel edges are allowed because they may have different weights or represent distinct physical connections.

### 9.3 Algorithm Execution

The `compute_kruskal()` function performs the algorithm using PL/pgSQL.

Its execution sequence is:

1. Lock the graph row.
2. Read the vertex and edge counts.
3. Create an execution record.
4. Assign contiguous integer positions to vertex identifiers.
5. Initialize parent and rank arrays.
6. Read edges ordered by weight and edge identifier.
7. Find the representatives of both endpoints.
8. Apply path compression.
9. Apply union by rank.
10. Record selected and rejected edges.
11. Update execution statistics.
12. Validate connectivity requirements.

The JSONB mapping converts arbitrary database vertex identifiers into compact DSU array positions.

This is necessary because identity-generated database identifiers are not guaranteed to be contiguous.

### 9.4 Transaction Handling

The function runs inside the calling PostgreSQL transaction.

An exception rolls back its partial changes, including its execution record and intermediate results.

The graph-row lock serializes algorithm executions for the same graph and coordinates with transactions that follow the same locking convention.

Applications should also prevent direct graph modifications during computation, using suitable permissions and transaction isolation.

### 9.5 Indexing

The main performance index is:

`idx_edge_graph_weight`

It supports graph-specific edge retrieval in ascending weight order.

Additional indexes support vertex and edge endpoint lookups.

The database stores execution decisions separately from selected edges, allowing rejected cycle-forming edges to remain available for analysis.

## 10. Complexity Analysis

Let:

- V = number of vertices.
- E = number of edges.
- C = number of connected components.

| Operation | Complexity |
|---|---|
| Initialize DSU | O(V) |
| Sort edges | O(E log E) |
| Find | O(α(V)) amortized |
| Union | O(α(V)) amortized |
| Process all edges | O(E α(V)) |
| Construct MST or forest | O(E log E) |
| DSU storage | O(V) |
| Edge storage | O(E) |

The total time complexity is:

    O(V + E log E + E α(V))

For ordinary comparison-based sorting, this is commonly expressed as:

    O(E log E)

The overall space complexity is:

    O(V + E)

This includes the graph representation, sorted edge collection, DSU structures, and result records.

The algorithm is particularly effective when E is relatively small compared with V².

## 11. Edge Cases and Validation

The implementations explicitly handle the following conditions.

| Condition | Expected behavior |
|---|---|
| Empty graph | Return an empty result |
| Single vertex | Return zero selected edges |
| Disconnected graph | Return a forest or raise an error |
| Parallel edges | Evaluate each independently |
| Negative weights | Accept valid finite weights |
| Equal weights | Apply deterministic tie-breaking |
| Self-loop | Reject during input validation |
| Infinite weight | Reject during input validation |
| NaN weight | Reject during input validation |
| Unknown DSU vertex | Raise an error |
| Repeated union | Return false |
| Cycle-forming edge | Reject |
| Already connected graph | Stop after V - 1 selections |

Negative edge weights do not invalidate Kruskal's algorithm. The algorithm depends on edge ordering and connectivity rather than non-negative weights.

Equal-weight edges can produce multiple valid MSTs. Deterministic tie-breaking makes execution reproducible but does not imply that the MST is unique.

## 12. Practical Applications

Kruskal's algorithm can support network-design decisions in several domains.

### Telecommunications

Vertices represent communication sites, and weighted edges represent estimated connection costs.

The algorithm identifies a minimum-cost network that connects all required sites.

### Enterprise Infrastructure

Vertices represent data centers, offices, or network switches.

Weights can represent installation costs, cable lengths, or estimated connection expenses.

### Transportation Planning

Vertices represent locations, while edges represent candidate transport connections.

Weights can represent construction costs or other additive planning costs.

### Electrical Distribution

Vertices represent distribution points, and edges represent possible connections.

The resulting spanning tree provides a cost-oriented connection structure.

In real infrastructure, a minimum spanning tree is not automatically an operationally optimal design. Capacity, reliability, redundancy, latency, geographic restrictions, and regulatory requirements may require additional constraints.

## 13. Limitations and Engineering Considerations

### 13.1 No Redundant Paths

An MST contains no cycles.

Consequently, removing one selected edge disconnects its tree component.

A production network may require redundant connections for fault tolerance. In that situation, an MST alone is insufficient.

### 13.2 Static Edge Weights

The algorithm assumes that edge weights remain stable during a computation.

Changing weights during execution can invalidate the result.

The JavaScript and Java implementations use graph snapshots to isolate algorithm input.

The PostgreSQL implementation locks the graph row during its computation.

### 13.3 Floating-Point Precision

Python, JavaScript, C++, and Java use floating-point numeric representations in their graph implementations.

Floating-point addition may introduce small numerical differences.

For financial or high-precision cost calculations, fixed-point or decimal arithmetic is preferable.

The SQL implementation uses PostgreSQL `NUMERIC` for edge weights and total weights.

### 13.4 Dynamic Graphs

Ordinary Kruskal execution is designed for a fixed graph.

If vertices or edge weights change frequently, repeatedly sorting and processing the entire edge collection can be expensive.

The implementations do not claim to provide a fully dynamic MST data structure.

### 13.5 Parallel Processing

Edge sorting can be performed with optimized sorting implementations, but the greedy selection stage depends on the evolving component structure.

Naively processing edges concurrently can introduce inconsistent DSU operations or incorrect selections.

Parallel MST algorithms require additional synchronization or specialized approaches.

## 14. Verification Criteria

A computed result can be checked using the following invariants.

For a non-empty connected graph:

    Selected edge count = V - 1

For a minimum spanning forest:

    Selected edge count = V - C

For every selected edge:

- Its endpoints must belong to different components before selection.
- Its selection must reduce the component count by one.
- It must not introduce a cycle.

For every rejected edge:

- Its endpoints must already belong to the same component.

The total weight must equal the sum of the selected edge weights.

These invariants provide practical checks for implementation correctness, execution auditing, and database result validation.
