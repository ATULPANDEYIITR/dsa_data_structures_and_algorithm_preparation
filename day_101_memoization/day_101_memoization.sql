-- ============================================================
-- MEMOIZATION: RECURSIVE PROBLEM OPTIMIZATION
-- PostgreSQL 15+
--
-- Implements:
-- 1. Fibonacci sequence
-- 2. Climbing stairs
-- 3. General stair transition counting
-- 4. Grid path counting
-- 5. Obstacle-aware path counting
-- 6. Persistent memoization cache
-- 7. Cache statistics
-- 8. Recursive and bottom-up comparisons
-- 9. Validation and transaction handling
-- ============================================================

BEGIN;

CREATE SCHEMA IF NOT EXISTS memoization;

SET search_path TO memoization, public;

-- ============================================================
-- 1. Computation registry
-- ============================================================

CREATE TABLE IF NOT EXISTS computation (
    computation_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    computation_name VARCHAR(100) NOT NULL UNIQUE,

    description TEXT NOT NULL,

    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT computation_name_not_empty
        CHECK (length(trim(computation_name)) > 0)
);

INSERT INTO computation (
    computation_name,
    description
)
VALUES
(
    'FIBONACCI',
    'Fibonacci sequence using recursive memoization'
),
(
    'CLIMBING_STAIRS',
    'Number of ways to climb stairs using one or two steps'
),
(
    'GRID_PATHS',
    'Right and down movement path counting'
)
ON CONFLICT (computation_name) DO NOTHING;

-- ============================================================
-- 2. Persistent memoization cache
-- ============================================================

CREATE TABLE IF NOT EXISTS memo_cache (
    computation_id BIGINT NOT NULL
        REFERENCES computation(computation_id),

    cache_key JSONB NOT NULL,

    result NUMERIC(1000, 0) NOT NULL,

    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    last_accessed_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    access_count BIGINT NOT NULL DEFAULT 0,

    PRIMARY KEY (computation_id, cache_key),

    CONSTRAINT cache_result_non_negative
        CHECK (result >= 0),

    CONSTRAINT cache_access_non_negative
        CHECK (access_count >= 0)
);

CREATE INDEX IF NOT EXISTS idx_memo_cache_last_accessed
ON memo_cache(last_accessed_at);

-- ============================================================
-- 3. Cache access statistics
-- ============================================================

CREATE TABLE IF NOT EXISTS cache_statistics (
    computation_id BIGINT PRIMARY KEY
        REFERENCES computation(computation_id),

    cache_hits BIGINT NOT NULL DEFAULT 0,

    cache_misses BIGINT NOT NULL DEFAULT 0,

    total_computations BIGINT NOT NULL DEFAULT 0,

    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT non_negative_statistics
        CHECK (
            cache_hits >= 0
            AND cache_misses >= 0
            AND total_computations >= 0
        )
);

INSERT INTO cache_statistics(computation_id)
SELECT computation_id
FROM computation
ON CONFLICT DO NOTHING;

-- ============================================================
-- 4. Cache statistics update function
-- ============================================================

CREATE OR REPLACE FUNCTION update_cache_statistics(
    p_computation_id BIGINT,
    p_hit BOOLEAN
)
RETURNS VOID
LANGUAGE plpgsql
AS $$
BEGIN
    INSERT INTO cache_statistics (
        computation_id,
        cache_hits,
        cache_misses,
        total_computations
    )
    VALUES (
        p_computation_id,
        CASE WHEN p_hit THEN 1 ELSE 0 END,
        CASE WHEN p_hit THEN 0 ELSE 1 END,
        CASE WHEN p_hit THEN 0 ELSE 1 END
    )
    ON CONFLICT (computation_id)
    DO UPDATE SET
        cache_hits =
            cache_statistics.cache_hits
            + CASE WHEN p_hit THEN 1 ELSE 0 END,

        cache_misses =
            cache_statistics.cache_misses
            + CASE WHEN p_hit THEN 0 ELSE 1 END,

        total_computations =
            cache_statistics.total_computations
            + CASE WHEN p_hit THEN 0 ELSE 1 END,

        updated_at = CURRENT_TIMESTAMP;
END;
$$;

-- ============================================================
-- 5. Fibonacci recursive memoization
-- ============================================================

CREATE OR REPLACE FUNCTION fibonacci_memoized(
    p_n INTEGER
)
RETURNS NUMERIC
LANGUAGE plpgsql
AS $$
DECLARE
    v_id BIGINT;
    v_result NUMERIC;
    v_previous NUMERIC;
    v_current NUMERIC;
    v_key JSONB;
