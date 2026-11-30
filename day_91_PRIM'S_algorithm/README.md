# Prim's Algorithm: Minimum Spanning Tree Construction

## 1. Introduction

Prim's algorithm is a greedy graph algorithm used to construct a Minimum Spanning Tree (MST) of a connected, weighted, undirected graph.

A Minimum Spanning Tree connects every vertex in a graph while minimizing the sum of the selected edge weights.

For a graph containing V vertices and E edges, an MST has exactly:

**V - 1 edges**

The algorithm begins with an arbitrary starting vertex and repeatedly selects the minimum-weight edge connecting an already included vertex to a vertex that has not yet been included.

The process terminates when every vertex belongs to the spanning tree.

## 2. Mathematical Foundation

A weighted undirected graph is represented as:

G = (V, E)

Where:

- V represents the set of vertices.
- E represents the set of undirected edges.
- w(u, v) represents the weight of the edge connecting vertices u and v.

The objective is to find a spanning tree T such that:

\[
T \subseteq E
\]

\[
|T| = |V| - 1
\]

The total cost must be minimized:

\[
MST(G) = \min \sum_{e \in T} w(e)
\]

The graph must be connected to have a spanning tree.

Prim's algorithm can operate with positive, zero, and negative edge weights. Negative weights do not invalidate its greedy selection rule.

## 3. Important Terminology

| Term | Meaning |
|---|---|
| Graph | A collection of vertices and edges |
| Vertex | An individual node in a graph |
| Edge | A connection between two vertices |
| Weighted edge | An edge associated with a numerical cost |
| Undirected graph | A graph where edges can be traversed in both directions |
| Spanning tree | A connected, acyclic subgraph containing every vertex |
| Minimum Spanning Tree | A spanning tree having minimum total edge weight |
| Priority queue | A data structure that retrieves the highest-priority element |
| Min-heap | A heap where the smallest element has the highest priority |
| Greedy algorithm | An algorithm that makes locally optimal selections |
| Visited set | Vertices already incorporated into the MST |
| Crossing edge | An edge connecting a visited vertex to an unvisited vertex |

## 4. How Prim's Algorithm Works

Prim's algorithm maintains two groups of vertices:

- Visited vertices: already included in the MST.
- Unvisited vertices: not yet included in the MST.

At every iteration, it selects the minimum-weight edge connecting these groups.

### Algorithm workflow

1. Select a starting vertex.
2. Mark the starting vertex as visited.
3. Insert its outgoing edges into a min-priority queue.
4. Extract the minimum-weight edge.
5. Check whether its destination is already visited.
6. If already visited, discard the edge.
7. Otherwise, include the edge in the MST.
8. Mark the destination vertex as visited.
9. Insert its eligible outgoing edges into the priority queue.
10. Repeat until V - 1 edges have been selected.

If the priority queue becomes empty before all vertices are included, the graph is disconnected.

### Algorithm flow

    START
      |
      v
    Construct weighted undirected graph
      |
      v
    Select starting vertex
      |
      v
    Mark starting vertex as visited
      |
      v
    Insert candidate edges into min-heap
      |
      v
    Extract minimum-weight edge
      |
      v
    Is destination already visited?
      |
      +------ YES ------> Discard edge
      |                       |
      NO                      |
      |                       |
      v                       |
    Add edge to MST           |
      |                       |
      v                       |
    Mark destination visited |
      |                       |
      v                       |
    Insert eligible edges    |
      |                       |
      +-----------------------+
      |
      v
    Are all vertices connected?
      |
      +------ NO ------> Continue
      |
      YES
      |
      v
    Calculate total MST cost
      |
      v
    END

## 5. Priority Queue and Min-Heap

A priority queue is central to an efficient implementation of Prim's algorithm.

It stores candidate edges according to their weights.

The minimum-weight edge is extracted first.

A binary min-heap provides the following operations:

| Operation | Time complexity |
|---|---:|
| Insert an edge | O(log E) |
| Extract minimum edge | O(log E) |
| Inspect minimum edge | O(1) |
| Store candidate edges | O(E) |

