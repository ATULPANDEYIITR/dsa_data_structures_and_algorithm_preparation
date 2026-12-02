# Disjoint Set Union (DSU)

## 1. Introduction

Disjoint Set Union, also called Union-Find, is a data structure that maintains a collection of non-overlapping sets.

It efficiently determines whether two elements belong to the same set and combines two sets when necessary.

DSU is particularly useful in graph algorithms involving connectivity, cycle detection, connected components, and minimum spanning trees.

A collection of disjoint sets satisfies two properties:

- Every element belongs to exactly one set.
- No element belongs to multiple sets.

For example:

Initial collection:

{1}, {2}, {3}, {4}, {5}, {6}

After several union operations:

{1, 2, 3}, {4, 5}, {6}

The structure maintains these relationships without repeatedly traversing the complete graph.

## 2. Core Operations

### 2.1 Make Set

`MakeSet(x)` creates a new set containing only element `x`.

Initially:

- Parent of `x` is `x`.
- Size of the component is 1.
- Rank is 0.
- Number of components increases by one.

Example:

`MakeSet(10)`

Result:

`{10}`

Creating an already existing element does not create another set.

### 2.2 Find

`Find(x)` returns the representative of the set containing element `x`.

Each set is represented as a rooted tree.

The root is the representative, and every other element points directly or indirectly toward that root.

Example:

10 → 20 → 30

Here, 30 is the representative.

Finding an element repeatedly without optimization could involve traversing a long chain.

Path compression improves subsequent operations.

### 2.3 Union

`Union(a, b)` combines the sets containing `a` and `b`.

The operation:

1. Finds the representative of `a`.
2. Finds the representative of `b`.
3. Checks whether both representatives are identical.
4. If they differ, attaches one root to the other.
5. Updates component metadata.
6. Decreases the component count.

The operation returns whether a merge actually occurred.

If both elements already belong to the same set, no structural merge is necessary.

## 3. Path Compression

Path compression is an optimization applied during `Find`.

Before compression:

1 → 2 → 3 → 4 → 5

After finding element 1:

1 → 5

2 → 5

3 → 5

4 → 5

5 → 5

Every visited node points directly to the root.

This reduces the depth of the tree and makes future operations faster.

The Python implementation uses iterative path compression.

The JavaScript implementation also uses iterative traversal, while C++ uses recursive compression.

The PostgreSQL implementation updates parent references for every visited node.

## 4. Union by Rank and Union by Size

Both techniques prevent unnecessary growth in tree height.

### 4.1 Union by Rank

Rank estimates the height of a tree.

When merging two trees:

- Attach the lower-rank tree beneath the higher-rank tree.
- If both ranks are equal, choose one root and increase its rank by one.

Rank is not necessarily the actual height after path compression.

It is a structural balancing indicator.

### 4.2 Union by Size

Size represents the number of elements in a component.

When merging:

- Attach the smaller component beneath the larger component.
- Update the size of the new root.
- Remove the old root's active size entry in implementations that maintain size only at roots.

Example:

Component A: {1, 2, 3, 4}

Component B: {5, 6}

The smaller component is attached beneath the larger component.

The resulting component size is 6.

### 4.3 Comparison

| Property | Union by Rank | Union by Size |
|---|---|---|
| Balancing metric | Estimated tree height | Number of elements |
| Root selection | Higher rank | Larger component |
| Equal values | Increase rank | Either root can become parent |
| Metadata | Rank | Component size |
| Typical applications | General connectivity | Connectivity and component statistics |

Both strategies achieve nearly constant amortized operation time when combined with path compression.

## 5. Time and Space Complexity

Let:

- V represent the number of vertices.
- E represent the number of graph edges.
- α(V) represent the inverse Ackermann function.

| Operation | Complexity |
|---|---|
| Make Set | O(1) |
| Find without compression | O(height) |
| Find with compression | O(α(V)) amortized |
| Union with balancing | O(α(V)) amortized |
| Connectivity query | O(α(V)) amortized |
| Component size | O(α(V)) amortized |
| Store DSU | O(V) |

