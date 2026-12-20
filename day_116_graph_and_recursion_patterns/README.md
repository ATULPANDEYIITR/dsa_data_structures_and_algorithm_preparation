# Graph and Recursion Patterns

## 1. Learning objective

This day practices BFS, DFS, topological sorting, and backtracking. These techniques solve different structures of problems: shortest paths in unweighted graphs, reachability/traversal, dependency ordering, and decision-space enumeration.

## 2. Breadth-First Search

BFS uses a queue and visits vertices in non-decreasing distance from the start vertex. In an unweighted graph, the first discovery of a vertex gives its shortest edge-count distance.

Time is O(V + E), and auxiliary space is O(V).

## 3. Depth-First Search

DFS explores one route deeply before returning to a branching point. The iterative implementation uses an explicit stack, avoiding call-stack depth limits. DFS is useful for reachability, connected components, cycle detection, and traversal-based classification.

Time is O(V + E), and auxiliary space is O(V).

## 4. Topological sorting

A topological order places every directed edge u -> v with u before v. Kahn's algorithm starts with all zero-indegree vertices and removes them from the remaining dependency graph. If fewer than V vertices are emitted, a directed cycle exists and no topological order is possible.

Time is O(V + E), and auxiliary space is O(V).

## 5. Backtracking subsets

For each item, choose whether to include it or exclude it. The recursion tree has 2^n leaves and each result contains up to n items. Total output space is O(n × 2^n). This exponential growth is inherent because the output itself contains 2^n subsets.

## 6. Run

- Python: python day_116_graph_and_recursion_patterns.py
- JavaScript: node day_116_graph_and_recursion_patterns.js
- C++17: g++ -std=c++17 -O2 day_116_graph_and_recursion_patterns.cpp -o graph_patterns && ./graph_patterns
- Java 17: javac day_116_graph_and_recursion_patterns.java && java Main
- PostgreSQL: psql -d your_database -f day_116_graph_and_recursion_patterns.sql

The SQL file demonstrates recursive reachability, simple-path distance enumeration, and recursive subset construction. The language implementations use BFS for shortest paths; the SQL path enumeration is a teaching query and can grow exponentially.

## 7. Practice extensions

Add connected-components counting, cycle detection in directed and undirected graphs, course scheduling, all paths from source to target, and combination generation with pruning.
