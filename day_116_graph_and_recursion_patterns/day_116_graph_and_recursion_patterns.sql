-- Day 116: recursive graph queries and subset generation in PostgreSQL.
CREATE TEMP TABLE IF NOT EXISTS practice_edges(from_node INTEGER,to_node INTEGER);
TRUNCATE practice_edges;
INSERT INTO practice_edges VALUES (1,2),(1,3),(2,4),(3,4),(4,5);

-- Reachable nodes without revisiting a node on the same path.
WITH RECURSIVE reach(node,path) AS (
    SELECT 1,ARRAY[1]::INTEGER[]
    UNION ALL
    SELECT e.to_node,r.path||e.to_node
    FROM reach r JOIN practice_edges e ON e.from_node=r.node
    WHERE NOT e.to_node=ANY(r.path)
)
SELECT DISTINCT node FROM reach ORDER BY node;

-- Shortest unweighted distance from node 1, found by enumerating simple paths.
-- This is illustrative SQL; BFS in the language files is the scalable graph algorithm.
WITH RECURSIVE paths(node,path) AS (
    SELECT 1,ARRAY[1]::INTEGER[]
    UNION ALL
    SELECT e.to_node,p.path||e.to_node
    FROM paths p JOIN practice_edges e ON e.from_node=p.node
    WHERE NOT e.to_node=ANY(p.path)
)
SELECT node,min(cardinality(path)-1) AS shortest_distance
FROM paths GROUP BY node ORDER BY node;

-- Generate all subsets using one recursive reference and two include/exclude choices.
WITH RECURSIVE subset_states(position,chosen) AS (
    SELECT 0,ARRAY[]::INTEGER[]
    UNION ALL
    SELECT s.position+1,
           CASE WHEN choice.include_item=1 THEN s.chosen||(s.position+1) ELSE s.chosen END
    FROM subset_states s
    CROSS JOIN (VALUES (0),(1)) AS choice(include_item)
    WHERE s.position<3
)
SELECT chosen
FROM subset_states
WHERE position=3
ORDER BY cardinality(chosen),chosen;
