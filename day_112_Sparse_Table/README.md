# Sparse Table

## 1. Learning objective

A Sparse Table answers range queries on an array that does not change after preprocessing. This day implements range minimum query (RMQ). Because minimum is idempotent, min(x, x) = x, two possibly overlapping blocks can be combined without changing the answer.

## 2. Preprocessing

Level 0 stores the original values. Level k stores the minimum for every interval of length 2^k. Each level is constructed from two adjacent half-length intervals in the previous level.

A logarithm lookup table stores floor(log2(length)) for each possible query length.

## 3. Constant-time query

For inclusive range [L, R], choose k = floor(log2(R-L+1)). Read two intervals of length 2^k: one beginning at L and one ending at R. They cover the query and may overlap. The repeated overlap is harmless for minimum.

## 4. Complexity and limitations

| Stage | Time | Space |
|---|---:|---:|
| Build | O(n log n) | O(n log n) |
| One RMQ | O(1) | O(1) |

The structure is static. It is not suitable for frequent point updates. Rebuild after changes or use a Segment Tree. Sum cannot use the same overlapping-block trick because adding the overlap twice changes the result.

## 5. Run

- Python: python day_112_Sparse_Table.py
- JavaScript: node day_112_Sparse_Table.js
- C++17: g++ -std=c++17 -O2 day_112_Sparse_Table.cpp -o sparse && ./sparse
- Java 17: javac day_112_Sparse_Table.java && java Main
- PostgreSQL: psql -d your_database -f day_112_Sparse_Table.sql

The SQL function returns a two-dimensional BIGINT array. SQL endpoints are 1-based; application language endpoints are zero-based.

## 6. Practice extensions

Add range maximum, greatest common divisor, and bitwise AND queries. For every operation, state whether it is idempotent and whether overlapping blocks are safe.
