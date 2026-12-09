-- ============================================================
-- DYNAMIC PROGRAMMING FUNDAMENTALS
-- PostgreSQL 15+
--
-- Concepts:
--   1. Recursive problem decomposition
--   2. Overlapping subproblems
--   3. Optimal substructure
--   4. State representation
--   5. State transitions
--   6. Base cases
--   7. Recursive CTE computation
--   8. Bottom-up tabulation
--   9. Minimum-cost path
--  10. Weighted interval scheduling
--
-- Execute:
-- psql -d postgres -f dp_fundamentals.sql
-- ============================================================

BEGIN;

CREATE SCHEMA IF NOT EXISTS dp_learning;

SET search_path TO dp_learning, public;

-- ------------------------------------------------------------
-- 1. Fibonacci computation
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION fibonacci_recursive(
    p_n INTEGER
)
RETURNS BIGINT
LANGUAGE plpgsql
IMMUTABLE
STRICT
AS $$
BEGIN
    IF p_n < 0 OR p_n > 40 THEN
        RAISE EXCEPTION
            'Input must be between 0 and 40';
    END IF;

    IF p_n <= 1 THEN
        RETURN p_n::BIGINT;
    END IF;

    RETURN fibonacci_recursive(p_n - 1)
         + fibonacci_recursive(p_n - 2);
END;
$$;

-- Bottom-up implementation using constant auxiliary space.
CREATE OR REPLACE FUNCTION fibonacci_iterative(
    p_n INTEGER
)
RETURNS BIGINT
LANGUAGE plpgsql
IMMUTABLE
STRICT
AS $$
DECLARE
    v_previous BIGINT := 0;
    v_current BIGINT := 1;
    v_next BIGINT;
    v_i INTEGER;
BEGIN
    IF p_n < 0 OR p_n > 92 THEN
        RAISE EXCEPTION
            'Input must be between 0 and 92';
    END IF;

    IF p_n = 0 THEN
        RETURN 0;
    END IF;

    FOR v_i IN 2..p_n LOOP
        v_next := v_previous + v_current;
        v_previous := v_current;
        v_current := v_next;
    END LOOP;

    RETURN v_current;
END;
$$;

-- Recursive CTE for visualizing state expansion.
CREATE OR REPLACE FUNCTION fibonacci_cte(
    p_n INTEGER
)
RETURNS BIGINT
LANGUAGE plpgsql
STABLE
STRICT
AS $$
DECLARE
    v_result BIGINT;
BEGIN
    IF p_n < 0 OR p_n > 92 THEN
        RAISE EXCEPTION
            'Input must be between 0 and 92';
    END IF;

    WITH RECURSIVE states(n, value, previous_value) AS (
        SELECT 0, 0::BIGINT, 0::BIGINT

        UNION ALL

        SELECT
            n + 1,
            value + previous_value,
            value
        FROM states
        WHERE n < p_n
    )
    SELECT value
    INTO v_result
    FROM states
    WHERE n = p_n;

    RETURN v_result;
END;
$$;

-- ------------------------------------------------------------
-- 2. Minimum coin change
-- ------------------------------------------------------------

CREATE TABLE IF NOT EXISTS coin_denominations (
    denomination INTEGER PRIMARY KEY,
    CONSTRAINT positive_denomination
        CHECK (denomination > 0)
);

INSERT INTO coin_denominations(denomination)
VALUES (1), (2), (5), (10)
ON CONFLICT DO NOTHING;

CREATE OR REPLACE FUNCTION minimum_coin_change(
    p_amount INTEGER
)
RETURNS INTEGER
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    v_dp INTEGER[];
    v_coin INTEGER;
    v_amount INTEGER;
    v_infinity INTEGER;
BEGIN
    IF p_amount < 0 OR p_amount > 100000 THEN
        RAISE EXCEPTION
            'Amount must be between 0 and 100000';
    END IF;

    v_infinity := p_amount + 1;

    v_dp := array_fill(
        v_infinity,
        ARRAY[p_amount + 1],
        ARRAY[0]
    );

    -- Base case: zero coins are required for amount zero.
    v_dp[0] := 0;

    FOR v_amount IN 1..p_amount LOOP
        FOR v_coin IN
            SELECT denomination
            FROM coin_denominations
            WHERE denomination <= v_amount
            ORDER BY denomination
        LOOP
            v_dp[v_amount] := LEAST(
                v_dp[v_amount],
                v_dp[v_amount - v_coin] + 1
            );
        END LOOP;
    END LOOP;

    IF v_dp[p_amount] = v_infinity THEN
        RETURN NULL;
    END IF;

    RETURN v_dp[p_amount];
