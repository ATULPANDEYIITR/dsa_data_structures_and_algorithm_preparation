# Advanced Graph Assessment

## 1. Problem Domain

Advanced graph assessment examines weighted and unweighted graph structures to solve optimization, connectivity, and routing problems.

A graph is represented as:

\[
G=(V,E)
\]

Where:

- \(V\) is the set of vertices.
- \(E\) is the set of edges connecting vertices.
- \(w(u,v)\) is the weight associated with an edge.
- A directed graph has edges with specified directions.
- An undirected graph has bidirectional connectivity.

Graph algorithms are used in transportation networks, telecommunications, infrastructure planning, dependency analysis, logistics, network security, and distributed systems.

The implementations use weighted networks containing connected and disconnected components, positive and negative weights, alternative routes, and optimization requirements.

## 2. Shortest Path Algorithms

A shortest-path problem determines the minimum total edge weight required to travel from a source vertex to a destination vertex.

For a path \(P\):

\[
W(P)=\sum_{(u,v)\in P}w(u,v)
\]

The objective is:

\[
\min_{P:s\rightarrow t}W(P)
\]

The shortest path is not necessarily the path containing the fewest edges. A path with more edges can have a smaller total weight.

### Dijkstra's Algorithm

Dijkstra's algorithm computes single-source shortest paths when every edge weight is nonnegative.

The algorithm maintains:

- A distance value for each vertex.
- A predecessor for reconstructing paths.
- A priority queue containing candidate vertices.
- A relaxation operation that improves known distances.

For an edge from \(u\) to \(v\):

\[
d(v)=\min(d(v),d(u)+w(u,v))
\]

A vertex with the smallest tentative distance is processed first.

**Implementation decisions**

- Python uses `heapq`.
- JavaScript uses a custom binary min-heap.
- C++ uses `std::priority_queue`.
- Java uses `PriorityQueue`.
- PostgreSQL uses a temporary state table and repeatedly selects the smallest unvisited distance.

The heap-based implementations have the approximate complexity:

\[
O((V+E)\log V)
\]

Space complexity is:

\[
O(V+E)
\]

**Important restriction**

Dijkstra's algorithm cannot correctly handle arbitrary negative edge weights. Its greedy selection depends on the assumption that extending a path cannot reduce its total weight.

The implementations explicitly reject negative weights rather than silently returning potentially incorrect results.

### Bellman-Ford Algorithm

Bellman-Ford calculates single-source shortest paths when negative edge weights are present.

It repeatedly relaxes every edge.

For a graph containing \(V\) vertices, at most \(V-1\) complete relaxation passes are necessary when no reachable negative cycle exists.

The algorithm then performs another pass to detect a possible improvement.

If a reachable edge can still be relaxed, a reachable negative-weight cycle exists.

**Complexity**

| Measurement | Complexity |
|---|---|
| Time | \(O(VE)\) |
| Space | \(O(V+E)\) |

Bellman-Ford is appropriate for:

- Networks containing negative costs.
- Currency-conversion models.
- Directed dependency networks with signed weights.
- Detecting negative cycles.
- Situations where Dijkstra's weight restriction cannot be satisfied.

An unreachable negative cycle does not affect shortest paths from the selected source.

A reachable negative cycle means that a finite shortest distance cannot be established for vertices reachable from that cycle.

### Floyd-Warshall Algorithm

Floyd-Warshall calculates shortest paths between every pair of vertices.

It uses dynamic programming.

For each intermediate vertex \(k\):

\[
D[i][j]=\min(D[i][j],D[i][k]+D[k][j])
\]

The algorithm considers whether a route through an intermediate vertex improves the currently known distance.

**Complexity**

| Measurement | Complexity |
|---|---|
| Time | \(O(V^3)\) |
| Space | \(O(V^2)\) |

It supports negative edges but detects negative cycles through negative diagonal values.

Floyd-Warshall is useful for relatively small or dense graphs when many source-destination queries must be answered.

It is less suitable for very large sparse graphs because its time and memory requirements grow rapidly.

## 3. Minimum Spanning Tree

