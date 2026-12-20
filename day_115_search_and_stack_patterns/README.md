# Search and Stack Patterns

## 1. Learning objective

This day combines binary search, binary search on an answer, monotonic stacks, and frequency ranking. The important skill is selecting the invariant that makes a search space or stack operation safe.

## 2. Lower bound

Lower bound returns the first index whose value is greater than or equal to a target in a sorted array. Use a half-open search interval [left, right). When the midpoint is too small, discard it and everything before it. Otherwise retain the midpoint as a possible answer.

Time is O(log n), with O(1) extra space.

## 3. Binary search on the answer

The processing-rate example asks for the smallest integer rate that completes all piles within a time limit. A rate is feasible when the sum of ceiling(pile/rate) values does not exceed the time budget.

Feasibility is monotonic: once a rate works, every larger rate also works. Binary search finds the first feasible rate. Time is O(n log M), where M is the largest pile.

## 4. Monotonic stack

For each value, find the first strictly greater value to its right. Keep indices whose values are decreasing from bottom to top. When a larger value arrives, it resolves smaller values at the top. Each index is pushed and popped at most once, so time is O(n).

## 5. Top-K frequency

Count occurrences, then order by frequency descending. A deterministic secondary key makes ties reproducible. The sample sorts all distinct values; a heap is preferable when K is much smaller than the number of distinct values.

## 6. Run

- Python: python day_115_search_and_stack_patterns.py
- JavaScript: node day_115_search_and_stack_patterns.js
- C++17: g++ -std=c++17 -O2 day_115_search_and_stack_patterns.cpp -o search_stack && ./search_stack
- Java 17: javac day_115_search_and_stack_patterns.java && java Main
- PostgreSQL: psql -d your_database -f day_115_search_and_stack_patterns.sql

## 7. Pattern clues

- First/last feasible index in sorted data: binary search.
- Minimize a value with a monotonic yes/no feasibility test: binary search on answer.
- First greater/smaller element: monotonic stack.
- Keep the best K values: heap or frequency bucket.
- Repeated range maximum/minimum on a changing array: consider a Segment Tree, not a one-pass stack.