The inverse Ackermann function grows extremely slowly.

For practical graph sizes, its value is very small.

DSU is therefore suitable for processing large connectivity workloads.

## 6. Graph Applications

### 6.1 Connected Components

A connected component is a maximal set of vertices in which every pair of vertices has a connecting path.

For an undirected graph:

1. Initialize one set for every vertex.
2. Process each edge.
3. Union its two endpoints.
4. Group vertices by their representatives.

Example:

Vertices:

`1, 2, 3, 4, 5, 6, 7, 8`

Edges:

- 1–2
- 2–3
- 4–5
- 5–6
- 7–8

Result:

- Component 1: {1, 2, 3}
- Component 2: {4, 5, 6}
- Component 3: {7, 8}

Time complexity:

O(V + E α(V))

### 6.2 Cycle Detection

DSU can detect cycles in an undirected graph.

For each edge `(u, v)`:

- Find the representative of `u`.
- Find the representative of `v`.
- If both representatives are identical, the edge connects vertices already belonging to the same component.
- This indicates a cycle.
- Otherwise, perform a union.

Example:

Edges:

- 1–2
- 2–3
- 3–4
- 4–1

The final edge connects vertices already connected through another path.

Therefore, the graph contains a cycle.

This implementation assumes an undirected graph. Self-loops and parallel edges also require consideration when defining graph-cycle semantics.

### 6.3 Kruskal's Minimum Spanning Tree

A minimum spanning tree connects all vertices of a connected, weighted, undirected graph using the minimum possible total edge weight.

Kruskal's algorithm uses DSU to avoid selecting edges that create cycles.

Procedure:

1. Sort edges by ascending weight.
2. Initialize DSU with all vertices.
3. Process edges in sorted order.
4. Select an edge if its endpoints belong to different components.
5. Union the endpoints.
6. Stop after selecting V − 1 edges.

Example:

| Edge | Weight |
|---|---:|
| 1–2 | 4 |
| 1–3 | 3 |
| 2–3 | 2 |
| 2–4 | 5 |
| 3–4 | 7 |
| 3–5 | 6 |
| 4–5 | 1 |

Selected edges:

- 4–5: 1
- 2–3: 2
- 1–3: 3
- 1–2: rejected because it creates a cycle
- 2–4: 5

The resulting minimum spanning tree has total weight 11.

The general complexity is:

O(E log E + E α(V))

Edge sorting is the dominant operation.

For disconnected graphs, the same algorithm produces a minimum spanning forest rather than a spanning tree.

### 6.4 Redundant Connections

A redundant connection is an edge whose endpoints are already connected before that edge is processed.

Such edges do not reduce the number of connected components.

DSU identifies these edges efficiently and can be used in network redundancy analysis and graph validation.

## 7. Python Implementation

The Python program implements:

| Component | Implementation |
|---|---|
| Make Set | `make_set()` |
| Find | `find()` |
| Union | `union()` |
| Connectivity | `connected()` |
| Component size | `component_size()` |
| Component grouping | `groups()` |
| Connected components | `connected_components()` |
| Cycle detection | `has_cycle()` |
| Minimum spanning tree | `kruskal()` |
| Redundant connections | `redundant_connections()` |

The `DisjointSetUnion` class uses dictionaries for parent and size information.

This allows integer elements without requiring contiguous vertex identifiers.

The graph algorithms use a separate immutable `Edge` dataclass.

Input validation prevents unknown vertices from silently entering the graph.

The randomized validation section checks that successful unions decrease the component count and that all members of each reported component share the same representative.

## 8. JavaScript Implementation

The JavaScript implementation uses:

- `Map` for parent and size information.
- `Set` for graph vertices.
- `EventEmitter` for connectivity events.
- Promises for sequential asynchronous event processing.
- Assertions for automated verification.