A minimum spanning tree connects every vertex in a connected, undirected, weighted graph while minimizing the total selected edge weight.

A spanning tree must satisfy:

- Every vertex is connected.
- No cycle exists.
- Exactly \(V-1\) edges are selected.
- The graph is connected.

The optimization objective is:

\[
MST=\min\sum_{e\in T}w(e)
\]

For a disconnected graph, a single spanning tree is impossible. The corresponding optimization problem produces a minimum spanning forest, containing one minimum spanning tree for each connected component.

Negative edge weights are valid in minimum spanning tree algorithms.

### Kruskal's Algorithm

Kruskal's algorithm constructs a minimum spanning forest by considering edges in ascending weight order.

Its workflow is:

1. Sort all edges by weight.
2. Initialize each vertex as an independent component.
3. Consider the next minimum-weight edge.
4. Check whether its endpoints belong to different components.
5. Select the edge when it joins different components.
6. Merge those components.
7. Continue until no additional edge can be selected.

The implementation uses Disjoint Set Union to detect cycles efficiently.

**Complexity**

\[
O(E\log E)
\]

Sorting dominates the execution cost. DSU operations have nearly constant amortized complexity.

Kruskal is particularly effective for sparse graphs.

### Prim's Algorithm

Prim's algorithm grows a spanning tree from an initial vertex.

It maintains a collection of visited vertices and repeatedly selects the lowest-weight edge connecting the visited region to an unvisited vertex.

A priority queue makes the edge-selection process efficient.

The implementations also process disconnected components, producing a minimum spanning forest rather than incorrectly reporting that all vertices are connected.

With a binary heap and adjacency lists, the approximate complexity is:

\[
O(E\log V)
\]

### Kruskal Versus Prim

| Criterion | Kruskal | Prim |
|---|---|---|
| Main strategy | Edge selection | Vertex expansion |
| Primary structure | DSU | Priority queue |
| Edge ordering | Globally sorted | Locally selected |
| Cycle detection | DSU | Visited vertices |
| Negative weights | Supported | Supported |
| Disconnected graph | Minimum spanning forest | Minimum spanning forest |
| Typical application | Sparse networks | Connected network expansion |

Both algorithms calculate minimum spanning trees, but their internal strategies are different.

## 4. Disjoint Set Union

Disjoint Set Union, also called Union-Find, maintains a collection of non-overlapping sets.

It provides two fundamental operations.

### Find

`find(x)` identifies the representative of the set containing vertex \(x\).

### Union

`union(a, b)` combines the sets containing vertices \(a\) and \(b\).

The operation returns false when both vertices already belong to the same component.

This property makes DSU useful for detecting whether an edge would create a cycle.

### Optimization techniques

**Path compression**

During a find operation, intermediate vertices are connected directly to their representative.

**Union by size**

The smaller component is attached to the larger component.

Together, these optimizations produce an amortized complexity close to:

\[
O(\alpha(V))
\]

Here, \(\alpha\) represents the inverse Ackermann function, which grows extremely slowly.

DSU is especially important in Kruskal's algorithm, dynamic connectivity, and component-merging problems.

## 5. Connected Components

A connected component is a maximal group of vertices in which every vertex can be reached from every other vertex.

For an undirected graph, Breadth-First Search or Depth-First Search can identify components.

The implementations use BFS with a queue.

The procedure:

1. Select an unvisited vertex.
2. Start a traversal.
3. Visit every reachable vertex.
4. Record the vertices in the current component.
5. Repeat for remaining unvisited vertices.

Complexity:

\[
O(V+E)
\]

An isolated vertex forms a component containing only itself.

### Strongly Connected Components

Directed graphs require a different definition.

A strongly connected component is a maximal set of vertices in which every vertex can reach every other vertex following edge directions.

The implementations use Kosaraju's algorithm:

1. Perform DFS on the original graph.
2. Record vertices by finishing order.
3. Reverse every edge.
4. Process vertices in reverse finishing order.
5. Collect reachable vertices in each traversal.

Complexity:

\[
O(V+E)
\]

Connected components and strongly connected components are not interchangeable.

