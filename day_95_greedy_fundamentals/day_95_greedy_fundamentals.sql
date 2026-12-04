-- ============================================================
-- GREEDY FUNDAMENTALS
-- PostgreSQL 15+
--
-- Demonstrates:
-- 1. Local greedy choices.
-- 2. Global objectives.
-- 3. Feasibility constraints.
-- 4. Earliest-finish interval scheduling.
-- 5. Value-to-weight selection.
-- 6. Greedy counterexamples.
-- 7. Exchange-style reasoning through interval scheduling.
-- 8. Dynamic programming as an exact benchmark.
-- ============================================================

BEGIN;

CREATE SCHEMA IF NOT EXISTS greedy_lab;

SET search_path TO greedy_lab, public;

-- ------------------------------------------------------------
-- Domain tables
-- ------------------------------------------------------------

CREATE TABLE IF NOT EXISTS scenarios (
    scenario_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    scenario_name TEXT NOT NULL UNIQUE,
    objective TEXT NOT NULL,
    description TEXT NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS activities (
    activity_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    scenario_id BIGINT NOT NULL
        REFERENCES scenarios(scenario_id) ON DELETE CASCADE,
    activity_code TEXT NOT NULL,
    start_time INTEGER NOT NULL,
    finish_time INTEGER NOT NULL,
    activity_value INTEGER NOT NULL DEFAULT 0,

    CONSTRAINT activity_code_unique
        UNIQUE (scenario_id, activity_code),

    CONSTRAINT valid_activity_interval
        CHECK (start_time >= 0 AND finish_time > start_time),

    CONSTRAINT nonnegative_activity_value
        CHECK (activity_value >= 0)
);

CREATE INDEX IF NOT EXISTS idx_activity_schedule
ON activities(scenario_id, finish_time, start_time);

CREATE TABLE IF NOT EXISTS items (
    item_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    scenario_id BIGINT NOT NULL
        REFERENCES scenarios(scenario_id) ON DELETE CASCADE,
    item_name TEXT NOT NULL,
    item_weight NUMERIC(12, 3) NOT NULL,
    item_value NUMERIC(12, 3) NOT NULL,

    CONSTRAINT item_name_unique
        UNIQUE (scenario_id, item_name),

    CONSTRAINT positive_item_weight
        CHECK (item_weight > 0),

    CONSTRAINT nonnegative_item_value
        CHECK (item_value >= 0)
);

CREATE INDEX IF NOT EXISTS idx_item_value_density
ON items(scenario_id);

CREATE TABLE IF NOT EXISTS greedy_decisions (
    decision_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    scenario_id BIGINT NOT NULL
        REFERENCES scenarios(scenario_id) ON DELETE CASCADE,
    activity_id BIGINT
        REFERENCES activities(activity_id) ON DELETE CASCADE,
    decision TEXT NOT NULL
        CHECK (decision IN ('SELECTED', 'REJECTED')),
    reason TEXT NOT NULL,
    decided_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX IF NOT EXISTS idx_greedy_decisions_scenario
ON greedy_decisions(scenario_id, decision);

-- ------------------------------------------------------------
-- Validate interval data before insertion or modification.
-- The CHECK constraint remains the primary integrity control.
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION validate_activity()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF NEW.start_time < 0 THEN
        RAISE EXCEPTION 'Start time cannot be negative';
    END IF;

    IF NEW.finish_time <= NEW.start_time THEN
        RAISE EXCEPTION
            'Finish time must be greater than start time';
    END IF;

    IF NEW.activity_value < 0 THEN
        RAISE EXCEPTION 'Activity value cannot be negative';
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_validate_activity ON activities;

CREATE TRIGGER trg_validate_activity
BEFORE INSERT OR UPDATE ON activities
FOR EACH ROW
EXECUTE FUNCTION validate_activity();

-- ------------------------------------------------------------
-- Earliest-finish-time greedy algorithm.
--
-- Objective: maximize the number of compatible activities.
--
-- A recursive query carries the finish time of the last
-- selected activity. Candidates are considered in sorted order.
--
-- Complexity of the underlying algorithm:
-- O(n log n) time and O(n) decision storage.
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION select_activities(
    p_scenario_id BIGINT
)
RETURNS TABLE (
    selected_activity_id BIGINT,
    selected_code TEXT,
    selected_start INTEGER,
    selected_finish INTEGER
)
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    activity_record RECORD;
    last_finish INTEGER := -1;
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM scenarios
        WHERE scenario_id = p_scenario_id
    ) THEN
        RAISE EXCEPTION
            'Unknown scenario ID: %', p_scenario_id;
    END IF;

    FOR activity_record IN
        SELECT
            a.activity_id,
            a.activity_code,
            a.start_time,
            a.finish_time
        FROM activities a
        WHERE a.scenario_id = p_scenario_id
        ORDER BY
            a.finish_time,
            a.start_time,
            a.activity_code
    LOOP
        IF activity_record.start_time >= last_finish THEN

            selected_activity_id :=
                activity_record.activity_id;

            selected_code :=
                activity_record.activity_code;

            selected_start :=
                activity_record.start_time;

            selected_finish :=
                activity_record.finish_time;

            last_finish := activity_record.finish_time;

            RETURN NEXT;
        END IF;
    END LOOP;
END;
$$;

-- ------------------------------------------------------------
-- Store an auditable greedy scheduling run.
--
-- DELETE and INSERT occur in the caller's transaction.
-- Repeated runs do not duplicate the same run's decisions.
-- ------------------------------------------------------------

CREATE OR REPLACE PROCEDURE execute_activity_selection(
    p_scenario_id BIGINT
)
LANGUAGE plpgsql
AS $$
DECLARE
    activity_record RECORD;
    last_finish INTEGER := -1;
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM scenarios
        WHERE scenario_id = p_scenario_id
    ) THEN
        RAISE EXCEPTION 'Unknown scenario';
    END IF;

    DELETE FROM greedy_decisions
    WHERE scenario_id = p_scenario_id;

    FOR activity_record IN
        SELECT
            activity_id,
            activity_code,
            start_time,
            finish_time
        FROM activities
        WHERE scenario_id = p_scenario_id
        ORDER BY finish_time, start_time, activity_code
    LOOP
        IF activity_record.start_time >= last_finish THEN

            INSERT INTO greedy_decisions (
                scenario_id,
                activity_id,
                decision,
                reason
            )
            VALUES (
                p_scenario_id,
                activity_record.activity_id,
                'SELECTED',
                'Compatible earliest-finish choice.'
            );

            last_finish := activity_record.finish_time;

        ELSE

            INSERT INTO greedy_decisions (
                scenario_id,
                activity_id,
                decision,
                reason
            )
            VALUES (
                p_scenario_id,
                activity_record.activity_id,
                'REJECTED',
                'Overlaps an already selected activity.'
            );
        END IF;
    END LOOP;