The `Graph` class stores an adjacency list and exposes graph-level operations.

The `ConnectivityService` separates connectivity state from event reporting.

It emits:

- `vertexCreated`
- `connectionProcessed`
- `componentsMerged`

A repeated connection produces an event but does not modify the component structure.

The event sequence number provides a deterministic ordering mechanism within the service instance.

This is useful for network monitoring and event-driven connectivity applications.

The implementation is single-process and synchronous at the DSU mutation level. Event listeners should not be treated as a distributed transaction mechanism.

## 9. C++17 Implementation

The C++ program models DSU using vectors.

Its main data structures are:

| Structure | Purpose |
|---|---|
| `parent` | Parent of every vertex |
| `componentSize` | Size of each root component |
| `rankValue` | Balancing rank |
| `componentCount` | Number of disjoint components |
| `Edge` | Weighted graph connection |
| `MSTResult` | Minimum spanning forest result |

Vertices use zero-based integer indexing.

This representation provides efficient memory access and avoids the hashing overhead of associative containers.

The graph class supports:

- Connected component discovery.
- Undirected cycle detection.
- Kruskal's algorithm.
- Minimum spanning forest generation.

Input validation rejects negative graph sizes, invalid vertex identifiers, and non-finite edge weights.

## 10. Java 17 Implementation

The Java program introduces explicit domain types and service boundaries.

Its principal elements are:

| Component | Responsibility |
|---|---|
| `DisjointSetUnion` | Maintains disjoint components |
| `UnionStrategy` | Selects rank or size balancing |
| `Edge` | Immutable weighted connection |
| `MergeResult` | Represents a union decision |
| `SpanningForest` | Stores selected edges and total weight |
| `EnterpriseGraph` | Provides graph algorithms |
| `NetworkGovernanceService` | Exposes network connectivity operations |

Java records provide immutable representations for graph edges and operation results.

The DSU methods are synchronized to protect individual operations against concurrent modifications within the same object.

This synchronization does not automatically make a sequence of separate application-level operations atomic.

The graph service separates graph modeling from connectivity management.

Both union-by-rank and union-by-size are implemented and selectable through the strategy enum.

## 11. PostgreSQL Implementation

The PostgreSQL script models DSU as relational data.

### 11.1 Relational structure

| Table | Responsibility |
|---|---|
| `graph` | Stores graph definitions |
| `vertex` | Stores graph vertices |
| `dsu_node` | Stores parent references, rank, and size |
| `graph_edge` | Stores graph connections and weights |

The composite keys ensure that vertex identifiers are scoped to their graph.

Foreign keys prevent DSU nodes and graph edges from referencing nonexistent vertices.

Check constraints enforce positive component sizes, non-negative ranks, and valid edge weights.

### 11.2 Database functions

| Function | Responsibility |
|---|---|
| `make_set()` | Creates a singleton component |
| `find_set()` | Finds the representative and compresses paths |
| `union_set()` | Merges components using size |
| `are_connected()` | Checks connectivity |
| `get_component_size()` | Retrieves component size |
| `get_component_count()` | Counts root representatives |

The `process_graph_edges()` procedure processes the stored edges and updates the DSU structure.

### 11.3 Transaction handling

The union operation uses a transaction-level advisory lock associated with the graph identifier.

This serializes DSU mutations for the same graph while allowing different graphs to be processed independently.

Database transactions provide rollback if an operation fails.

The advisory lock requires all writers to follow the same locking convention. Direct modifications to `dsu_node` that bypass the functions can violate DSU invariants.

For high-volume graph workloads, bulk processing and carefully controlled locking are important.

### 11.4 Database reporting

The script includes queries for:

- Graph and vertex retrieval.
- Parent relationships.
- Component membership.
- Connectivity evaluation.
- Component-size reporting.
- Component counts.
- Edge retrieval.
- Parent-reference validation.