BEGIN
    IF p_n IS NULL OR p_n < 0 THEN
        RAISE EXCEPTION
            'Fibonacci input must be a non-negative integer';
    END IF;

    IF p_n > 10000 THEN
        RAISE EXCEPTION
            'Fibonacci input exceeds supported recursion limit';
    END IF;

    SELECT computation_id
    INTO STRICT v_id
    FROM computation
    WHERE computation_name = 'FIBONACCI';

    v_key := jsonb_build_object('n', p_n);

    SELECT result
    INTO v_result
    FROM memo_cache
    WHERE computation_id = v_id
      AND cache_key = v_key;

    IF FOUND THEN
        PERFORM update_cache_statistics(v_id, TRUE);

        UPDATE memo_cache
        SET access_count = access_count + 1,
            last_accessed_at = CURRENT_TIMESTAMP
        WHERE computation_id = v_id
          AND cache_key = v_key;

        RETURN v_result;
    END IF;

    PERFORM update_cache_statistics(v_id, FALSE);

    IF p_n = 0 THEN
        v_result := 0;

    ELSIF p_n = 1 THEN
        v_result := 1;

    ELSE
        v_previous := fibonacci_memoized(p_n - 1);
        v_current := fibonacci_memoized(p_n - 2);

        v_result := v_previous + v_current;
    END IF;

    INSERT INTO memo_cache (
        computation_id,
        cache_key,
        result
    )
    VALUES (
        v_id,
        v_key,
        v_result
    )
    ON CONFLICT (computation_id, cache_key)
    DO UPDATE SET
        result = EXCLUDED.result,
        last_accessed_at = CURRENT_TIMESTAMP;

    RETURN v_result;
END;
$$;

-- ============================================================
-- 6. Fibonacci bottom-up implementation
-- ============================================================

CREATE OR REPLACE FUNCTION fibonacci_tabulated(
    p_n INTEGER
)
RETURNS NUMERIC
LANGUAGE plpgsql
AS $$
DECLARE
    v_previous NUMERIC := 0;
    v_current NUMERIC := 1;
    v_next NUMERIC;
    v_i INTEGER;
BEGIN
    IF p_n IS NULL OR p_n < 0 THEN
        RAISE EXCEPTION 'Input must be non-negative';
    END IF;

    FOR v_i IN 1..p_n LOOP
        v_next := v_previous + v_current;
        v_previous := v_current;
        v_current := v_next;
    END LOOP;

    RETURN v_previous;
END;
$$;

-- ============================================================
-- 7. Climbing stairs memoization
-- ============================================================

CREATE OR REPLACE FUNCTION climbing_stairs_memoized(
    p_n INTEGER
)
RETURNS NUMERIC
LANGUAGE plpgsql
AS $$
DECLARE
    v_id BIGINT;
    v_result NUMERIC;
    v_key JSONB;
BEGIN
    IF p_n IS NULL OR p_n < 0 THEN
        RAISE EXCEPTION 'Stair count must be non-negative';
    END IF;

    IF p_n > 10000 THEN
        RAISE EXCEPTION 'Stair count exceeds supported recursion limit';
    END IF;

    SELECT computation_id
    INTO STRICT v_id
    FROM computation
    WHERE computation_name = 'CLIMBING_STAIRS';

    v_key := jsonb_build_object('n', p_n);

    SELECT result
    INTO v_result
    FROM memo_cache
    WHERE computation_id = v_id
      AND cache_key = v_key;

    IF FOUND THEN
        PERFORM update_cache_statistics(v_id, TRUE);

        UPDATE memo_cache
        SET access_count = access_count + 1,
            last_accessed_at = CURRENT_TIMESTAMP
        WHERE computation_id = v_id
          AND cache_key = v_key;

        RETURN v_result;
    END IF;

    PERFORM update_cache_statistics(v_id, FALSE);

    IF p_n <= 1 THEN
        v_result := 1;
    ELSE
        v_result :=
            climbing_stairs_memoized(p_n - 1)
            + climbing_stairs_memoized(p_n - 2);
    END IF;

    INSERT INTO memo_cache (
        computation_id,
        cache_key,
        result
    )
    VALUES (
        v_id,
        v_key,
        v_result
    )
    ON CONFLICT (computation_id, cache_key)
    DO UPDATE SET
        result = EXCLUDED.result,
        last_accessed_at = CURRENT_TIMESTAMP;

    RETURN v_result;
