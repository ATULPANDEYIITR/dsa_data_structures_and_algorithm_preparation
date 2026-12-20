# Fenwick Tree (Binary Indexed Tree)

## 1. Learning objective

A Fenwick Tree maintains prefix aggregates while supporting point updates. It is smaller and simpler than a Segment Tree when the required operation is a sum over a prefix or range.

## 2. Low-bit operation

For a positive index i, lowbit(i) = i & -i isolates the least significant set bit. Each Fenwick entry stores a block whose size is lowbit(i). Adding lowbit(i) visits every block affected by an update. Subtracting lowbit(i) walks through blocks that contribute to a prefix sum.

All public positions here are 1-based. Prefix sum at index zero is zero.

## 3. Operations and complexity

| Operation | Time |
|---|---:|
| Build by repeated updates | O(n log n) |
| Point addition | O(log n) |
| Prefix sum | O(log n) |
| Inclusive range sum | O(log n) |

Range sum [l, r] = prefixSum(r) - prefixSum(l - 1).

## 4. Fenwick Tree versus Segment Tree

Fenwick is an excellent fit for point additions and prefix sums. A Segment Tree is more flexible for range minimum/maximum, arbitrary associative aggregates, and lazy range updates. For point assignment with a Fenwick Tree, store the old value and add the difference between the new and old values.

## 5. Run

- Python: python day_111_Fenwick_Tree.py
- JavaScript: node day_111_Fenwick_Tree.js
- C++17: g++ -std=c++17 -O2 day_111_Fenwick_Tree.cpp -o fenwick && ./fenwick
- Java 17: javac day_111_Fenwick_Tree.java && java Main
- PostgreSQL: psql -d your_database -f day_111_Fenwick_Tree.sql

The SQL version uses PostgreSQL bitwise AND and BIGINT arrays to implement build, update, prefix sum, and range sum.

## 6. Practice extensions

Implement prefix XOR, count inversions with coordinate compression, and find the first position whose prefix sum reaches a target when all values are non-negative.