The component membership view exposes the stored parent reference. It does not automatically calculate a compressed root for every row.

A call to `find_set()` resolves the actual representative.

## 12. Important Distinctions

### DSU versus DFS and BFS

| Property | DSU | DFS/BFS |
|---|---|---|
| Primary purpose | Maintain connectivity across unions | Traverse graph structure |
| Graph traversal | Not required | Required |
| Component discovery | Efficient after processing edges | Direct traversal |
| Shortest paths | Not supported | BFS supports unweighted shortest paths |
| Path reconstruction | Not supported | Possible with parent tracking |
| Dynamic edge additions | Efficient | May require repeated traversal |

DSU is especially useful when connectivity changes through edge additions.

It does not directly support arbitrary edge deletion.

### DSU versus Adjacency Lists

An adjacency list stores actual neighboring vertices.

DSU stores component relationships.

An adjacency list can answer questions about graph structure, while DSU primarily answers whether vertices belong to the same connected component.

They solve different problems and can be used together.

## 13. Practical Limitations and Failure Conditions

### Unknown vertices

A `Find` operation on an unregistered element must fail rather than silently create a new component.

### Repeated union operations

A union between elements in the same component returns false and does not decrease the component count.

### Self-loops

An undirected self-loop immediately creates a cycle under the usual graph definition.

### Parallel edges

Two parallel undirected edges create a cycle of length two in a multigraph. Applications that assume simple graphs may handle parallel edges differently.

### Disconnected graphs

Kruskal's algorithm returns a forest if the graph is disconnected.

A minimum spanning tree exists only when the graph is connected.

### Edge deletion

Standard DSU does not efficiently support splitting an existing component after deleting an arbitrary edge.

Dynamic connectivity with deletions requires more advanced techniques.

### Concurrency

Concurrent union operations can corrupt parent relationships if shared state is modified without synchronization.

The implementations use different approaches:

- Python and C++ assume sequential mutation.
- Java synchronizes individual DSU operations.
- JavaScript uses sequential event processing.
- PostgreSQL serializes mutations through graph-specific transaction advisory locks.

## 14. Security and Production Considerations

Production DSU systems should enforce:

- Valid vertex identifiers.
- Valid graph ownership.
- Referential integrity.
- Finite edge weights.
- Controlled database permissions.
- Transaction boundaries.
- Consistent locking rules.
- Protection against malformed parent references.
- Monitoring of component counts and processing failures.

Database applications should expose controlled functions rather than granting unrestricted direct updates to parent relationships.

For large graphs, memory usage, edge sorting, database write amplification, and transaction contention should be measured.

DSU is optimized for connectivity maintenance, not complete graph analytics.

## 15. Execution

| Implementation | Execution |
|---|---|
| Python | `python disjoint_set_union.py` |
| JavaScript | `node disjoint_set_union.js` |
| C++17 | `g++ -std=c++17 -O2 main.cpp -o dsu` followed by `./dsu` |
| Java 17 | `javac Main.java` followed by `java Main` |
| PostgreSQL | Execute the SQL script using `psql` against a PostgreSQL database |

The Python and JavaScript programs use standard-library functionality.

The C++17 program requires no external libraries.

The Java program requires Java 17 or later.

The SQL implementation uses PostgreSQL-specific features, including PL/pgSQL, advisory transaction locks, identity columns, and composite foreign keys.

## 16. Learning Outcomes

The implementations demonstrate the complete relationship between DSU operations and graph algorithms:

- Set initialization establishes independent components.
- Find identifies component representatives.
- Path compression reduces tree depth.
- Union by rank and size controls tree growth.
- Connected component analysis groups related vertices.
- Cycle detection identifies redundant connectivity.
- Kruskal's algorithm constructs minimum spanning forests.
- Database constraints maintain relational integrity.
- Transaction management protects persistent connectivity updates.

The central principle is that DSU maintains component membership efficiently without repeatedly traversing the underlying graph.
