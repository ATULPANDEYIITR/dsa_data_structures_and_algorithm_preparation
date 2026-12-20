# Advanced Data Structure Review

## 1. Learning objective

Day 113 connects advanced structures with arrays, graph connectivity, and sorting. The implementations combine Disjoint Set Union (DSU) with coordinate compression and a Fenwick Tree for inversion counting.

## 2. Disjoint Set Union

DSU maintains a partition of vertices into disjoint components. Find returns a component representative; Union merges two components. Path compression shortens future find paths, while union by size prevents unnecessarily deep trees.

With both optimizations, operations have near-constant amortized cost, commonly written O(alpha(n)). DSU is useful for incremental undirected connectivity and Kruskal's minimum spanning tree algorithm. It does not return actual paths or traversal order, so BFS/DFS remain appropriate for those tasks.

## 3. Coordinate compression and inversion count

Coordinate compression maps distinct input values to consecutive ranks while preserving order. A Fenwick Tree can then store frequencies even when values are negative, huge, or widely spaced.

An inversion is a pair i < j where a[i] > a[j]. When scanning from left to right, the number of earlier values greater than the current value is seen_count - prefix_frequency(current_rank). The prefix includes equal values, so duplicates are not counted as inversions.

## 4. Complexity

| Operation | Time | Space |
|---|---:|---:|
| DSU initialization | O(n) | O(n) |
| DSU operations | Amortized O(alpha(n)) | O(n) |
| Coordinate compression | O(n log n) | O(n) |
| Fenwick inversion count | O(n log n) | O(n) |
| SQL pair-count baseline | O(n²) | Plan-dependent |

The SQL file intentionally provides a small-input correctness baseline. It is useful to validate the optimized implementations, not to replace them for large inputs.

## 5. Run

- Python: python day_113_advanced_structure_review.py
- JavaScript: node day_113_advanced_structure_review.js
- C++17: g++ -std=c++17 -O2 day_113_advanced_structure_review.cpp -o review && ./review
- Java 17: javac day_113_advanced_structure_review.java && java Main
- PostgreSQL: psql -d your_database -f day_113_advanced_structure_review.sql

## 6. Select a structure from the query

- Dynamic connectivity: DSU.
- Prefix frequencies or sums with point changes: Fenwick Tree.
- Dynamic range aggregates: Segment Tree.
- Static idempotent range query: Sparse Table.
- Many string-prefix queries: Trie.
- Ordered lookup in a sorted collection: binary search.

## 7. Practice extensions

Use DSU inside Kruskal's algorithm, count smaller elements to the right, and compare a direct scan, Fenwick Tree, and Segment Tree for a range-query workload.