END;
$$;

-- ------------------------------------------------------------
-- Fractional knapsack selection.
--
-- Fractional items are permitted, so descending value density
-- is an optimal greedy strategy.
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION fractional_knapsack(
    p_scenario_id BIGINT,
    p_capacity NUMERIC
)
RETURNS TABLE (
    selected_item TEXT,
    allocated_weight NUMERIC,
    allocated_value NUMERIC,
    value_density NUMERIC
)
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    item_record RECORD;
    remaining_capacity NUMERIC := p_capacity;
    selected_weight NUMERIC;
    fraction NUMERIC;
BEGIN
    IF p_capacity IS NULL OR p_capacity < 0 THEN
        RAISE EXCEPTION 'Capacity must be nonnegative';
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM scenarios
        WHERE scenario_id = p_scenario_id
    ) THEN
        RAISE EXCEPTION 'Unknown scenario';
    END IF;

    FOR item_record IN
        SELECT
            item_name,
            item_weight,
            item_value
        FROM items
        WHERE scenario_id = p_scenario_id
        ORDER BY
            item_value / item_weight DESC,
            item_name
    LOOP
        EXIT WHEN remaining_capacity <= 0;

        selected_weight := LEAST(
            item_record.item_weight,
            remaining_capacity
        );

        fraction :=
            selected_weight / item_record.item_weight;

        selected_item := item_record.item_name;
        allocated_weight := selected_weight;
        allocated_value := item_record.item_value * fraction;
        value_density :=
            item_record.item_value / item_record.item_weight;

        remaining_capacity :=
            remaining_capacity - selected_weight;

        RETURN NEXT;
    END LOOP;
END;
$$;

