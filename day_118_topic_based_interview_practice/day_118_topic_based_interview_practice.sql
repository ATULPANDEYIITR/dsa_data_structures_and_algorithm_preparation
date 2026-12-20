-- Day 118: reusable topic-wise interview bank and evaluation rubric.
CREATE TABLE IF NOT EXISTS dsa_interview_question_bank (
    question_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    topic TEXT NOT NULL,
    question_title TEXT NOT NULL,
    expected_pattern TEXT NOT NULL,
    suggested_minutes INTEGER NOT NULL DEFAULT 35 CHECK (suggested_minutes > 0),
    UNIQUE(topic,question_title)
);
INSERT INTO dsa_interview_question_bank(topic,question_title,expected_pattern,suggested_minutes) VALUES
('Arrays','Two Sum','Hashing',35),
('Arrays','Maximum Subarray','Kadane / DP',35),
('Arrays','Product of Array Except Self','Prefix and suffix products',35),
('Arrays','Search in Rotated Sorted Array','Modified binary search',35),
('Arrays','Subarray Sum Equals K','Prefix sum and hash map',35),
('Strings','Valid Anagram','Frequency counting',35),
('Strings','Longest Substring Without Repeating Characters','Sliding window',35),
('Strings','Group Anagrams','Hashing by canonical key',35),
('Strings','Minimum Window Substring','Sliding window with counts',35),
('Strings','Longest Palindromic Substring','Expand around center',35),
('Linked Lists','Reverse Linked List','Pointer reversal',35),
('Linked Lists','Linked List Cycle','Fast and slow pointers',35),
('Linked Lists','Merge Two Sorted Lists','Two pointers',35),
('Linked Lists','Remove Nth Node From End','Two pointers / sentinel',35),
('Stack and Queue','Valid Parentheses','Stack',35),
('Stack and Queue','Min Stack','Auxiliary stack',35),
('Stack and Queue','Daily Temperatures','Monotonic stack',35),
('Stack and Queue','Sliding Window Maximum','Deque',35),
('Hashing','LRU Cache','Hash map plus doubly linked list',35),
('Hashing','Top K Frequent Elements','Hash map plus heap',35),
('Hashing','Longest Consecutive Sequence','Hash set',35),
('Hashing','First Unique Character','Frequency map',35),
('Trees','Maximum Depth of Binary Tree','DFS',35),
('Trees','Binary Tree Level Order Traversal','BFS',35),
('Trees','Diameter of Binary Tree','DFS with subtree heights',35),
('Trees','Lowest Common Ancestor','Tree recursion',35),
('Trees','Serialize and Deserialize Binary Tree','Traversal / queue',35),
('Binary Search Trees','Validate Binary Search Tree','Bounds or inorder',35),
('Binary Search Trees','Kth Smallest Element in a BST','Inorder traversal',35),
('Binary Search Trees','Delete Node in a BST','Recursive search and successor',35),
('Heap','Kth Largest Element','Min heap',35),
('Heap','Merge K Sorted Lists','Heap',35),
('Heap','Find Median from Data Stream','Two heaps',35),
('Graphs','Number of Islands','Grid DFS/BFS',35),
('Graphs','Clone Graph','DFS/BFS plus map',35),
('Graphs','Course Schedule','Topological sorting',35),
('Graphs','Network Delay Time','Dijkstra',35),
('Graphs','Redundant Connection','Disjoint Set Union',35),
('Greedy','Maximum Number of Non-overlapping Intervals','Activity selection',35),
('Greedy','Jump Game','Greedy reachability',35),
('Greedy','Gas Station','Greedy prefix balance',35),
('Dynamic Programming','Climbing Stairs','1D DP',35),
('Dynamic Programming','House Robber','1D DP',35),
('Dynamic Programming','Coin Change','Unbounded DP',35),
('Dynamic Programming','Longest Common Subsequence','2D DP',35),
('Dynamic Programming','Edit Distance','2D DP',35)
ON CONFLICT(topic,question_title) DO UPDATE
SET expected_pattern=EXCLUDED.expected_pattern,suggested_minutes=EXCLUDED.suggested_minutes;

CREATE TABLE IF NOT EXISTS dsa_interview_scorecards (
    scorecard_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    question_id BIGINT REFERENCES dsa_interview_question_bank(question_id),
    understanding SMALLINT NOT NULL CHECK (understanding BETWEEN 0 AND 4),
    approach SMALLINT NOT NULL CHECK (approach BETWEEN 0 AND 4),
    correctness SMALLINT NOT NULL CHECK (correctness BETWEEN 0 AND 4),
    complexity SMALLINT NOT NULL CHECK (complexity BETWEEN 0 AND 4),
    edge_cases SMALLINT NOT NULL CHECK (edge_cases BETWEEN 0 AND 4),
    communication SMALLINT NOT NULL CHECK (communication BETWEEN 0 AND 4),
    notes TEXT,
    evaluated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);
CREATE OR REPLACE VIEW dsa_interview_scorecard_summary AS
SELECT s.scorecard_id,q.topic,q.question_title,
       s.understanding+s.approach+s.correctness+s.complexity+s.edge_cases+s.communication AS total_score,
       24 AS maximum_score,
       round(100.0*(s.understanding+s.approach+s.correctness+s.complexity+s.edge_cases+s.communication)/24,1) AS percentage
FROM dsa_interview_scorecards s JOIN dsa_interview_question_bank q USING(question_id);

SELECT topic,count(*) AS question_count
FROM dsa_interview_question_bank GROUP BY topic ORDER BY topic;
SELECT count(*) AS total_questions FROM dsa_interview_question_bank; -- 46