The Python implementation uses `heapq`.

The JavaScript implementation defines a binary min-heap using an array.

The C++17 implementation uses `std::priority_queue` with a custom comparator to implement minimum-first ordering.

The Java 17 implementation uses `PriorityQueue<Candidate>`.

The PostgreSQL implementation selects the minimum crossing edge using relational ordering and `LIMIT 1`. It provides a database-oriented alternative rather than implementing a binary heap.

## 6. Practical Example

Consider a network containing six vertices:

A, B, C, D, E, F.

The weighted edges are:

| Source | Destination | Weight |
|---|---|---:|
| A | B | 2 |
| A | C | 3 |
| B | C | 1 |
| B | D | 4 |
| C | D | 5 |
| C | E | 6 |
| D | E | 2 |
| D | F | 3 |
| E | F | 1 |

The starting vertex is A.

### Iteration 1

Visited vertices:

A

Candidate edges:

| Edge | Weight |
|---|---:|
| A-B | 2 |
| A-C | 3 |

Select A-B.

Current MST cost = 2.

### Iteration 2

Visited vertices:

A, B

Eligible candidate edges:

| Edge | Weight |
|---|---:|
| A-C | 3 |
| B-C | 1 |
| B-D | 4 |

Select B-C.

Current MST cost = 3.

### Iteration 3

Visited vertices:

A, B, C

Eligible candidate edges:

| Edge | Weight |
|---|---:|
| B-D | 4 |
| C-D | 5 |
| C-E | 6 |

Select B-D.

Current MST cost = 7.

### Iteration 4

Visited vertices:

A, B, C, D

Eligible candidate edges:

| Edge | Weight |
|---|---:|
| C-E | 6 |
| D-E | 2 |
| D-F | 3 |

Select D-E.

Current MST cost = 9.

### Iteration 5

Visited vertices:

A, B, C, D, E

Eligible candidate edges:

| Edge | Weight |
|---|---:|
| D-F | 3 |
| E-F | 1 |

Select E-F.

Current MST cost = 10.

### Final MST

| Selected edge | Weight |
|---|---:|
| A-B | 2 |
| B-C | 1 |
| B-D | 4 |
| D-E | 2 |
| E-F | 1 |
| **Total** | **10** |

The minimum spanning tree contains six vertices and five selected edges.

The total MST cost is 10.

## 7. Implementation Details

### 7.1 Python

The Python implementation uses an adjacency-list representation.

The `WeightedGraph` class manages graph construction and edge validation.

The `Edge` dataclass represents individual MST edges.

The `MSTResult` dataclass stores:

- Selected edges.
- Total MST cost.
- Number of vertices.

The `heapq` module implements the priority queue.

Each priority-queue entry contains:

- Edge weight.
- Sequence number.
- Source vertex.
- Destination vertex.

The sequence number provides deterministic tie-breaking without requiring arbitrary vertex objects to support ordering.

A visited set prevents cycles and duplicate vertex inclusion.

The implementation also checks whether the number of selected edges equals V - 1.

### 7.2 JavaScript

The JavaScript implementation provides an event-driven graph model.

Its `MinHeap` class implements:

- Heap insertion.
- Minimum extraction.
- Heap reordering.
- Empty-queue handling.

The `WeightedGraph` class extends Node.js `EventEmitter`.

Three events represent important execution activities:

| Event | Purpose |
|---|---|
| `edgeAdded` | Reports graph modifications |
| `edgeSelected` | Reports an edge incorporated into the MST |
| `mstCompleted` | Reports successful MST construction |

The `prim()` method is asynchronous.

For larger graphs, it periodically yields to the Node.js event loop using `setImmediate`.

This improves event-loop responsiveness, although it does not move the computation to another thread.

### 7.3 C++17

The C++ implementation models a network infrastructure graph.

It uses:

- `unordered_map` for adjacency lists.
- `unordered_set` for visited vertices.
- `vector` for MST storage.
- `priority_queue` for minimum-edge extraction.
- Structures for graph edges, candidates, and MST results.

The custom comparator reverses the default priority-queue ordering.