## 6. Graph Optimization

Graph optimization identifies the most suitable solution under defined constraints.

The implementations demonstrate several distinct optimization objectives.

| Problem | Objective | Algorithm |
|---|---|---|
| Shortest route | Minimize path weight | Dijkstra |
| Negative-weight routing | Minimize path weight with signed edges | Bellman-Ford |
| All-pairs routing | Minimize every source-destination distance | Floyd-Warshall |
| Network construction | Minimize total connection cost | Kruskal |
| Network expansion | Minimize selected connection cost | Prim |
| Connectivity | Identify reachable groups | BFS |
| Directed connectivity | Identify mutually reachable groups | Kosaraju |
| Cycle prevention | Avoid merging an existing component | DSU |

### Minimum Versus Maximum Spanning Tree

A minimum spanning tree minimizes total selected edge weight.

A maximum spanning tree maximizes it:

\[
MAXST=\max\sum_{e\in T}w(e)
\]

Maximum spanning trees can be calculated by processing edges in descending weight order using DSU.

A useful transformation is negating every edge weight and applying a minimum spanning tree algorithm.

The JavaScript implementation demonstrates this transformation.

### Graph Modeling Decisions

The examples use adjacency lists because they are efficient for sparse networks.

An adjacency matrix requires:

\[
O(V^2)
\]

memory.

An adjacency list requires:

\[
O(V+E)
\]

memory.

For large sparse networks, adjacency lists generally provide better memory utilization.

## 7. Implementation Architecture

### Python

The Python implementation uses:

- `dataclass` for immutable edge records.
- `Enum` for algorithm identification.
- Dictionaries for distances and predecessors.
- Sets for vertex collections.
- `heapq` for priority queues.
- `deque` for graph traversal.
- Custom exceptions for invalid graph operations.
- `unittest` for automated validation.

It includes Dijkstra, Bellman-Ford, Floyd-Warshall, Kruskal, Prim, DSU, connected components, and strongly connected components.

### JavaScript

The JavaScript implementation emphasizes event-driven graph assessment.

Its architecture includes:

- A graph class using `Map` and `Set`.
- A custom binary min-heap.
- A DSU implementation using iterative path compression.
- Algorithm evaluation through an event-emitting service.
- Asynchronous assessment through Promises.
- Revision tracking to invalidate outdated assessment results.
- Structured success and failure reports.

The event-driven design separates algorithm execution from reporting.

Graph modifications increment the graph revision. Previously recorded results are cleared when a later assessment detects a different revision.

### C++17

The C++ implementation emphasizes efficient data structures and explicit graph domain modeling.

It uses:

- `unordered_map` for graph state.
- `unordered_set` for vertices.
- STL vectors for edge collections.
- `priority_queue` for shortest-path and MST processing.
- Structured result types.
- Lambda expressions for traversal.
- Exceptions for invalid operations and negative cycles.

The implementation demonstrates how standard-library containers support efficient graph processing without third-party dependencies.

### Java 17

The Java implementation uses an enterprise-oriented service structure.

Its principal types include:

- `Graph`
- `Edge`
- `DisjointSet`
- `ShortestPaths`
- `PathResult`
- `MSTResult`
- `GraphAssessmentService`

Java records provide immutable result objects.

Collections represent graph relationships and algorithm state.

The assessment service records successful computations and execution failures separately.

Immutable result maps reduce accidental modification after computation.

### PostgreSQL

The database implementation models graphs relationally.

The principal tables are:

| Table | Responsibility |
|---|---|
| `graphs` | Graph metadata and graph type |
| `graph_vertices` | Vertex identities and labels |
| `graph_edges` | Weighted relationships |
| `graph_algorithm_runs` | Execution history and assessment results |

Composite foreign keys ensure that edge endpoints belong to the graph containing the edge.

Check constraints reject self-loops and invalid graph types.

Indexes support graph-specific edge retrieval and weight-based operations.

Database functions implement:

- `graph_dijkstra`
- `graph_bellman_ford`
- `graph_kruskal`
- `graph_connected_components`

