# Mock Interview Day

## 1. Learning objective

Day 119 simulates solving unfamiliar questions under time pressure. The purpose is to measure problem understanding, pattern selection, correctness, complexity analysis, edge-case coverage, and communication separately.

## 2. Suggested timed format

| Segment | Time |
|---|---:|
| Problem 1 | 30 minutes |
| Problem 2 | 35 minutes |
| Problem 3 | 45 minutes |
| Review | 30 minutes |
| Total | 140 minutes |

Use a mix of topics and difficulty levels. Do not choose three questions that all test the same technique.

## 3. Attempt record

For every problem, record:

- Question title and topic.
- Difficulty and planned time.
- Actual elapsed time.
- Six scores from 0 to 4.
- A short reflection describing the key mistake or improvement.

Score dimensions are problem understanding, approach, correctness, complexity, edge cases, and communication. The maximum is 24. Use 18/24 as an internal practice target, not as a prediction of interview success.

## 4. Review method

After the timed session, identify the lowest-scoring dimension across all attempts. Convert that weakness into one concrete revision task. Examples:

- Weak understanding: rewrite the problem and constraints before coding.
- Weak approach: compare brute force with at least one optimized pattern.
- Weak correctness: state and test the invariant.
- Weak complexity: include auxiliary space in every analysis.
- Weak edge cases: create a standard test checklist.
- Weak communication: explain the algorithm aloud before implementation.

## 5. Run

- Python: python day_119_mock_interview_day.py
- JavaScript: node day_119_mock_interview_day.js
- C++17: g++ -std=c++17 -O2 day_119_mock_interview_day.cpp -o mock && ./mock
- Java 17: javac day_119_mock_interview_day.java && java Main
- PostgreSQL: psql -d your_database -f day_119_mock_interview_day.sql

The SQL file creates session and attempt tables, enforces score ranges, and provides attempt-level and session-level report views.

## 6. Completion standard

A mock interview is complete only after its review notes are recorded. Re-solve missed problems after a delay without looking at the earlier solution. Track whether the same issue appears in more than one session.