END;
$$;

-- ============================================================
-- 8. General stair counting
-- ============================================================

CREATE OR REPLACE FUNCTION count_general_stairs(
    p_n INTEGER,
    p_steps INTEGER[]
)
RETURNS NUMERIC
LANGUAGE plpgsql
AS $$
DECLARE
    v_result NUMERIC := 0;
    v_step INTEGER;
    v_cache NUMERIC[];
    v_i INTEGER;
    v_j INTEGER;
BEGIN
    IF p_n IS NULL OR p_n < 0 THEN
        RAISE EXCEPTION 'Stair count must be non-negative';
    END IF;

    IF p_steps IS NULL OR cardinality(p_steps) = 0 THEN
        RAISE EXCEPTION 'At least one allowed step is required';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM unnest(p_steps) AS s(step)
        WHERE step IS NULL OR step <= 0
    ) THEN
        RAISE EXCEPTION 'Step sizes must be positive integers';
    END IF;

    IF cardinality(p_steps) <> (
        SELECT count(DISTINCT step)
        FROM unnest(p_steps) AS s(step)
    ) THEN
        RAISE EXCEPTION 'Duplicate step sizes are not allowed';
    END IF;

    v_cache := array_fill(
        0::NUMERIC,
        ARRAY[p_n + 1]
    );

    v_cache[1] := 1;

    FOR v_i IN 1..p_n LOOP
        v_result := 0;

        FOREACH v_step IN ARRAY p_steps LOOP
            IF v_step <= v_i THEN
                v_result := v_result + v_cache[v_i - v_step + 1];
            END IF;
        END LOOP;

        v_cache[v_i + 1] := v_result;
    END LOOP;

    RETURN v_cache[p_n + 1];
END;
$$;

-- ============================================================
-- 9. Grid path domain tables
-- ============================================================

CREATE TABLE IF NOT EXISTS grid_problem (
    grid_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    rows_count INTEGER NOT NULL,

    columns_count INTEGER NOT NULL,

    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT positive_grid_dimensions
        CHECK (rows_count > 0 AND columns_count > 0)
);

CREATE TABLE IF NOT EXISTS grid_obstacle (
    grid_id BIGINT NOT NULL
        REFERENCES grid_problem(grid_id) ON DELETE CASCADE,

    row_number INTEGER NOT NULL,

    column_number INTEGER NOT NULL,

    PRIMARY KEY (grid_id, row_number, column_number),

    CONSTRAINT valid_obstacle_coordinates
        CHECK (row_number >= 0 AND column_number >= 0)
);

-- Validate obstacle coordinates against the parent grid.
CREATE OR REPLACE FUNCTION validate_grid_obstacle()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_rows INTEGER;
    v_columns INTEGER;
BEGIN
    SELECT rows_count, columns_count
    INTO v_rows, v_columns
    FROM grid_problem
    WHERE grid_id = NEW.grid_id
    FOR KEY SHARE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Grid does not exist';
    END IF;

    IF NEW.row_number >= v_rows
       OR NEW.column_number >= v_columns THEN
        RAISE EXCEPTION 'Obstacle lies outside grid boundaries';
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_validate_grid_obstacle
ON grid_obstacle;

CREATE TRIGGER trg_validate_grid_obstacle
BEFORE INSERT OR UPDATE ON grid_obstacle
FOR EACH ROW
EXECUTE FUNCTION validate_grid_obstacle();

-- ============================================================
-- 10. Recursive grid path counting
-- ============================================================

CREATE OR REPLACE FUNCTION grid_paths_memoized(
    p_grid_id BIGINT
)
RETURNS NUMERIC
LANGUAGE plpgsql
AS $$
DECLARE
    v_rows INTEGER;
    v_columns INTEGER;
    v_result NUMERIC;
    v_id BIGINT;
    v_start JSONB;
BEGIN
    SELECT rows_count, columns_count
    INTO v_rows, v_columns
    FROM grid_problem
    WHERE grid_id = p_grid_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Grid % does not exist', p_grid_id;
    END IF;

    IF v_rows > 100 OR v_columns > 100 THEN
        RAISE EXCEPTION
            'Recursive grid dimensions exceed supported limits';
    END IF;

    SELECT computation_id
    INTO STRICT v_id
    FROM computation
    WHERE computation_name = 'GRID_PATHS';

    v_start := jsonb_build_object(
        'grid_id', p_grid_id,
        'row', 0,
        'column', 0
    );

    v_result := grid_path_state(
        p_grid_id,
        v_rows,
        v_columns,
        0,
        0
    );

    RETURN v_result;
