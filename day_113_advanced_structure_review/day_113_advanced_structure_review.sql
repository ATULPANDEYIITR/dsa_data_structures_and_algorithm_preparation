-- Day 113: SQL reference implementation for inversion counting.
-- This transparent self-join is O(n^2); use coordinate compression + Fenwick for scale.
CREATE OR REPLACE FUNCTION count_inversions_sql(values BIGINT[])
RETURNS BIGINT LANGUAGE sql IMMUTABLE AS $$
    SELECT COUNT(*)::BIGINT
    FROM unnest(values) WITH ORDINALITY AS left_item(value,position)
    JOIN unnest(values) WITH ORDINALITY AS right_item(value,position)
      ON left_item.position < right_item.position
     AND left_item.value > right_item.value;
$$;
-- Coordinate-compression preview: distinct values receive consecutive ordered ranks.
WITH input_values AS (
    SELECT value,position
    FROM unnest(ARRAY[2,4,1,3,5]::BIGINT[]) WITH ORDINALITY AS x(value,position)
)
SELECT position,value,dense_rank() OVER(ORDER BY value) AS compressed_rank
FROM input_values ORDER BY position;
SELECT count_inversions_sql(ARRAY[2,4,1,3,5]::BIGINT[]) AS inversion_count; -- 3
SELECT count_inversions_sql(ARRAY[1,1,1]::BIGINT[]) AS duplicate_case; -- 0
