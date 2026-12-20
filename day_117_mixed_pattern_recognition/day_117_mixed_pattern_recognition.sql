-- Day 117: store common problem clues and their likely algorithm patterns.
CREATE TABLE IF NOT EXISTS dsa_pattern_guide (
    pattern_name TEXT PRIMARY KEY,
    clue TEXT NOT NULL,
    typical_complexity TEXT NOT NULL,
    caution TEXT NOT NULL
);
INSERT INTO dsa_pattern_guide(pattern_name,clue,typical_complexity,caution) VALUES
('Hash map / Two Sum','pair or complement; find two values that meet a target','Expected O(n) time, O(n) space','Check whether one index can be reused'),
('Binary search','sorted input; first valid index; monotonic feasible answer','O(log n) probes','Prove the search predicate is monotonic'),
('Sliding window','contiguous range; longest or shortest valid window','Often O(n)','Positive values may be required for sum-based shrinking'),
('BFS','unweighted shortest path; minimum number of edges','O(V + E)','Use a visited/distance check when enqueuing'),
('Dynamic programming','overlapping subproblems; optimize a sequence of choices','State-dependent','Define the state and base cases explicitly'),
('Monotonic stack','next greater/smaller; nearest qualifying element','O(n)','Decide whether equal values should pop')
ON CONFLICT(pattern_name) DO UPDATE SET clue=EXCLUDED.clue,typical_complexity=EXCLUDED.typical_complexity,caution=EXCLUDED.caution;

-- Search the guide for clues contained in a problem statement.
SELECT pattern_name,typical_complexity,caution
FROM dsa_pattern_guide
WHERE lower(clue) LIKE '%unweighted shortest path%'
   OR lower(clue) LIKE '%minimum number of edges%'
ORDER BY pattern_name;

-- Review the entire pattern catalog.
SELECT pattern_name,clue,typical_complexity FROM dsa_pattern_guide ORDER BY pattern_name;