The sequence number provides deterministic ordering for equal-weight candidates.

Exceptions handle invalid input, disconnected graphs, and violated MST invariants.

### 7.4 Java 17

The Java implementation uses an enterprise-oriented domain model.

Its principal components are:

| Component | Responsibility |
|---|---|
| `WeightedGraph` | Graph construction and algorithm execution |
| `Edge` | Immutable weighted edge |
| `Candidate` | Priority-queue entry |
| `MSTResult` | Immutable algorithm result |
| `NetworkStatus` | Vertex inclusion state |
| `GraphValidationException` | Invalid graph input |
| `DisconnectedGraphException` | Connectivity failure |
| `MSTVerificationService` | Result integrity verification |

Java records provide immutable representations for edges, candidates, and MST results.

`PriorityQueue` provides minimum-weight edge extraction.

The verification service checks the expected edge count and recalculates the total cost.

### 7.5 PostgreSQL

The PostgreSQL implementation models graph data relationally.

Its schema contains:

| Table | Purpose |
|---|---|
| `graphs` | Stores graph definitions |
| `vertices` | Stores graph vertices |
| `edges` | Stores weighted undirected edges |
| `mst_runs` | Stores algorithm execution history |
| `mst_selected_edges` | Stores selected MST edges |

Composite foreign keys ensure that edge endpoints belong to the same graph.

The edge constraint `source_vertex_id < destination_vertex_id` provides a canonical representation of undirected edges.

Consequently, the same undirected connection cannot be inserted twice in opposite directions.

The `construct_mst()` function performs Prim's algorithm through relational minimum-edge selection.

It maintains a visited-vertex array and repeatedly selects the minimum-weight crossing edge.

The `mst_runs` table records successful and failed executions.

The reporting view provides execution status, vertex count, selected edge count, and total cost.

## 8. Correctness of Prim's Algorithm

Prim's algorithm relies on the cut property of minimum spanning trees.

Consider a cut that separates the already constructed MST vertices from the remaining vertices.

The minimum-weight edge crossing that cut is safe to include in an MST.

This property follows from an exchange argument.

Suppose an MST does not contain the minimum crossing edge.

Adding that edge to the existing MST creates a cycle.

The cycle contains another edge crossing the same cut.

Replacing that other edge with the minimum crossing edge cannot increase the total tree weight.

Therefore, selecting the minimum crossing edge preserves the possibility of constructing an MST.

Repeated application of this property produces a minimum spanning tree.

## 9. Complexity Analysis

For an adjacency-list implementation using a binary min-heap:

| Operation | Complexity |
|---|---|
| Initialize visited structure | O(V) |
| Insert candidate edges | O(E log E) |
| Extract minimum candidates | O(E log E) |
| Process vertices | O(V) |
| Construct MST | O((V + E) log V) |
| Store adjacency list | O(V + E) |
| Store priority queue | O(E) |

The commonly stated complexity is:

\[
O((V+E)\log V)
\]

For a connected simple graph, E is at least V - 1, and log E is asymptotically bounded by a constant multiple of log V.

The overall auxiliary and graph storage requirement is:

\[
O(V+E)
\]

The PostgreSQL implementation has a different performance profile because each iteration executes a relational minimum-edge query. Its execution cost depends on the number of vertices, edges, indexes, query plans, and repeated scans.

## 10. Important Edge Cases

The implementations address several conditions.

| Condition | Expected behavior |
|---|---|
| Empty graph | Return an empty MST with cost zero |
| Single vertex | Return zero edges and zero cost |
| Disconnected graph | Report an error |
| Unknown starting vertex | Reject the request |
| Negative edge weight | Accept the edge |
| Zero-weight edge | Accept the edge |
| Equal-weight edges | Apply deterministic tie-breaking |
| Self-loop | Reject during graph construction |
| Duplicate edges | The implementations permit parallel edges except where the PostgreSQL uniqueness constraint prevents them |
| Invalid numeric weight | Reject non-finite values |
| Already visited destination | Ignore the stale candidate |

Parallel edges do not invalidate Prim's algorithm. The algorithm can consider multiple connections between the same pair of vertices and select the cheapest eligible connection.