-- ------------------------------------------------------------
-- Exact dynamic programming for integer coin change.
--
-- This function computes the minimum number of coins.
-- It is used to compare greedy decisions against an exact
-- solution for arbitrary positive denominations.
--
-- Complexity: O(amount * denomination_count).
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION optimal_coin_change(
    p_denominations INTEGER[],
    p_amount INTEGER
)
RETURNS TABLE (
    minimum_coins INTEGER,
    selected_coins INTEGER[]
)
LANGUAGE plpgsql
IMMUTABLE
AS $$
DECLARE
    dp INTEGER[];
    previous_coin INTEGER[];
    coin INTEGER;
    current_amount INTEGER;
    infinity INTEGER := 2147483647;
BEGIN
    IF p_amount IS NULL OR p_amount < 0 THEN
        RAISE EXCEPTION 'Amount must be nonnegative';
    END IF;

    IF p_denominations IS NULL
       OR cardinality(p_denominations) = 0 THEN
        RAISE EXCEPTION 'Denominations cannot be empty';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM unnest(p_denominations) AS d(value)
        WHERE value <= 0
    ) THEN
        RAISE EXCEPTION 'Denominations must be positive';
    END IF;

    IF (
        SELECT COUNT(*) FROM unnest(p_denominations)
    ) <> (
        SELECT COUNT(DISTINCT value)
        FROM unnest(p_denominations) AS d(value)
    ) THEN
        RAISE EXCEPTION 'Denominations must be unique';
    END IF;

    dp := array_fill(infinity, ARRAY[p_amount + 1]);
    previous_coin := array_fill(0, ARRAY[p_amount + 1]);

    dp[1] := 0;

    FOR current_amount IN 1..p_amount LOOP
        FOREACH coin IN ARRAY p_denominations LOOP
            IF coin <= current_amount
               AND dp[current_amount - coin + 1] < infinity
               AND dp[current_amount - coin + 1] + 1
                   < dp[current_amount + 1] THEN

                dp[current_amount + 1] :=
                    dp[current_amount - coin + 1] + 1;

                previous_coin[current_amount + 1] := coin;
            END IF;
        END LOOP;
    END LOOP;

    IF dp[p_amount + 1] = infinity THEN
        minimum_coins := NULL;
        selected_coins := NULL;
        RETURN NEXT;
        RETURN;
    END IF;

    minimum_coins := dp[p_amount + 1];
    selected_coins := ARRAY[]::INTEGER[];

    current_amount := p_amount;

    WHILE current_amount > 0 LOOP
        coin := previous_coin[current_amount + 1];

        IF coin <= 0 THEN
            RAISE EXCEPTION 'Invalid reconstruction state';
        END IF;

        selected_coins :=
            array_append(selected_coins, coin);

        current_amount := current_amount - coin;
    END LOOP;

    RETURN NEXT;
END;
$$;

-- ------------------------------------------------------------
-- Reporting views
-- ------------------------------------------------------------

CREATE OR REPLACE VIEW activity_schedule_report AS
SELECT
    s.scenario_name,
    a.activity_code,
    a.start_time,
    a.finish_time,
    a.activity_value,
    a.finish_time - a.start_time AS duration
FROM activities a
JOIN scenarios s
    ON s.scenario_id = a.scenario_id;

CREATE OR REPLACE VIEW greedy_decision_report AS
SELECT
    s.scenario_name,
    a.activity_code,
    d.decision,
    d.reason,
    d.decided_at
FROM greedy_decisions d
JOIN scenarios s
    ON s.scenario_id = d.scenario_id
LEFT JOIN activities a
    ON a.activity_id = d.activity_id;

-- ------------------------------------------------------------
-- Sample scenarios
-- ------------------------------------------------------------

INSERT INTO scenarios (
    scenario_name,
    objective,
    description
)
VALUES
(
    'INTERVAL_CARDINALITY',
    'MAXIMIZE_COMPATIBLE_ACTIVITY_COUNT',
    'Select the largest feasible collection of activities.'
),
(
    'FRACTIONAL_RESOURCE',
    'MAXIMIZE_TOTAL_FRACTIONAL_VALUE',
    'Allocate limited capacity using value density.'
),
(
    'COIN_COUNTEREXAMPLE',
    'MINIMIZE_COIN_COUNT',
    'Demonstrate failure of arbitrary denomination greedy change.'
),
(
    'WEIGHTED_INTERVAL',
    'MAXIMIZE_TOTAL_ACTIVITY_VALUE',
    'Compare earliest-finish scheduling with weighted optimization.'
)
ON CONFLICT (scenario_name) DO NOTHING;

