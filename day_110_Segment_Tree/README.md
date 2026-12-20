# Segment Tree

## 1. Learning objective

A Segment Tree stores an aggregate for each interval of an array. It is useful when a program must answer range queries while values are updated. This implementation supports range sums and point assignment.

## 2. Representation

A node represents an interval [left, right]. A non-leaf interval is divided at mid = floor((left + right) / 2). The left child represents [left, mid], the right child represents [mid + 1, right], and the parent stores the sum of both children.

A query combines fully covered nodes and ignores disjoint intervals. An update changes one leaf and recomputes all aggregates on the path to the root.

## 3. Complexity

| Operation | Time | Extra space |
|---|---:|---:|
| Build | O(n) | O(n) |
| Range sum | O(log n) | O(log n) recursion stack |
| Point update | O(log n) | O(log n) recursion stack |

Sum can be replaced with min, max, gcd, or another associative aggregate. The neutral value must match the aggregate: zero for sum, positive infinity for minimum, and negative infinity for maximum.

## 4. Correctness checks

Queries use zero-based inclusive indices in Python, JavaScript, C++, and Java. The SQL version uses one-based array indices. Empty arrays can be created but cannot be queried or updated. Invalid bounds are rejected.

## 5. Run

- Python: python day_110_Segment_Tree.py
- JavaScript: node day_110_Segment_Tree.js
- C++17: g++ -std=c++17 -O2 day_110_Segment_Tree.cpp -o segment_tree && ./segment_tree
- Java 17: javac day_110_Segment_Tree.java && java Main
- PostgreSQL: psql -d your_database -f day_110_Segment_Tree.sql

The SQL file stores the segment tree in a BIGINT array and demonstrates build, query, and update functions.

## 6. Practice extensions

Implement range minimum and maximum queries, then study lazy propagation for range updates. Compare the Segment Tree with a Fenwick Tree when only prefix or range sums are required.
