# Mixed Pattern Recognition

## 1. Learning objective

Day 117 uses unseen-style prompts to practice choosing an algorithm before coding. The clue-matching helpers are deliberately small study aids, not automatic problem solvers. The final decision must still come from input constraints, required output, and correctness reasoning.

## 2. A repeatable analysis process

1. Rewrite the task in one sentence.
2. Record input sizes, value ranges, sortedness, and whether values may be negative.
3. Identify whether the task asks about a single item, a pair, a contiguous range, a graph, or an optimal sequence.
4. Describe a brute-force solution and estimate its cost.
5. Identify the bottleneck and choose a structure or pattern that removes it.
6. State the invariant that makes the optimized algorithm correct.
7. Test empty, minimum, duplicate, negative, disconnected, and maximum-boundary cases as relevant.

## 3. Pattern clue table

| Problem signal | Candidate pattern | Key question |
|---|---|---|
| Find a pair or complement | Hash map | Can the needed value be checked in expected O(1)? |
| Sorted input or first feasible value | Binary search | Is the predicate monotonic? |
| Longest/shortest contiguous range | Sliding window / prefix sum | Can the window move monotonically? |
| Fewest edges in an unweighted graph | BFS | Does each edge have equal cost? |
| Overlapping choices with an optimum | Dynamic programming | What does each state mean? |
| Next greater/smaller element | Monotonic stack | Can each index be pushed and popped once? |
| Many dynamic range queries | Fenwick / Segment Tree | Which updates and aggregates are required? |

## 4. Executable reference problems

The language files include representative implementations of Two Sum, lower bound, BFS distances, and minimum coin change. They intentionally span different phases of the roadmap so the learner must switch patterns rather than repeat one technique.

## 5. Run

- Python: python day_117_mixed_pattern_recognition.py
- JavaScript: node day_117_mixed_pattern_recognition.js
- C++17: g++ -std=c++17 -O2 day_117_mixed_pattern_recognition.cpp -o mixed && ./mixed
- Java 17: javac day_117_mixed_pattern_recognition.java && java Main
- PostgreSQL: psql -d your_database -f day_117_mixed_pattern_recognition.sql

## 6. Practice target

Attempt 10–15 unseen problems. Before opening the editor, write the likely data structure, algorithm, pattern, brute-force method, optimized method, and expected complexity. After coding, compare the prediction with the actual solution and record why any mismatch occurred.