END;
$$;

CREATE OR REPLACE FUNCTION grid_path_state(
    p_grid_id BIGINT,
    p_rows INTEGER,
    p_columns INTEGER,
    p_row INTEGER,
    p_column INTEGER
)
RETURNS NUMERIC
LANGUAGE plpgsql
AS $$
DECLARE
    v_id BIGINT;
    v_key JSONB;
    v_result NUMERIC;
BEGIN
    IF p_row >= p_rows OR p_column >= p_columns THEN
        RETURN 0;
    END IF;

    IF EXISTS (
        SELECT 1
        FROM grid_obstacle
        WHERE grid_id = p_grid_id
          AND row_number = p_row
          AND column_number = p_column
    ) THEN
        RETURN 0;
    END IF;

    IF p_row = p_rows - 1
       AND p_column = p_columns - 1 THEN
        RETURN 1;
    END IF;

    SELECT computation_id
    INTO STRICT v_id
    FROM computation
    WHERE computation_name = 'GRID_PATHS';

    v_key := jsonb_build_object(
        'grid_id', p_grid_id,
        'row', p_row,
        'column', p_column
    );

    SELECT result
    INTO v_result
    FROM memo_cache
    WHERE computation_id = v_id
      AND cache_key = v_key;

    IF FOUND THEN
        PERFORM update_cache_statistics(v_id, TRUE);

        UPDATE memo_cache
        SET access_count = access_count + 1,
            last_accessed_at = CURRENT_TIMESTAMP
        WHERE computation_id = v_id
          AND cache_key = v_key;

        RETURN v_result;
    END IF;

    PERFORM update_cache_statistics(v_id, FALSE);

    v_result :=
        grid_path_state(
            p_grid_id,
            p_rows,
            p_columns,
            p_row + 1,
            p_column
        )
        +
        grid_path_state(
            p_grid_id,
            p_rows,
            p_columns,
            p_row,
            p_column + 1
        );

    INSERT INTO memo_cache (
        computation_id,
        cache_key,
        result
    )
    VALUES (
        v_id,
        v_key,
        v_result
    )
    ON CONFLICT (computation_id, cache_key)
    DO UPDATE SET
        result = EXCLUDED.result,
        last_accessed_at = CURRENT_TIMESTAMP;

    RETURN v_result;
END;
$$;

-- ============================================================
-- 11. Cache administration
-- ============================================================

