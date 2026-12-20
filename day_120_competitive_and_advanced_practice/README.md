# Competitive and Advanced Practice

## 1. Learning objective

Day 120 moves from learning individual topics to solving unfamiliar problems under contest conditions. The toolkit includes fast-input guidance, gcd, modular exponentiation, the Sieve of Eratosthenes, and Disjoint Set Union. The SQL file provides a small schema for recording contest submissions and algorithm benchmarks.

## 2. Core competitive-programming toolkit

### Greatest Common Divisor

The Euclidean algorithm repeatedly replaces (a, b) with (b, a mod b). It runs in O(log min(a, b)) time.

### Binary modular exponentiation

To compute a^e mod m, process the exponent in binary. Square the base at each step and multiply it into the result when the current exponent bit is set. Time is O(log e). Use wide intermediate multiplication to avoid overflow; the C++ example uses __int128 and Java uses BigInteger.

### Sieve of Eratosthenes

The sieve marks composite multiples starting at p². Its time complexity is O(n log log n) and its space complexity is O(n).

### Disjoint Set Union

DSU supports connectivity checks and merges with path compression and union by size. It is commonly used in Kruskal's algorithm and connectivity workloads.

## 3. Fast input and implementation discipline

- Python: read from sys.stdin.buffer for large input.
- JavaScript: read the complete input with fs.readFileSync(0, "utf8") and tokenize once.
- C++: disable iostream synchronization and untie cin for large input.
- Java: use BufferedInputStream or a custom byte-based scanner instead of Scanner for large input.

Always validate bounds, avoid unnecessary object creation in hot loops, use appropriate integer widths, and distinguish integer division from floating-point division. Do not optimize before measuring.

## 4. Timed contest routine

1. Spend the first few minutes reading every problem and noting constraints.
2. Solve the highest-confidence problem first.
3. Write a brute-force baseline when it clarifies correctness.
4. Estimate complexity against the input limits before implementation.
5. Test small, duplicate, boundary, maximum, and adversarial inputs.
6. Re-read the statement for output formatting and indexing details.
7. After the contest, classify every failure and re-solve it without looking at the editorial.

Use a mix of easy, medium, and hard questions. Track attempted, accepted, hinted, and revisited problems separately.

## 5. Performance review

Record the language, input size, elapsed time, and memory when benchmarking algorithms. Repeat measurements, use the same machine and input, and compare like with like. A single timing result is not reliable evidence of a performance improvement.

## 6. System-design basics for algorithmic services

A simple online judge or algorithm-execution service can be described as:

- Input/API layer: accepts a problem identifier, source code, and language.
- Validation layer: checks the request shape, supported language, and resource limits.
- Execution workers: compile and run in an isolated environment with CPU, memory, and time limits.
- Test-data store: holds public and private test cases.
- Result store: records verdict, runtime, memory, and logs.
- Queue/worker coordination: separates submission intake from execution capacity.
- Monitoring: tracks queue depth, worker failures, execution latency, and resource exhaustion.

Security boundaries matter: untrusted submissions must not run with unrestricted filesystem, network, or host privileges. The SQL schema in this folder records contest results and benchmark measurements; it is not an execution sandbox.

## 7. Run

- Python: python day_120_competitive_and_advanced_practice.py
- JavaScript: node day_120_competitive_and_advanced_practice.js
- C++17: g++ -std=c++17 -O2 day_120_competitive_and_advanced_practice.cpp -o contest_toolkit && ./contest_toolkit
- Java 17: javac day_120_competitive_and_advanced_practice.java && java Main
- PostgreSQL: psql -d your_database -f day_120_competitive_and_advanced_practice.sql

## 8. Post-roadmap continuation

Repeat the cycle with weak-topic revision, timed medium problems, difficult problems, contests, mock interviews, and error analysis. The roadmap ends at Day 120; skill development continues through deliberate practice.
