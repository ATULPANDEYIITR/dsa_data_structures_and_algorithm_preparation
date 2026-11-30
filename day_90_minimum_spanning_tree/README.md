# Minimum Spanning Tree

## 1. Problem Definition

A Minimum Spanning Tree (MST) is a minimum-cost spanning tree of a connected, undirected, weighted graph.

A weighted graph is represented as:

\[
G=(V,E,w)
\]

Where:

- \(V\) is the set of vertices.
- \(E\) is the set of undirected edges.
- \(w(u,v)\) is the weight assigned to an edge connecting vertices \(u\) and \(v\).

The objective is to select a subset of edges that connects every vertex while minimizing the sum of selected edge weights.

\[
MST=\arg\min_{T\subseteq E}\sum_{e\in T}w(e)
\]

Subject to the following conditions:

1. Every vertex belongs to the resulting tree.
2. Every vertex is reachable from every other vertex.
3. No cycle exists.
4. Exactly \(V-1\) edges are selected for a graph with \(V\) vertices.

The implementations model an enterprise communication network in which vertices represent data centers and edge weights represent network installation costs.

## 2. Spanning Tree

A spanning tree is a connected, acyclic subgraph containing every vertex of the original graph.

Consider six data centers:

| Vertex | Data center |
|---|---|
| A | Data Center A |
| B | Data Center B |
| C | Data Center C |
| D | Data Center D |
| E | Data Center E |
| F | Data Center F |

A valid spanning tree must connect all six data centers using exactly five edges.

A graph can have multiple spanning trees. Their costs may differ.

A spanning tree is not necessarily a minimum spanning tree. It becomes an MST only when its total edge weight is minimum among all possible spanning trees.

### Important properties

- A spanning tree contains no cycles.
- Removing any selected edge disconnects the tree.
- Adding an unselected edge creates exactly one cycle.
- Every connected undirected graph has at least one spanning tree.
- A disconnected graph has no spanning tree covering all its vertices.

For disconnected graphs, algorithms can instead construct a minimum spanning forest, which contains a minimum spanning tree for each connected component.

## 3. Minimum Spanning Tree

The MST problem is an optimization problem.

For example, consider the following weighted edges:

| Edge | Weight |
|---|---:|
| A-B | 4 |
| A-C | 3 |
| B-C | 1 |
| B-D | 2 |
| C-D | 4 |
| C-E | 5 |
| D-E | 2 |
| D-F | 3 |
| E-F | 1 |
| B-F | 7 |

A minimum spanning tree for this network selects:

| Selected edge | Weight |
|---|---:|
| B-C | 1 |
| E-F | 1 |
| B-D | 2 |
| D-E | 2 |
| A-C | 3 |
| **Total** | **9** |

The selected edges connect all six vertices without creating a cycle.

The objective is not to find the shortest route between two particular vertices. It is to minimize the total weight required to connect the entire network.

### Minimum spanning tree versus shortest path

| Property | MST | Shortest path |
|---|---|---|
| Objective | Minimize total network weight | Minimize path cost |
| Scope | Entire graph | Selected source and destination |
| Output | Spanning tree | Shortest route or paths |
| Cycle requirement | No cycles | Depends on graph representation |
| Typical algorithms | Kruskal, Prim | Dijkstra, Bellman-Ford |

## 4. Cut Intuition

A cut divides the vertices of a graph into two disjoint, non-empty sets.

For a graph with vertex set \(V\), a cut is:

\[
(S,V-S)
\]

An edge crosses the cut when one endpoint belongs to \(S\) and the other belongs to \(V-S\).

Consider:

- Left partition: A, B, C
- Right partition: D, E, F

The edges crossing this cut are:

| Edge | Weight |
|---|---:|
| B-D | 2 |
| C-D | 4 |
| C-E | 5 |
| B-F | 7 |

The minimum-weight crossing edge is B-D, with weight 2.

### Cut property

The cut property is the central theoretical justification for greedy MST algorithms.

For any cut of a connected weighted undirected graph, a minimum-weight edge crossing that cut is safe to include in at least one MST.

An edge is safe when selecting it does not prevent the construction of an optimal spanning tree.