END;
$$;

-- ------------------------------------------------------------
-- 3. Weighted interval scheduling
-- ------------------------------------------------------------

CREATE TABLE IF NOT EXISTS scheduled_jobs (
    job_id INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    job_name VARCHAR(100) NOT NULL,
    start_time INTEGER NOT NULL,
    finish_time INTEGER NOT NULL,
    profit BIGINT NOT NULL,

    CONSTRAINT valid_job_interval
        CHECK (start_time >= 0 AND finish_time > start_time),

    CONSTRAINT valid_job_profit
        CHECK (profit >= 0),

    CONSTRAINT unique_job_name
        UNIQUE(job_name)
);

CREATE INDEX IF NOT EXISTS idx_jobs_finish_time
ON scheduled_jobs(finish_time, start_time);

INSERT INTO scheduled_jobs(
    job_name,
    start_time,
    finish_time,
    profit
)
VALUES
    ('Job A', 1, 3, 5),
    ('Job B', 2, 5, 6),
    ('Job C', 4, 6, 5),
    ('Job D', 6, 7, 4),
    ('Job E', 5, 8, 11),
    ('Job F', 7, 9, 2)
ON CONFLICT(job_name) DO NOTHING;

CREATE OR REPLACE FUNCTION maximum_scheduling_profit()
RETURNS BIGINT
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    v_result BIGINT;
BEGIN
    WITH ordered_jobs AS (
        SELECT
            job_id,
            start_time,
            finish_time,
            profit,
            ROW_NUMBER() OVER (
                ORDER BY finish_time, job_id
            ) AS position
        FROM scheduled_jobs
    ),
    predecessors AS (
        SELECT
            current_job.position,
            current_job.job_id,
            current_job.profit,
            COALESCE(
                (
                    SELECT MAX(previous_job.position)
                    FROM ordered_jobs previous_job
                    WHERE previous_job.position <
                          current_job.position
                      AND previous_job.finish_time <=
                          current_job.start_time
                ),
                0
            ) AS previous_position
        FROM ordered_jobs current_job
    ),
    dp(position, maximum_profit) AS (
        SELECT 0::BIGINT, 0::BIGINT

        UNION ALL

        SELECT
            p.position,
            GREATEST(
                dp.maximum_profit,
                p.profit + previous_dp.maximum_profit
            )
        FROM predecessors p
        JOIN dp
          ON dp.position = p.position - 1
        JOIN dp previous_dp
          ON previous_dp.position = p.previous_position
    )
    SELECT maximum_profit
    INTO v_result
    FROM dp
    ORDER BY position DESC
    LIMIT 1;

    RETURN COALESCE(v_result, 0);
END;
$$;

-- ------------------------------------------------------------
-- 4. Grid path counting
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION count_grid_paths(
    p_rows INTEGER,
    p_columns INTEGER
)
RETURNS BIGINT
LANGUAGE plpgsql
IMMUTABLE
STRICT
AS $$
DECLARE
    v_dp BIGINT[];
    v_row INTEGER;
    v_column INTEGER;
BEGIN
    IF p_rows < 0 OR p_columns < 0
       OR p_rows > 1000 OR p_columns > 1000 THEN
        RAISE EXCEPTION 'Invalid grid dimensions';
    END IF;

    IF p_rows = 0 OR p_columns = 0 THEN
        RETURN 0;
    END IF;

    v_dp := array_fill(
        1::BIGINT,
        ARRAY[p_columns]
    );

    FOR v_row IN 2..p_rows LOOP
        FOR v_column IN 2..p_columns LOOP
            v_dp[v_column] :=
                v_dp[v_column] + v_dp[v_column - 1];
        END LOOP;
    END LOOP;

    RETURN v_dp[p_columns];
END;
$$;

-- ------------------------------------------------------------
-- 5. State tracking and computation audit
-- ------------------------------------------------------------

CREATE TABLE IF NOT EXISTS computation_runs (
    run_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    algorithm VARCHAR(80) NOT NULL,
    input_value INTEGER NOT NULL,
    result_value BIGINT,
    execution_status VARCHAR(20) NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT valid_execution_status
        CHECK (
            execution_status IN (
                'SUCCESS',
                'FAILED',
                'UNREACHABLE'
            )
        )
);

CREATE INDEX IF NOT EXISTS idx_computation_algorithm
ON computation_runs(algorithm, created_at DESC);

