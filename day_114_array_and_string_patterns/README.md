# Array and String Patterns

## 1. Learning objective

The target is to recognize the pattern from the shape of the problem instead of being told which technique to use. This folder implements a hash-based pair search, a variable-size string window, and a variable-size positive-array window.

## 2. Pattern A: hashing for pair lookup

Two Sum asks for two values whose sum equals a target. For each value x, look for target-x among values already seen. Store the earlier value's index in a hash map.

Expected time is O(n), with O(n) extra space. Checking before inserting also prevents an element from being paired with itself.

## 3. Pattern B: longest substring without repetition

Maintain a window [left, right] with no duplicate character. A map records the most recent index for each character. If a repeated character is still inside the window, move left just beyond its previous position.

Each character is processed once, so time is O(n). The map uses O(min(n, alphabet_size)) space.

## 4. Pattern C: minimum subarray length

For strictly positive array values, expand the right edge and shrink the left edge while the sum meets the target. Positivity matters: removing a value always decreases the sum, and adding one always increases it. This monotonic behavior is what makes the two-pointer window valid.

Time is O(n) and extra space is O(1). This technique does not directly apply to arbitrary negative values; consider prefix sums plus a monotonic deque for that variant.

## 5. Run

- Python: python day_114_array_and_string_patterns.py
- JavaScript: node day_114_array_and_string_patterns.js
- C++17: g++ -std=c++17 -O2 day_114_array_and_string_patterns.cpp -o patterns && ./patterns
- Java 17: javac day_114_array_and_string_patterns.java && java Main
- PostgreSQL: psql -d your_database -f day_114_array_and_string_patterns.sql

The SQL file uses set-based examples. Its self-join and prefix-window demonstrations prioritize readability; their execution costs differ from the linear in-memory algorithms.

## 6. Pattern recognition prompts

- Pair or complement among many values: consider hashing.
- Contiguous range with a fixed length: consider a fixed sliding window.
- Longest/shortest valid contiguous range with positive values: consider a variable sliding window.
- Range-sum queries: consider prefix sums.
- Sorted array with inward-moving ends: consider two pointers.

## 7. Practice extensions

Solve longest repeating-character replacement, subarray sum equals K, product of array except self, and minimum window substring. For each, state why the window can move in one direction or why a different data structure is needed.