When multiple crossing edges have equal minimum weight, more than one edge may be valid.

The property explains why selecting locally minimum-cost edges can lead to a globally optimal spanning tree.

### Safe edge selection

A valid MST algorithm must avoid selecting an edge that creates a cycle within the currently selected forest.

The cut property and the cycle constraint work together:

- The cut property identifies a safe minimum-cost candidate.
- The cycle constraint preserves the tree structure.
- Repeated safe selections eventually connect all vertices.

## 5. Edge Selection

An MST algorithm repeatedly selects edges while maintaining a forest.

Initially, every vertex forms an independent component.

Each accepted edge joins two different components.

An edge connecting vertices already in the same component is rejected because it would create a cycle.

For a connected graph, the process ends after exactly \(V-1\) successful selections.

### Edge selection workflow

```text
Weighted Graph
      |
      v
Initialize Components
      |
      v
Evaluate Candidate Edge
      |
      v
Would Edge Create a Cycle?
      |
   +--+--+
   |     |
  Yes    No
   |     |
Reject  Select
   |     |
   +--+--+
      |
      v
All Vertices Connected?
      |
   +--+--+
   |     |
  No    Yes
   |     |
Repeat  MST


Edge weights can be positive, zero, or negative. Negative weights do not invalidate the MST problem because the objective is to minimize the total selected edge weight.
6. Kruskal's Algorithm
Kruskal's algorithm constructs a minimum spanning forest by processing edges in ascending weight order.
Mechanism
1. Initialize a separate component for every vertex.
2. Sort all edges by increasing weight.
3. Examine the next minimum-weight edge.
4. Determine whether its endpoints belong to different components.
5. Select the edge if the components differ.
6. Merge the two components.
7. Reject the edge if both endpoints already belong to the same component.
8. Stop when \(V-1\) edges have been selected or no candidates remain.
Disjoint Set Union
The Python, C++17, and Java implementations use a Disjoint Set Union (DSU) structure.

DSU maintains connected components using:
- find: identifies the representative of a component.
- union: combines two different components.
- Path compression: shortens future representative lookups.
- Union by rank: attaches a smaller tree below a larger tree.
These optimizations make component operations extremely efficient in practice.
Complexity
For \(V\) vertices and \(E\) edges:
Operation	Complexity
Edge sorting	\(O(E\log E)\)
DSU operations	Approximately \(O(E\alpha(V))\)
Total	\(O(E\log E)\)
Additional space	\(O(V+E)\)

Here, \(\alpha(V)\) is the inverse Ackermann function, which grows extremely slowly.

Kruskal is particularly useful when the graph is represented as an edge list.
7. Prim's Algorithm
Prim's algorithm grows a single tree from a selected starting vertex.

Unlike Kruskal, it does not globally sort all edges before execution.
Mechanism
1. Choose a starting vertex.
2. Mark it as visited.
3. Insert its outgoing edges into a minimum-priority queue.
4. Extract the minimum-weight candidate.
5. Reject it if its destination is already visited.
6. Otherwise, select the edge and visit its destination.
7. Insert the newly visited vertex's outgoing edges.
8. Continue until all vertices have been visited or the queue becomes empty.
Priority queue
The priority queue maintains candidate edges ordered by weight.

This avoids repeatedly scanning every edge to identify the next minimum candidate.

The Python implementation uses heapq.

The Java implementation uses PriorityQueue.

The C++ implementation uses std::priority_queue with a minimum-order comparator.

The JavaScript implementation includes a binary minimum heap.
Complexity
With an adjacency list and binary heap:
\[
O((V+E)\log E)
\]

The space complexity is:
\[
O(V+E)
\]

Prim is useful when the graph is naturally represented through adjacency lists and incremental expansion is convenient.

For dense graphs, an adjacency-matrix implementation with a linear minimum search can achieve \(O(V^2)\) time.
8. Kruskal Versus Prim
Characteristic	Kruskal	Prim
Strategy	Global edge selection	Incremental tree growth
Main structure	Disjoint Set Union	Minimum priority queue
Edge processing	Sorted edge list	Current tree boundary
Starting vertex	Not required	Required for non-empty graph
Cycle prevention	DSU component comparison	Visited-vertex check
Disconnected graph	Produces a forest	Single-start implementation produces one component
Typical complexity	\(O(E\log E)\)	\(O((V+E)\log E)\)

Both algorithms produce an MST when the graph is connected.

Their resulting edge sets can differ when multiple MSTs have the same minimum total weight.
9. Python Implementation
The Python implementation provides a complete graph simulation.
Main components
Component	Responsibility
Edge	Immutable weighted-edge representation
DisjointSet	Component tracking and cycle prevention
WeightedGraph	Vertex, edge, and adjacency management
kruskal()	Global minimum-edge selection
prim()	Priority-queue-based expansion
cut_crossing_edges()	Cut boundary analysis
verify_mst()	Structural verification
save_result()	Atomic JSON result storage

The implementation uses dataclasses for edge representation and dictionaries for adjacency management.

The graph stores an undirected edge in both adjacency directions.

The Kruskal method returns selected edges, total weight, connectivity, and component count.

The Prim method uses a heap to process minimum-weight boundary edges.
Validation
The verification routine checks:
- Connectivity.
- Exactly \(V-1\) selected edges.
- Absence of cycles.
- Agreement between Kruskal and Prim total weights.
The script also tests disconnected graphs, empty graphs, and isolated vertices.

The JSON output is written through a temporary file before replacing the destination file.
10. JavaScript Implementation
The JavaScript implementation uses an event-driven architecture.
Main components
Component	Responsibility
WeightedGraph	Graph storage and validation
MinHeap	Binary minimum heap
DisjointSet	Iterative component management
MSTService	Kruskal and Prim services
EventEmitter	Selection and rejection events
saveResult()	Asynchronous result persistence

The graph uses private class fields to protect its internal adjacency representation.

Its public accessors return copies rather than exposing mutable internal collections.

The MST service emits two important events:
- edge:selected: an edge has been accepted.
- edge:rejected: an edge has been rejected because it would create a cycle.
This allows monitoring systems to observe algorithm execution without coupling the graph implementation to a specific interface.

The persistence function uses asynchronous filesystem operations and a temporary output file.
Engineering considerations
The binary heap gives efficient minimum-edge extraction.

Iterative path compression avoids recursive DSU traversal.

The event-driven design supports future integration with monitoring, logging, and interactive graph visualizations.
11. C++17 Implementation
The C++ implementation focuses on efficient graph processing using the Standard Template Library.
Main components
Component	Responsibility
Edge	Weighted edge structure
MSTResult	Algorithm output
DisjointSet	Efficient component management
WeightedGraph	Adjacency-list graph model
priority_queue	Prim's minimum-edge candidates
sort	Kruskal edge ordering
verifyResult()	Tree structure validation

Vertices are represented by integer identifiers.

This avoids repeated string comparisons during the core graph operations.

The graph uses an adjacency list, which is suitable for sparse graphs.

The program throws exceptions for invalid vertex identifiers, self-loops, and non-finite weights.

The validation layer independently checks the structural properties of the resulting tree.
12. Java 17 Implementation
The Java implementation models MST computation as an enterprise-oriented service.
Main components
Component	Responsibility
Edge	Immutable edge record
Neighbor	Adjacency representation
MSTResult	Immutable result record
WeightedGraph	Validated graph domain object
DisjointSet	Component management
MSTService	Algorithm execution
GraphException	Domain-specific execution failure

Java records provide concise immutable data structures.

Collections such as HashMap, HashSet, and ArrayList manage graph data.

The priority queue supports Prim's algorithm, while the edge comparator ensures deterministic ordering when weights are equal.

The service returns immutable result collections.

The verification routine checks the selected edge count and cycle-free connectivity.

This separation of domain objects, algorithm services, and validation logic makes the implementation suitable for extension into larger network-management applications.
13. PostgreSQL Implementation
The PostgreSQL script models the network as a relational system.
Database relationships
Networks
   |
   +---- Vertices
   |       |
   |       +---- Edges
   |
   +---- MST Runs
   |       |
   |       +---- MST Selected Edges
   |
   +---- Cut Analysis
           |
           +---- Cut Members


Main tables
Table	Purpose
networks	Network definitions
vertices	Network nodes
edges	Weighted connections
mst_runs	Algorithm execution records
mst_selected_edges	Persisted selected edges
cut_analysis	Cut definitions
cut_members	Vertex partition membership

Composite foreign keys ensure that edge endpoints belong to the same network.

Check constraints reject self-loops and invalid edge states.

Indexes support network-specific edge retrieval and weight ordering.
Database functions
validate_network_edges() retrieves edge validation information.

calculate_kruskal_mst() performs edge selection using component labels maintained in a PostgreSQL array.

execute_kruskal() runs the algorithm and persists the selected edges and execution status.

analyze_cut() identifies the minimum-weight edge crossing a defined cut.
Transaction handling
The execution procedure is invoked inside a transaction.

This ensures that the run record, selected edges, and final status are committed together.

If execution fails, the transaction can be rolled back to prevent partially persisted results.
Database reporting
The reporting view provides:
- Network identity.
- Algorithm name.
- Execution status.
- Vertex count.
- Selected edge count.
- Component count.
- Total weight.
- Execution timestamp.
The disconnected test network demonstrates the difference between an MST and a minimum spanning forest.

The recursive validation query provides a reporting entry point for examining persisted selected-edge connectivity.

The procedural implementation is intended for educational and moderate-sized network datasets. A production implementation should use an optimized iterative DSU implementation for large graphs rather than repeatedly traversing component labels in SQL.
14. Important Edge Cases
Condition	Expected behavior
Empty graph	Empty result with no selected edges
One vertex	Valid tree with zero edges
Disconnected graph	Minimum spanning forest
Negative edge weight	Valid candidate
Zero edge weight	Valid candidate
Equal edge weights	Multiple valid MSTs may exist
Self-loop	Rejected
Unknown starting vertex	Validation error
Infinite weight	Rejected
Duplicate parallel edges	Supported; minimum useful edge is selected
Multiple connected components	Each component requires its own spanning tree

Uniqueness of an MST
An MST is guaranteed to be unique when all edge weights are distinct.

If equal edge weights exist, multiple minimum spanning trees may be possible.

The minimum total weight remains identical even when the selected edge sets differ.
15. Correctness Principles
The algorithms rely on two important graph properties.
Cycle property
For a cycle containing a uniquely maximum-weight edge, that edge cannot belong to an MST.

Removing the maximum-weight edge does not disconnect the remaining cycle because an alternative path exists.
Cut property
A minimum-weight edge crossing a cut is safe to select for constructing an MST.

Together, these properties justify the greedy selection decisions used by Kruskal and Prim.
Spanning tree verification
For a connected undirected graph, the following conditions are sufficient to establish that a selected subgraph is a spanning tree:
1. It contains all vertices.
2. It is connected.
3. It contains no cycles.
4. It contains exactly \(V-1\) edges.
Algorithm agreement on total weight provides a useful additional cross-check, but it is not a substitute for independent structural validation.
16. Practical Applications
Minimum spanning trees are useful when a system needs to connect multiple locations at minimum total connection cost.

Examples include:
- Telecommunications infrastructure planning.
- Enterprise data-center connectivity.
- Electrical distribution network planning.
- Road and transportation network design.
- Water pipeline infrastructure.
- Computer network backbone planning.
- Sensor network deployment.
- Clustering and graph-based data analysis.
An MST minimizes the sum of selected edge costs. It does not automatically minimize maximum latency, network diameter, failure risk, or traffic congestion.

Real infrastructure design may require additional constraints such as redundancy, capacity, reliability, and maximum connection distance.
17. Performance and Design Trade-offs
Design decision	Practical implication
Adjacency list	Efficient storage for sparse graphs
Edge list	Convenient for Kruskal
Binary heap	Efficient minimum candidate extraction
DSU	Efficient cycle prevention
Path compression	Reduces repeated lookup costs
Union by rank	Controls DSU tree height
Immutable results	Prevents accidental result modification
Database indexes	Improves retrieval and sorting
Transactional persistence	Prevents incomplete database records

For very large graphs, memory usage, edge sorting, duplicate edges, and database transfer overhead become important design considerations.

The choice between Prim and Kruskal should depend on graph density, available data representation, and operational requirements.