## 11. Prim's Algorithm vs. Kruskal's Algorithm

Both algorithms construct minimum spanning trees, but their selection mechanisms differ.

| Criterion | Prim's algorithm | Kruskal's algorithm |
|---|---|---|
| Strategy | Expands one connected tree | Builds a forest of components |
| Main data structure | Priority queue | Disjoint Set Union |
| Selection | Minimum crossing edge | Minimum remaining edge |
| Cycle handling | Visited vertices | Component membership |
| Edge processing | Based on current tree boundary | Global edge ordering |
| Common complexity | O((V + E) log V) | O(E log E) |
| Natural representation | Adjacency list | Edge list |

Prim's algorithm is particularly suitable when the graph is represented using adjacency lists and the objective is to grow a single connected spanning tree.

Kruskal's algorithm is often convenient when edges are already available as a sorted or sortable collection.

## 12. Practical Applications

Minimum spanning trees are useful in systems where every required location or node must be connected while minimizing aggregate connection cost.

### Computer network design

Connecting network switches, data centers, routers, and communication nodes while minimizing total cable or connection cost.

### Telecommunications

Designing economical communication infrastructure between geographically distributed locations.

### Electrical distribution

Planning connections between distribution points while minimizing the total length or cost of selected connections, subject to the simplified spanning-tree model.

### Transportation infrastructure

Finding a minimum-cost network connecting a set of required locations.

### Distributed infrastructure

Designing basic connectivity structures between servers, data centers, and network facilities.

### Clustering

MST structures can support clustering techniques that identify groups by removing selected high-weight edges.

## 13. Security and Production Considerations

Prim's algorithm is a graph optimization algorithm, not a complete infrastructure deployment system.

A production implementation should consider:

- Validate graph identifiers and vertex references.
- Reject non-finite edge weights.
- Apply limits to graph size and input volume.
- Protect graph modifications with appropriate access controls.
- Use database transactions when storing execution results.
- Preserve the original graph when calculating an MST.
- Distinguish algorithm failure from database failure.
- Record execution duration and graph size.
- Avoid unrestricted memory allocation for untrusted graph inputs.
- Use sufficiently precise numeric types for financial or infrastructure cost calculations.

For monetary calculations, integer minor units or an appropriate decimal representation are preferable to binary floating-point values.

The PostgreSQL implementation uses `NUMERIC` for edge weights and accumulated costs.

## 14. Limitations

A minimum spanning tree assumes an undirected weighted graph.

It minimizes the sum of selected edge weights but does not necessarily minimize:

- Maximum individual connection distance.
- Network latency.
- Communication delay.
- Network congestion.
- Failure probability.
- Number of hops between arbitrary vertices.
- Operational maintenance cost not represented in the edge weights.

An MST also does not provide redundant paths. Removing a selected tree edge disconnects the resulting spanning tree.

For infrastructure systems requiring resilience, additional constraints and redundant connections must be incorporated into the network design.

When multiple MSTs have identical minimum total costs, Prim's algorithm may produce different valid trees depending on tie-breaking and graph representation.

## 15. Execution and Verification

The five implementations demonstrate the same fundamental algorithm through different engineering approaches.

| Implementation | Execution | Main mechanism |
|---|---|---|
| Python | `python prim.py` | `heapq` |
| JavaScript | `node prim.js` | Custom binary min-heap |
| C++17 | Compile with `g++ -std=c++17 -O2 main.cpp -o prim` and execute `./prim` | `std::priority_queue` |
| Java 17 | `javac Main.java` followed by `java Main` | `PriorityQueue` |
| PostgreSQL | Execute the SQL script using PostgreSQL | Relational minimum-edge selection |

For the sample graph, the expected result is:

- Number of vertices: 6
- Number of MST edges: 5
- Minimum total MST cost: 10

The implementations also demonstrate disconnected graph detection.

The central invariant is:

\[
|E_{MST}| = |V| - 1
\]

For a connected graph, this invariant, combined with connectivity and acyclicity, establishes that the constructed structure is a spanning tree.