CREATE OR REPLACE FUNCTION record_fibonacci_run(
    p_n INTEGER
)
RETURNS BIGINT
LANGUAGE plpgsql
AS $$
DECLARE
    v_result BIGINT;
BEGIN
    IF p_n < 0 OR p_n > 92 THEN
        RAISE EXCEPTION 'Invalid Fibonacci input';
    END IF;

    v_result := fibonacci_iterative(p_n);

    INSERT INTO computation_runs(
        algorithm,
        input_value,
        result_value,
        execution_status
    )
    VALUES (
        'FIBONACCI_TABULATION',
        p_n,
        v_result,
        'SUCCESS'
    );

    RETURN v_result;
END;
$$;

-- ------------------------------------------------------------
-- 6. Reporting view
-- ------------------------------------------------------------

CREATE OR REPLACE VIEW dp_computation_report AS
SELECT
    algorithm,
    execution_status,
    COUNT(*) AS executions,
    MIN(input_value) AS minimum_input,
    MAX(input_value) AS maximum_input,
    AVG(result_value) AS average_result,
    MAX(created_at) AS latest_execution
FROM computation_runs
GROUP BY algorithm, execution_status;

COMMIT;

-- ------------------------------------------------------------
-- 7. Execute demonstrations
-- ------------------------------------------------------------

SELECT
    fibonacci_recursive(10) AS recursive_result,
    fibonacci_iterative(10) AS iterative_result,
    fibonacci_cte(10) AS cte_result;

SELECT
    minimum_coin_change(11) AS minimum_coins_for_11,
    minimum_coin_change(3) AS unreachable_amount;

SELECT
    count_grid_paths(3, 4) AS paths_in_grid;

SELECT
    maximum_scheduling_profit() AS maximum_job_profit;

-- ------------------------------------------------------------
-- 8. Record successful computations transactionally
-- ------------------------------------------------------------

BEGIN;

SELECT record_fibonacci_run(20);
SELECT record_fibonacci_run(30);
SELECT record_fibonacci_run(40);

COMMIT;

-- ------------------------------------------------------------
-- 9. Retrieval and aggregation
-- ------------------------------------------------------------

SELECT *
FROM computation_runs
ORDER BY created_at DESC;

SELECT *
FROM dp_computation_report
ORDER BY algorithm;

-- ------------------------------------------------------------
-- 10. State transition inspection
-- ------------------------------------------------------------

WITH RECURSIVE fibonacci_states(
    n,
    current_value,
    previous_value
) AS (
    SELECT
        0,
        0::BIGINT,
        0::BIGINT

    UNION ALL

    SELECT
        n + 1,
        current_value + previous_value,
        current_value
    FROM fibonacci_states
    WHERE n < 10
)
SELECT
    n AS state,
    current_value AS computed_value,
    previous_value AS previous_state
FROM fibonacci_states
ORDER BY n;

-- ------------------------------------------------------------
-- 11. Validation queries
-- ------------------------------------------------------------

SELECT
    CASE
        WHEN fibonacci_iterative(10) = 55
         AND fibonacci_cte(10) = 55
        THEN 'PASS'
        ELSE 'FAIL'
    END AS fibonacci_validation;

SELECT
    CASE
        WHEN minimum_coin_change(11) = 2
        THEN 'PASS'
        ELSE 'FAIL'
    END AS coin_change_validation;

SELECT
    CASE
        WHEN count_grid_paths(3, 4) = 10
        THEN 'PASS'
        ELSE 'FAIL'
    END AS grid_validation;

SELECT
    CASE
        WHEN maximum_scheduling_profit() = 17
        THEN 'PASS'
        ELSE 'FAIL'
    END AS scheduling_validation;

-- ------------------------------------------------------------
-- 12. Eligibility and problem classification
-- ------------------------------------------------------------

SELECT
    algorithm,
    CASE
        WHEN algorithm = 'FIBONACCI_TABULATION'
            THEN 'OVERLAPPING SUBPROBLEMS'
        WHEN algorithm = 'MINIMUM_COIN_CHANGE'
            THEN 'OPTIMAL SUBSTRUCTURE'
        WHEN algorithm = 'GRID_PATH_COUNTING'
            THEN 'STATE TRANSITION'
        ELSE 'GENERAL DYNAMIC PROGRAMMING'
    END AS problem_category
FROM (
    VALUES
        ('FIBONACCI_TABULATION'),
        ('MINIMUM_COIN_CHANGE'),
        ('GRID_PATH_COUNTING'),
        ('WEIGHTED_INTERVAL_SCHEDULING')
) AS algorithms(algorithm);
