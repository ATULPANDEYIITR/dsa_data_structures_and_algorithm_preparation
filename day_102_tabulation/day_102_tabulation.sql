-- ============================================================
-- BOTTOM-UP DYNAMIC PROGRAMMING: POSTGRESQL PRACTICE LAB
-- ============================================================
-- PostgreSQL 14+
--
-- Recursive -> Memoized concept -> Tabulated
--
-- Demonstrations:
-- 1. Fibonacci
-- 2. Climbing Stairs
-- 3. Minimum Cost Climbing Stairs
-- 4. House Robber
-- 5. Coin Change
--
-- Each function calculates states in increasing order.
-- ============================================================

CREATE SCHEMA IF NOT EXISTS dp_lab;

-- ------------------------------------------------------------
-- 1. Problem catalog
-- ------------------------------------------------------------

CREATE TABLE IF NOT EXISTS dp_lab.problem_catalog (
    problem_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    problem_name VARCHAR(100) NOT NULL UNIQUE,
    problem_category VARCHAR(50) NOT NULL,
    recurrence_description TEXT NOT NULL,
    time_complexity VARCHAR(30) NOT NULL,
    space_complexity VARCHAR(30) NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

INSERT INTO dp_lab.problem_catalog (
    problem_name,
    problem_category,
    recurrence_description,
    time_complexity,
    space_complexity
)
VALUES
(
    'Fibonacci',
    'Counting',
    'dp[i] = dp[i-1] + dp[i-2]',
    'O(n)',
    'O(n)'
),
(
    'Climbing Stairs',
    'Counting',
    'dp[i] = dp[i-1] + dp[i-2]',
    'O(n)',
    'O(n)'
),
(
    'Minimum Cost Climbing Stairs',
    'Optimization',
    'dp[i] = min(dp[i-1]+cost[i-1], dp[i-2]+cost[i-2])',
    'O(n)',
    'O(n)'
),
(
    'House Robber',
    'Optimization',
    'dp[i] = max(dp[i-1], dp[i-2]+value[i-1])',
    'O(n)',
    'O(n)'
),
(
    'Coin Change',
    'Optimization',
    'dp[a] = min(dp[a-coin]+1)',
    'O(amount * denominations)',
    'O(amount)'
)
ON CONFLICT (problem_name) DO NOTHING;

-- ------------------------------------------------------------
-- 2. Practice cases
-- ------------------------------------------------------------

CREATE TABLE IF NOT EXISTS dp_lab.practice_case (
    case_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    problem_id BIGINT NOT NULL
        REFERENCES dp_lab.problem_catalog(problem_id),
    input_values INTEGER[] NOT NULL DEFAULT '{}',
    target_amount INTEGER NOT NULL DEFAULT 0,
    expected_result BIGINT,
    case_description TEXT NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CHECK (target_amount >= 0)
);

INSERT INTO dp_lab.practice_case (
    problem_id,
    input_values,
    target_amount,
    expected_result,
    case_description
)
SELECT
    problem_id,
    '{}',
    10,
    55,
    'Fibonacci at index 10'
FROM dp_lab.problem_catalog
WHERE problem_name = 'Fibonacci'
AND NOT EXISTS (
    SELECT 1 FROM dp_lab.practice_case c
    WHERE c.problem_id = dp_lab.problem_catalog.problem_id
      AND c.case_description = 'Fibonacci at index 10'
);

INSERT INTO dp_lab.practice_case (
    problem_id,
    input_values,
    target_amount,
    expected_result,
    case_description
)
SELECT
    problem_id,
    '{}',
    8,
    34,
    'Climbing stairs with eight steps'
FROM dp_lab.problem_catalog
WHERE problem_name = 'Climbing Stairs'
AND NOT EXISTS (
    SELECT 1 FROM dp_lab.practice_case c
    WHERE c.problem_id = dp_lab.problem_catalog.problem_id
      AND c.case_description = 'Climbing stairs with eight steps'
);

INSERT INTO dp_lab.practice_case (
    problem_id,
    input_values,
    target_amount,
    expected_result,
    case_description
)
SELECT
    problem_id,
    ARRAY[10, 15, 20],
    0,
    15,
    'Minimum cost climbing stairs'
FROM dp_lab.problem_catalog
WHERE problem_name = 'Minimum Cost Climbing Stairs'
AND NOT EXISTS (
    SELECT 1 FROM dp_lab.practice_case c
    WHERE c.problem_id = dp_lab.problem_catalog.problem_id
      AND c.case_description = 'Minimum cost climbing stairs'
);

INSERT INTO dp_lab.practice_case (
    problem_id,
    input_values,
    target_amount,
    expected_result,
    case_description
)
SELECT
    problem_id,
    ARRAY[2, 7, 9, 3, 1],
    0,
    12,
    'House robber optimization'
FROM dp_lab.problem_catalog
WHERE problem_name = 'House Robber'
AND NOT EXISTS (
    SELECT 1 FROM dp_lab.practice_case c
    WHERE c.problem_id = dp_lab.problem_catalog.problem_id
      AND c.case_description = 'House robber optimization'
);

INSERT INTO dp_lab.practice_case (
    problem_id,
    input_values,
    target_amount,
    expected_result,
    case_description
)
SELECT
    problem_id,
    ARRAY[1, 2, 5],
    11,
    3,
    'Coin change with reachable amount'
FROM dp_lab.problem_catalog
WHERE problem_name = 'Coin Change'
AND NOT EXISTS (
    SELECT 1 FROM dp_lab.practice_case c
    WHERE c.problem_id = dp_lab.problem_catalog.problem_id
      AND c.case_description = 'Coin change with reachable amount'
);

INSERT INTO dp_lab.practice_case (
    problem_id,
    input_values,
    target_amount,
    expected_result,
    case_description
)
SELECT
    problem_id,
    ARRAY[2, 4],
    7,
    NULL,
    'Coin change with unreachable amount'
FROM dp_lab.problem_catalog
WHERE problem_name = 'Coin Change'
AND NOT EXISTS (
    SELECT 1 FROM dp_lab.practice_case c
    WHERE c.problem_id = dp_lab.problem_catalog.problem_id
      AND c.case_description = 'Coin change with unreachable amount'
);

-- ------------------------------------------------------------
-- 3. DP execution tables
-- ------------------------------------------------------------

CREATE TABLE IF NOT EXISTS dp_lab.dp_run (
    run_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    problem_id BIGINT NOT NULL
        REFERENCES dp_lab.problem_catalog(problem_id),
    input_values INTEGER[] NOT NULL DEFAULT '{}',
    target_state INTEGER NOT NULL CHECK (target_state >= 0),
    result_value BIGINT,
    execution_status VARCHAR(20) NOT NULL
        CHECK (execution_status IN ('SUCCESS', 'UNREACHABLE', 'FAILED')),
    execution_duration INTERVAL,
    executed_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS dp_lab.dp_state (
    run_id BIGINT NOT NULL
        REFERENCES dp_lab.dp_run(run_id) ON DELETE CASCADE,
    state_index INTEGER NOT NULL CHECK (state_index >= 0),
    state_value BIGINT,
    is_reachable BOOLEAN NOT NULL,
    PRIMARY KEY (run_id, state_index)
);

CREATE INDEX IF NOT EXISTS idx_dp_run_problem_time
ON dp_lab.dp_run(problem_id, executed_at DESC);

CREATE INDEX IF NOT EXISTS idx_dp_state_run
ON dp_lab.dp_state(run_id, state_index);

CREATE INDEX IF NOT EXISTS idx_practice_case_problem
ON dp_lab.practice_case(problem_id);

-- ------------------------------------------------------------
-- 4. Fibonacci: bottom-up tabulation
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION dp_lab.fibonacci_tabulated(
    p_n INTEGER
)
RETURNS BIGINT
LANGUAGE plpgsql
IMMUTABLE
STRICT
AS $$
DECLARE
    dp BIGINT[];
    i INTEGER;
BEGIN
    IF p_n < 0 OR p_n > 92 THEN
        RAISE EXCEPTION
            'Fibonacci index must be between 0 and 92';
    END IF;

    dp := ARRAY_FILL(0::BIGINT, ARRAY[p_n + 1]);

    dp[1] := 0;

    IF p_n >= 1 THEN
        dp[2] := 1;
    END IF;

    FOR i IN 2..p_n LOOP
        dp[i + 1] := dp[i] + dp[i - 1];
    END LOOP;

    RETURN dp[p_n + 1];
END;
$$;

-- ------------------------------------------------------------
-- 5. Climbing stairs: bottom-up tabulation
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION dp_lab.climbing_stairs_tabulated(
    p_n INTEGER
)
RETURNS BIGINT
LANGUAGE plpgsql
IMMUTABLE
STRICT
AS $$
DECLARE
    dp BIGINT[];
    i INTEGER;
BEGIN
    IF p_n < 0 OR p_n > 92 THEN
        RAISE EXCEPTION
            'Stair count must be between 0 and 92';
    END IF;

    dp := ARRAY_FILL(0::BIGINT, ARRAY[p_n + 1]);

    dp[1] := 1;

    IF p_n >= 1 THEN
        dp[2] := 1;
    END IF;

    IF p_n >= 2 THEN
        FOR i IN 2..p_n LOOP
            dp[i + 1] := dp[i] + dp[i - 1];
        END LOOP;
    END IF;

    RETURN dp[p_n + 1];
END;
$$;

-- ------------------------------------------------------------
-- 6. Minimum Cost Climbing Stairs
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION dp_lab.minimum_cost_stairs(
    p_cost INTEGER[]
)
RETURNS BIGINT
LANGUAGE plpgsql
IMMUTABLE
STRICT
AS $$
DECLARE
    n INTEGER;
    dp BIGINT[];
    i INTEGER;
BEGIN
    n := COALESCE(array_length(p_cost, 1), 0);

    IF EXISTS (
        SELECT 1
        FROM unnest(p_cost) AS x(value)
        WHERE value IS NULL OR value < 0
    ) THEN
        RAISE EXCEPTION
            'Costs must contain non-negative integers';
    END IF;

    IF n = 0 THEN
        RETURN 0;
    END IF;

    dp := ARRAY_FILL(0::BIGINT, ARRAY[n + 1]);

    dp[1] := 0;
    dp[2] := 0;

    IF n >= 2 THEN
        FOR i IN 2..n LOOP
            dp[i + 1] := LEAST(
                dp[i] + p_cost[i],
                dp[i - 1] + p_cost[i - 1]
            );
        END LOOP;
    END IF;

    RETURN dp[n + 1];
END;
$$;

-- ------------------------------------------------------------
-- 7. House Robber
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION dp_lab.house_robber(
    p_values INTEGER[]
)
RETURNS BIGINT
LANGUAGE plpgsql
IMMUTABLE
STRICT
AS $$
DECLARE
    n INTEGER;
    dp BIGINT[];
    i INTEGER;
BEGIN
    n := COALESCE(array_length(p_values, 1), 0);

    IF EXISTS (
        SELECT 1
        FROM unnest(p_values) AS x(value)
        WHERE value IS NULL OR value < 0
    ) THEN
        RAISE EXCEPTION
            'House values must be non-negative integers';
    END IF;

    IF n = 0 THEN
        RETURN 0;
    END IF;

    dp := ARRAY_FILL(0::BIGINT, ARRAY[n + 1]);

    dp[1] := 0;
    dp[2] := p_values[1];

    IF n >= 2 THEN
        FOR i IN 2..n LOOP
            dp[i + 1] := GREATEST(
                dp[i],
                dp[i - 1] + p_values[i]
            );
        END LOOP;
    END IF;

    RETURN dp[n + 1];
END;
$$;

-- ------------------------------------------------------------
-- 8. Coin Change: minimum number of coins
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION dp_lab.coin_change_min(
    p_coins INTEGER[],
    p_amount INTEGER
)
RETURNS INTEGER
LANGUAGE plpgsql
IMMUTABLE
STRICT
AS $$
DECLARE
    dp INTEGER[];
    coin INTEGER;
    amount INTEGER;
    n INTEGER;
    unreachable INTEGER := 2147483647;
BEGIN
    IF p_amount < 0 OR p_amount > 1000000 THEN
        RAISE EXCEPTION
            'Amount must be between 0 and 1000000';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM unnest(p_coins) AS x(value)
        WHERE value IS NULL OR value <= 0
    ) THEN
        RAISE EXCEPTION
            'Coin denominations must be positive integers';
    END IF;

    IF cardinality(p_coins) = 0 THEN
        IF p_amount = 0 THEN
            RETURN 0;
        END IF;

        RETURN NULL;
    END IF;

    dp := ARRAY_FILL(
        unreachable,
        ARRAY[p_amount + 1]
    );

    -- Base state: zero amount requires zero coins.
    dp[1] := 0;

    -- Each state depends only on smaller amounts.
    FOR amount IN 1..p_amount LOOP
        FOREACH coin IN ARRAY p_coins LOOP
            IF coin <= amount
               AND dp[amount - coin + 1] <> unreachable THEN

                dp[amount + 1] := LEAST(
                    dp[amount + 1],
                    dp[amount - coin + 1] + 1
                );
            END IF;
        END LOOP;
    END LOOP;

    IF dp[p_amount + 1] = unreachable THEN
        RETURN NULL;
    END IF;

    RETURN dp[p_amount + 1];
END;
$$;

-- ------------------------------------------------------------
-- 9. Store a DP execution and all calculated states
-- ------------------------------------------------------------

CREATE OR REPLACE PROCEDURE dp_lab.record_run(
    p_problem_name VARCHAR,
    p_input_values INTEGER[],
    p_target INTEGER,
    p_result BIGINT,
    p_dp_values BIGINT[],
    p_status VARCHAR,
    p_duration INTERVAL
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_problem_id BIGINT;
    v_run_id BIGINT;
    i INTEGER;
BEGIN
    SELECT problem_id
    INTO v_problem_id
    FROM dp_lab.problem_catalog
    WHERE problem_name = p_problem_name;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Unknown DP problem: %', p_problem_name;
    END IF;

    IF p_target < 0 OR p_target >= cardinality(p_dp_values) THEN
        RAISE EXCEPTION 'Invalid target state';
    END IF;

    IF p_status NOT IN ('SUCCESS', 'UNREACHABLE', 'FAILED') THEN
        RAISE EXCEPTION 'Invalid execution status';
    END IF;

    INSERT INTO dp_lab.dp_run (
        problem_id,
        input_values,
        target_state,
        result_value,
        execution_status,
        execution_duration
    )
    VALUES (
        v_problem_id,
        COALESCE(p_input_values, '{}'),
        p_target,
        p_result,
        p_status,
        p_duration
    )
    RETURNING run_id INTO v_run_id;

    FOR i IN 1..cardinality(p_dp_values) LOOP
        INSERT INTO dp_lab.dp_state (
            run_id,
            state_index,
            state_value,
            is_reachable
        )
        VALUES (
            v_run_id,
            i - 1,
            CASE
                WHEN p_dp_values[i] = 9223372036854775807
                THEN NULL
                ELSE p_dp_values[i]
            END,
            p_dp_values[i] <> 9223372036854775807
        );
    END LOOP;
END;
$$;

-- ------------------------------------------------------------
-- 10. Recursive Fibonacci using a recursive CTE
-- ------------------------------------------------------------

WITH RECURSIVE fibonacci_states(state_index, state_value, previous_value)
AS (
    SELECT 0, 0::BIGINT, 1::BIGINT

    UNION ALL

    SELECT
        state_index + 1,
        previous_value,
        state_value + previous_value
    FROM fibonacci_states
    WHERE state_index < 10
)
SELECT
    state_index,
    state_value AS fibonacci_value
FROM fibonacci_states
ORDER BY state_index;

-- ------------------------------------------------------------
-- 11. Execute the tabulation functions
-- ------------------------------------------------------------

SELECT dp_lab.fibonacci_tabulated(10) AS fibonacci_10;

SELECT dp_lab.climbing_stairs_tabulated(8) AS stairs_8;

SELECT dp_lab.minimum_cost_stairs(
    ARRAY[10, 15, 20]
) AS minimum_climbing_cost;

SELECT dp_lab.house_robber(
    ARRAY[2, 7, 9, 3, 1]
) AS maximum_robbery;

SELECT dp_lab.coin_change_min(
    ARRAY[1, 2, 5],
    11
) AS minimum_coins;

SELECT dp_lab.coin_change_min(
    ARRAY[2, 4],
    7
) AS unreachable_amount;

-- ------------------------------------------------------------
-- 12. Validate practice cases
-- ------------------------------------------------------------

WITH evaluated AS (
    SELECT
        c.case_id,
        p.problem_name,
        c.case_description,
        c.expected_result,
        CASE p.problem_name
            WHEN 'Fibonacci'
                THEN dp_lab.fibonacci_tabulated(c.target_amount)

            WHEN 'Climbing Stairs'
                THEN dp_lab.climbing_stairs_tabulated(c.target_amount)

            WHEN 'Minimum Cost Climbing Stairs'
                THEN dp_lab.minimum_cost_stairs(c.input_values)

            WHEN 'House Robber'
                THEN dp_lab.house_robber(c.input_values)

            WHEN 'Coin Change'
                THEN dp_lab.coin_change_min(
                    c.input_values,
                    c.target_amount
                )
        END AS actual_result
    FROM dp_lab.practice_case c
    JOIN dp_lab.problem_catalog p
        ON p.problem_id = c.problem_id
)
SELECT
    case_id,
    problem_name,
    case_description,
    expected_result,
    actual_result,
    CASE
        WHEN expected_result IS NOT DISTINCT FROM actual_result
            THEN 'PASS'
        ELSE 'FAIL'
    END AS test_status
FROM evaluated
ORDER BY case_id;

-- ------------------------------------------------------------
-- 13. Execution reporting view
-- ------------------------------------------------------------

CREATE OR REPLACE VIEW dp_lab.execution_report AS
SELECT
    r.run_id,
    p.problem_name,
    r.target_state,
    r.result_value,
    r.execution_status,
    r.execution_duration,
    r.executed_at,
    COUNT(s.state_index) AS calculated_states
FROM dp_lab.dp_run r
JOIN dp_lab.problem_catalog p
    ON p.problem_id = r.problem_id
LEFT JOIN dp_lab.dp_state s
    ON s.run_id = r.run_id
GROUP BY
    r.run_id,
    p.problem_name,
    r.target_state,
    r.result_value,
    r.execution_status,
    r.execution_duration,
    r.executed_at;

-- ------------------------------------------------------------
-- 14. Aggregation and problem statistics
-- ------------------------------------------------------------

SELECT
    p.problem_name,
    COUNT(r.run_id) AS total_runs,
    COUNT(*) FILTER (
        WHERE r.execution_status = 'SUCCESS'
    ) AS successful_runs,
    COUNT(*) FILTER (
        WHERE r.execution_status = 'UNREACHABLE'
    ) AS unreachable_runs,
    AVG(
        EXTRACT(EPOCH FROM r.execution_duration) * 1000
    ) AS average_execution_ms
FROM dp_lab.problem_catalog p
LEFT JOIN dp_lab.dp_run r
    ON r.problem_id = p.problem_id
GROUP BY p.problem_id, p.problem_name
ORDER BY p.problem_name;

-- ------------------------------------------------------------
-- 15. Transactional execution example
-- ------------------------------------------------------------

BEGIN;

DO $$
DECLARE
    v_result BIGINT;
BEGIN
    v_result := dp_lab.fibonacci_tabulated(10);

    IF v_result <> 55 THEN
        RAISE EXCEPTION 'Fibonacci validation failed';
    END IF;

    RAISE NOTICE 'Transactional validation passed: %', v_result;
END;
$$;

COMMIT;

-- ------------------------------------------------------------
-- 16. Input validation examples
-- ------------------------------------------------------------

-- Valid:
SELECT dp_lab.fibonacci_tabulated(0);
SELECT dp_lab.climbing_stairs_tabulated(0);
SELECT dp_lab.minimum_cost_stairs(ARRAY[]::INTEGER[]);
SELECT dp_lab.house_robber(ARRAY[]::INTEGER[]);
SELECT dp_lab.coin_change_min(ARRAY[]::INTEGER[], 0);

-- Invalid inputs intentionally raise exceptions:
-- SELECT dp_lab.fibonacci_tabulated(-1);
-- SELECT dp_lab.coin_change_min(ARRAY[0, 2], 10);
-- SELECT dp_lab.minimum_cost_stairs(ARRAY[-5, 10]);

-- ------------------------------------------------------------
-- 17. Inspect all DP problem definitions
-- ------------------------------------------------------------

SELECT
    problem_name,
    problem_category,
    recurrence_description,
    time_complexity,
    space_complexity
FROM dp_lab.problem_catalog
ORDER BY problem_id;

-- Inspect saved runs and their state tables:
SELECT *
FROM dp_lab.execution_report
ORDER BY executed_at DESC;

-- Inspect individual DP states:
SELECT
    run_id,
    state_index,
    state_value,
    is_reachable
FROM dp_lab.dp_state
ORDER BY run_id, state_index;