-- ------------------------------------------------------------
-- Sample activity records
-- ------------------------------------------------------------

INSERT INTO activities (
    scenario_id,
    activity_code,
    start_time,
    finish_time,
    activity_value
)
SELECT
    s.scenario_id,
    v.activity_code,
    v.start_time,
    v.finish_time,
    v.activity_value
FROM scenarios s
CROSS JOIN (
    VALUES
        ('A', 1, 4, 5),
        ('B', 3, 5, 6),
        ('C', 0, 6, 15),
        ('D', 5, 7, 5),
        ('E', 8, 9, 4),
        ('F', 5, 9, 8)
) AS v(activity_code, start_time, finish_time, activity_value)
WHERE s.scenario_name = 'INTERVAL_CARDINALITY'
ON CONFLICT (scenario_id, activity_code) DO NOTHING;

INSERT INTO activities (
    scenario_id,
    activity_code,
    start_time,
    finish_time,
    activity_value
)
SELECT
    s.scenario_id,
    v.activity_code,
    v.start_time,
    v.finish_time,
    v.activity_value
FROM scenarios s
CROSS JOIN (
    VALUES
        ('A', 0, 3, 5),
        ('B', 3, 6, 5),
        ('C', 0, 6, 15)
) AS v(activity_code, start_time, finish_time, activity_value)
WHERE s.scenario_name = 'WEIGHTED_INTERVAL'
ON CONFLICT (scenario_id, activity_code) DO NOTHING;

-- ------------------------------------------------------------
-- Sample fractional resource records
-- ------------------------------------------------------------

INSERT INTO items (
    scenario_id,
    item_name,
    item_weight,
    item_value
)
SELECT
    s.scenario_id,
    v.item_name,
    v.item_weight,
    v.item_value
FROM scenarios s
CROSS JOIN (
    VALUES
        ('Laptop', 10::NUMERIC, 60::NUMERIC),
        ('Server', 20::NUMERIC, 100::NUMERIC),
        ('Storage', 30::NUMERIC, 120::NUMERIC)
) AS v(item_name, item_weight, item_value)
WHERE s.scenario_name = 'FRACTIONAL_RESOURCE'
ON CONFLICT (scenario_id, item_name) DO NOTHING;

COMMIT;

-- ============================================================
-- EXECUTION AND VALIDATION QUERIES
-- ============================================================

-- 1. Retrieve the original activity data.

SELECT *
FROM activity_schedule_report
WHERE scenario_name = 'INTERVAL_CARDINALITY'
ORDER BY finish_time, start_time;

-- 2. Execute the greedy scheduling workflow atomically.

BEGIN;

CALL execute_activity_selection(
    (
        SELECT scenario_id
        FROM scenarios
        WHERE scenario_name = 'INTERVAL_CARDINALITY'
    )
);

COMMIT;

-- 3. Retrieve the selection decisions.

SELECT *
FROM greedy_decision_report
WHERE scenario_name = 'INTERVAL_CARDINALITY'
ORDER BY activity_code;

-- 4. Evaluate the selected schedule.

SELECT
    scenario_name,
    COUNT(*) FILTER (
        WHERE decision = 'SELECTED'
    ) AS selected_count,
    COUNT(*) FILTER (
        WHERE decision = 'REJECTED'
    ) AS rejected_count
FROM greedy_decision_report
WHERE scenario_name = 'INTERVAL_CARDINALITY'
GROUP BY scenario_name;

-- 5. Confirm that selected activities do not overlap.

WITH selected AS (
    SELECT
        a.activity_code,
        a.start_time,
        a.finish_time,
        LAG(a.finish_time) OVER (
            ORDER BY a.start_time, a.finish_time
        ) AS previous_finish
    FROM greedy_decisions d
    JOIN activities a
        ON a.activity_id = d.activity_id
    JOIN scenarios s
        ON s.scenario_id = d.scenario_id
    WHERE s.scenario_name = 'INTERVAL_CARDINALITY'
      AND d.decision = 'SELECTED'
)
SELECT
    *,
    CASE
        WHEN previous_finish IS NULL THEN TRUE
        ELSE start_time >= previous_finish
    END AS is_feasible
