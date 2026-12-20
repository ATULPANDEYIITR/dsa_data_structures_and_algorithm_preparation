# Topic-Based Interview Practice

## 1. Learning objective

Build a repeatable interview set across all major roadmap topics. The set below contains 46 questions and follows the exact topic distribution in the roadmap. The objective is to explain the reasoning, not merely recite a memorized implementation.

## 2. Question bank

### Arrays — 5 questions
1. Two Sum
2. Maximum Subarray
3. Product of Array Except Self
4. Search in Rotated Sorted Array
5. Subarray Sum Equals K

### Strings — 5 questions
1. Valid Anagram
2. Longest Substring Without Repeating Characters
3. Group Anagrams
4. Minimum Window Substring
5. Longest Palindromic Substring

### Linked Lists — 4 questions
1. Reverse Linked List
2. Linked List Cycle
3. Merge Two Sorted Lists
4. Remove Nth Node From End

### Stack and Queue — 4 questions
1. Valid Parentheses
2. Min Stack
3. Daily Temperatures
4. Sliding Window Maximum

### Hashing — 4 questions
1. LRU Cache
2. Top K Frequent Elements
3. Longest Consecutive Sequence
4. First Unique Character

### Trees — 5 questions
1. Maximum Depth of Binary Tree
2. Binary Tree Level Order Traversal
3. Diameter of Binary Tree
4. Lowest Common Ancestor
5. Serialize and Deserialize Binary Tree

### Binary Search Trees — 3 questions
1. Validate Binary Search Tree
2. Kth Smallest Element in a BST
3. Delete Node in a BST

### Heap — 3 questions
1. Kth Largest Element
2. Merge K Sorted Lists
3. Find Median from Data Stream

### Graphs — 5 questions
1. Number of Islands
2. Clone Graph
3. Course Schedule
4. Network Delay Time
5. Redundant Connection

### Greedy — 3 questions
1. Maximum Number of Non-overlapping Intervals
2. Jump Game
3. Gas Station

### Dynamic Programming — 5 questions
1. Climbing Stairs
2. House Robber
3. Coin Change
4. Longest Common Subsequence
5. Edit Distance

## 3. Seven-part explanation method

For every question, speak through the following sequence:

1. Restate the problem and clarify assumptions.
2. Give a brute-force solution first.
3. Identify the bottleneck and the optimized pattern.
4. Explain the data structure and algorithm invariant.
5. Walk through one example.
6. State time and space complexity, including auxiliary space.
7. Discuss edge cases and test strategy.

## 4. Scoring rubric

Score each dimension from 0 to 4:

| Dimension | What is evaluated |
|---|---|
| Problem understanding | Correct interpretation and constraints |
| Approach | Brute force and optimization choices |
| Correctness | Invariant and logical completeness |
| Complexity | Accurate time and space analysis |
| Edge cases | Empty, boundary, duplicate, and invalid inputs |
| Communication | Clear explanation and code walkthrough |

Maximum score is 24. Use 18/24 as a practice target, not as a hiring prediction. Record one specific improvement after every question.

## 5. Run

- Python: python day_118_topic_based_interview_practice.py
- JavaScript: node day_118_topic_based_interview_practice.js
- C++17: g++ -std=c++17 -O2 day_118_topic_based_interview_practice.cpp -o interview_bank && ./interview_bank
- Java 17: javac day_118_topic_based_interview_practice.java && java Main
- PostgreSQL: psql -d your_database -f day_118_topic_based_interview_practice.sql

The SQL file stores all 46 question titles and exposes a scorecard view for reviewing completed attempts.

## 6. Practice schedule

Split the bank into topic blocks. Attempt each question under a time limit, then revisit any question that required a hint or complete solution review. Do not treat a solved problem as interview-ready until you can reproduce and explain it without notes.