Temporary tables maintain algorithm state without permanently storing intermediate calculations.

The reporting views aggregate graph characteristics and edge statistics.

The audit table records algorithm execution metadata and structured JSON results.

## 8. Realistic Assessment Workflow

The implementations use two principal graph scenarios.

### Transport Network

The undirected transport graph represents stations connected by weighted routes.

Vertices 1 through 6 form one connected component, while vertices 7 and 8 form another.

The negative edge between vertices 7 and 8 demonstrates an important distinction:

- Dijkstra cannot operate on the complete graph because it contains a negative edge.
- Bellman-Ford can process the negative edge.
- Kruskal can select negative-weight edges.
- Prim can select negative-weight edges.
- Connected-component analysis remains independent of edge weights.

The graph therefore produces a minimum spanning forest rather than one spanning tree.

### Directed Routing Network

The directed routing scenario contains a negative edge but no reachable negative cycle.

Bellman-Ford calculates the shortest paths correctly.

Dijkstra rejects the graph because its weight restriction is violated.

Floyd-Warshall calculates all-pairs distances.

This scenario demonstrates why algorithm selection must depend on graph properties rather than simply choosing the most familiar shortest-path algorithm.

## 9. Validation and Failure Conditions

The implementations address the following conditions:

| Condition | Expected behavior |
|---|---|
| Unknown source vertex | Reject the request |
| Unknown destination vertex | Reject the request |
| Non-finite weight | Reject the edge |
| Negative edge with Dijkstra | Reject the operation |
| Negative edge with Bellman-Ford | Process normally |
| Reachable negative cycle | Raise an error |
| Unreachable destination | Return infinity or an empty path |
| Disconnected undirected graph | Return multiple components |
| Disconnected MST input | Return a minimum spanning forest |
| Directed graph passed to Kruskal | Reject the operation |
| Directed graph passed to Prim | Reject the operation |
| Existing DSU connection | Do not merge again |

A negative cycle should not be confused with an ordinary graph cycle.

A cycle can have positive, zero, or negative total weight.

Only a negative-weight cycle creates the shortest-path problem addressed by Bellman-Ford and Floyd-Warshall.

## 10. Complexity Comparison

Let \(V\) represent the number of vertices and \(E\) the number of edges.

| Algorithm | Time complexity | Space complexity |
|---|---|---|
| Dijkstra with binary heap | \(O((V+E)\log V)\) | \(O(V+E)\) |
| Bellman-Ford | \(O(VE)\) | \(O(V+E)\) |
| Floyd-Warshall | \(O(V^3)\) | \(O(V^2)\) |
| Kruskal | \(O(E\log E)\) | \(O(V+E)\) |
| Prim with binary heap | \(O(E\log V)\) | \(O(V+E)\) |
| DSU operations | \(O(\alpha(V))\) amortized | \(O(V)\) |
| BFS components | \(O(V+E)\) | \(O(V)\) |
| Kosaraju | \(O(V+E)\) | \(O(V+E)\) |

These bounds assume adjacency-list representations for the traversal and heap-based implementations.

The PostgreSQL functions use relational operations and temporary tables, so their practical performance also depends on indexing, query planning, database size, and transaction overhead.

## 11. Practical Limitations

The implementations demonstrate core algorithms rather than a complete industrial graph-processing platform.

Important limitations include:

- Floating-point arithmetic can introduce precision differences.
- Extremely large weights can exceed numeric representation limits in some languages.
- Recursive DFS can encounter call-stack limits on very deep graphs.
- Floyd-Warshall becomes expensive for large graphs.
- Bellman-Ford is slower than Dijkstra on graphs with nonnegative weights.
- The SQL implementation uses repeated database operations rather than a specialized in-memory graph engine.
- Concurrent graph modification requires additional transaction and consistency controls in production environments.
- Parallel graph processing requires additional synchronization and workload partitioning.

For production systems, graph data should also have explicit size limits, execution time limits, authorization controls, input validation, and resource monitoring.

The central algorithm-selection principle is to identify graph direction, weight constraints, connectivity, and optimization objectives before selecting an algorithm.