CREATE OR REPLACE PROCEDURE clear_computation_cache(
    p_name VARCHAR
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_id BIGINT;
BEGIN
    SELECT computation_id
    INTO STRICT v_id
    FROM computation
    WHERE computation_name = p_name;

    DELETE FROM memo_cache
    WHERE computation_id = v_id;

    UPDATE cache_statistics
    SET cache_hits = 0,
        cache_misses = 0,
        total_computations = 0,
        updated_at = CURRENT_TIMESTAMP
    WHERE computation_id = v_id;
END;
$$;

-- ============================================================
-- 12. Cache reporting view
-- ============================================================

CREATE OR REPLACE VIEW cache_performance_report AS
SELECT
    c.computation_name,
    COALESCE(s.cache_hits, 0) AS cache_hits,
    COALESCE(s.cache_misses, 0) AS cache_misses,
    COALESCE(s.total_computations, 0) AS total_computations,
    COUNT(m.cache_key) AS stored_states,
    COALESCE(SUM(m.access_count), 0) AS repeated_accesses,
    CASE
        WHEN COALESCE(s.cache_hits + s.cache_misses, 0) = 0
        THEN 0
        ELSE ROUND(
            100.0 * s.cache_hits
            / (s.cache_hits + s.cache_misses),
            2
        )
    END AS hit_percentage
FROM computation c
LEFT JOIN cache_statistics s
    ON s.computation_id = c.computation_id
LEFT JOIN memo_cache m
    ON m.computation_id = c.computation_id
GROUP BY
    c.computation_id,
    c.computation_name,
    s.cache_hits,
    s.cache_misses,
    s.total_computations;

-- ============================================================
-- 13. Sample Fibonacci executions
-- ============================================================

SELECT fibonacci_memoized(0) AS fibonacci_0;
SELECT fibonacci_memoized(1) AS fibonacci_1;
SELECT fibonacci_memoized(10) AS fibonacci_10;
SELECT fibonacci_memoized(20) AS fibonacci_20;

SELECT
    fibonacci_memoized(20) AS memoized_result,
    fibonacci_tabulated(20) AS tabulated_result;

-- ============================================================
-- 14. Sample climbing stairs executions
-- ============================================================

SELECT climbing_stairs_memoized(0) AS stairs_0;
SELECT climbing_stairs_memoized(1) AS stairs_1;
SELECT climbing_stairs_memoized(5) AS stairs_5;
SELECT climbing_stairs_memoized(20) AS stairs_20;

SELECT count_general_stairs(
    5,
    ARRAY[1, 2, 3]
) AS three_step_result;

SELECT count_general_stairs(
    10,
    ARRAY[2, 3]
) AS restricted_step_result;

-- ============================================================
-- 15. Sample grid records
-- ============================================================

INSERT INTO grid_problem (
    rows_count,
    columns_count
)
VALUES
(3, 3),
(5, 5),
(8, 8)
RETURNING grid_id;

INSERT INTO grid_obstacle (
    grid_id,
    row_number,
    column_number
)
SELECT grid_id, 1, 1
FROM grid_problem
WHERE rows_count = 3
  AND columns_count = 3
ORDER BY grid_id
LIMIT 1;

INSERT INTO grid_obstacle (
    grid_id,
    row_number,
    column_number
)
SELECT grid_id, 2, 3
FROM grid_problem
WHERE rows_count = 5
  AND columns_count = 5
ORDER BY grid_id
LIMIT 1;

-- ============================================================
-- 16. Grid evaluation
-- ============================================================

SELECT
    g.grid_id,
    g.rows_count,
    g.columns_count,
    grid_paths_memoized(g.grid_id) AS available_paths
FROM grid_problem g
ORDER BY g.grid_id;

-- ============================================================
-- 17. Retrieval and aggregation
-- ============================================================

SELECT *
FROM memo_cache
ORDER BY computation_id, created_at;

SELECT *
FROM cache_performance_report
ORDER BY computation_name;

SELECT
    computation_name,
    SUM(cache_hits) AS total_hits,
    SUM(cache_misses) AS total_misses
FROM cache_performance_report
GROUP BY computation_name;

-- ============================================================
-- 18. Recursive computation comparison
-- ============================================================

SELECT
    fibonacci_memoized(30) AS memoized_fibonacci,
    fibonacci_tabulated(30) AS tabulated_fibonacci;

SELECT
    climbing_stairs_memoized(15) AS memoized_stairs,
    count_general_stairs(15, ARRAY[1, 2]) AS generalized_stairs;

-- ============================================================
-- 19. CTE-based cache analysis
-- ============================================================

WITH cache_summary AS (
    SELECT
        computation_id,
        COUNT(*) AS cached_states,
        SUM(access_count) AS total_reuses,
        AVG(access_count) AS average_reuses
    FROM memo_cache
    GROUP BY computation_id
)
SELECT
    c.computation_name,
    COALESCE(s.cached_states, 0) AS cached_states,
    COALESCE(s.total_reuses, 0) AS total_reuses,
    ROUND(COALESCE(s.average_reuses, 0), 2) AS average_reuses
FROM computation c
LEFT JOIN cache_summary s
    ON s.computation_id = c.computation_id
ORDER BY c.computation_name;

-- ============================================================
-- 20. Transaction demonstration
-- ============================================================

SAVEPOINT before_cache_cleanup;

-- Cache deletion is demonstrated without losing sample data.
-- Execute manually when cache reset is required:
-- CALL clear_computation_cache('FIBONACCI');

ROLLBACK TO SAVEPOINT before_cache_cleanup;

-- ============================================================
-- 21. Validation examples
-- ============================================================

DO $$
BEGIN
    IF fibonacci_memoized(10) <> 55 THEN
        RAISE EXCEPTION 'Fibonacci validation failed';
    END IF;

    IF climbing_stairs_memoized(5) <> 8 THEN
        RAISE EXCEPTION 'Climbing stairs validation failed';
    END IF;

    IF count_general_stairs(5, ARRAY[1, 2, 3]) <> 13 THEN
        RAISE EXCEPTION 'General stair validation failed';
    END IF;

    IF fibonacci_tabulated(10) <> fibonacci_memoized(10) THEN
        RAISE EXCEPTION 'Fibonacci implementations disagree';
    END IF;

    RAISE NOTICE 'All database validation tests passed';
END;
$$;

COMMIT;