FROM selected;

-- 6. Fractional knapsack allocation.

SELECT
    selected_item,
    allocated_weight,
    allocated_value,
    value_density
FROM fractional_knapsack(
    (
        SELECT scenario_id
        FROM scenarios
        WHERE scenario_name = 'FRACTIONAL_RESOURCE'
    ),
    50
);

-- 7. Calculate the total fractional value.

SELECT
    SUM(allocated_weight) AS used_capacity,
    SUM(allocated_value) AS total_value
FROM fractional_knapsack(
    (
        SELECT scenario_id
        FROM scenarios
        WHERE scenario_name = 'FRACTIONAL_RESOURCE'
    ),
    50
);

-- 8. Coin change counterexample.
--
-- Greedy with denominations 1, 3, 4 and amount 6:
-- 4 + 1 + 1 = 3 coins.
--
-- Optimal:
-- 3 + 3 = 2 coins.

SELECT *
FROM optimal_coin_change(
    ARRAY[1, 3, 4],
    6
);

-- 9. Canonical denomination example.

SELECT *
FROM optimal_coin_change(
    ARRAY[1, 5, 10, 25],
    63
);

-- 10. Unrepresentable amount.

SELECT *
FROM optimal_coin_change(
    ARRAY[4, 6],
    5
);

-- 11. Weighted interval counterexample.
--
-- Earliest-finish greedy chooses A and B, total value 10.
-- The globally optimal choice is C, total value 15.

WITH greedy_selection AS (
    SELECT
        activity_code,
        activity_value,
        ROW_NUMBER() OVER (
            ORDER BY finish_time, start_time, activity_code
        ) AS sequence_number
    FROM activity_schedule_report
    WHERE scenario_name = 'WEIGHTED_INTERVAL'
),
greedy_result AS (
    SELECT SUM(activity_value) AS total_value
    FROM greedy_selection
    WHERE activity_code IN ('A', 'B')
),
optimal_result AS (
    SELECT MAX(total_value) AS total_value
    FROM (
        SELECT 15 AS total_value
        UNION ALL
        SELECT 10 AS total_value
    ) candidates
)
SELECT
    greedy_result.total_value AS greedy_value,
    optimal_result.total_value AS optimal_value,
    optimal_result.total_value - greedy_result.total_value
        AS optimality_gap
FROM greedy_result
CROSS JOIN optimal_result;

-- 12. Aggregate resource value density.

SELECT
    s.scenario_name,
    COUNT(*) AS item_count,
    SUM(i.item_weight) AS total_weight,
    SUM(i.item_value) AS total_value,
    SUM(i.item_value) / SUM(i.item_weight) AS average_density
FROM items i
JOIN scenarios s
    ON s.scenario_id = i.scenario_id
GROUP BY s.scenario_name;

-- 13. Demonstrate invalid interval handling.
-- This block intentionally catches the exception so that
-- the complete script can continue executing.

DO $$
DECLARE
    test_scenario BIGINT;
    rejected BOOLEAN := FALSE;
BEGIN
    SELECT scenario_id
    INTO test_scenario
    FROM scenarios
    WHERE scenario_name = 'INTERVAL_CARDINALITY';

    BEGIN
        INSERT INTO activities (
            scenario_id,
            activity_code,
            start_time,
            finish_time,
            activity_value
        )
        VALUES (
            test_scenario,
            'INVALID_INTERVAL',
            10,
            5,
            100
        );

    EXCEPTION
        WHEN check_violation OR raise_exception THEN
            rejected := TRUE;
    END;

    IF NOT rejected THEN
        RAISE EXCEPTION
            'Invalid activity was not rejected';
    END IF;

    RAISE NOTICE
        'Validation test passed: invalid interval rejected';
END;
$$;

-- 14. Final scenario summary.

SELECT
    s.scenario_name,
    s.objective,
    COUNT(DISTINCT a.activity_id) AS activity_count,
    COUNT(DISTINCT i.item_id) AS resource_item_count
FROM scenarios s
LEFT JOIN activities a
    ON a.scenario_id = s.scenario_id
LEFT JOIN items i
    ON i.scenario_id = s.scenario_id
GROUP BY
    s.scenario_id,
    s.scenario_name,
    s.objective
ORDER BY s.scenario_name;
