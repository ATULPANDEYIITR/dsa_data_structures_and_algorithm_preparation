-- Day 114: array/string pattern exercises in PostgreSQL.
-- Example 1: two-sum pairs using a self-join. The position constraint avoids reused elements.
WITH values AS (SELECT * FROM unnest(ARRAY[2,7,11,15]::INTEGER[]) WITH ORDINALITY AS t(value,pos))
SELECT a.pos-1 AS first_index,b.pos-1 AS second_index
FROM values a JOIN values b ON a.pos<b.pos AND a.value+b.value=9
ORDER BY a.pos,b.pos LIMIT 1;

-- Example 2: longest substring without repeating characters.
-- At each position, the maximum previous occurrence of any character defines
-- the left edge of the current unique window.
WITH chars AS (
    SELECT pos,substr('abcabcbb',pos,1) AS ch
    FROM generate_series(1,char_length('abcabcbb')) AS pos
), previous_occurrence AS (
    SELECT pos,ch,lag(pos) OVER(PARTITION BY ch ORDER BY pos) AS previous_pos
    FROM chars
), window_edges AS (
    SELECT pos,coalesce(max(previous_pos) OVER(ORDER BY pos ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW),0) AS left_boundary
    FROM previous_occurrence
)
SELECT max(pos-left_boundary) AS longest_unique_substring_length FROM window_edges;

-- Example 3: minimum-length subarray whose sum reaches target for positive inputs.
WITH input_values AS (
    SELECT pos,value FROM unnest(ARRAY[2,3,1,2,4,3]::INTEGER[]) WITH ORDINALITY AS t(value,pos)
), prefix AS (
    SELECT pos,coalesce(sum(value) OVER(ORDER BY pos ROWS BETWEEN UNBOUNDED PRECEDING AND 1 PRECEDING),0) AS before_sum,
           sum(value) OVER(ORDER BY pos) AS through_sum
    FROM input_values
)
SELECT min(right_edge.pos-left_edge.pos+1) AS minimum_window_length
FROM prefix left_edge CROSS JOIN prefix right_edge
WHERE right_edge.pos>=left_edge.pos AND right_edge.through_sum-left_edge.before_sum>=7;
