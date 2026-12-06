/*
    FRACTIONAL KNAPSACK AND 0/1 KNAPSACK
    PostgreSQL 14+

    Relational model:
      Inventory
        -> Allocation requests
        -> Allocation results
        -> Selected items
        -> Algorithm comparisons

    Algorithms:
      Fractional: greedy value-to-weight ordering.
      0/1: dynamic programming.

    The fractional implementation supports NUMERIC weights.
    The 0/1 implementation requires integral weights.

    Run in a dedicated database or development schema.
*/

BEGIN;

CREATE SCHEMA IF NOT EXISTS knapsack;

SET search_path TO knapsack, public;

-- Remove dependent objects for repeatable execution.
DROP TABLE IF EXISTS allocation_selections CASCADE;
DROP TABLE IF EXISTS allocation_runs CASCADE;
DROP TABLE IF EXISTS allocation_requests CASCADE;
DROP TABLE IF EXISTS inventory_items CASCADE;

DROP TYPE IF EXISTS allocation_algorithm CASCADE;
DROP TYPE IF EXISTS allocation_status CASCADE;

CREATE TYPE allocation_algorithm AS ENUM (
    'FRACTIONAL',
    'ZERO_ONE'
);

CREATE TYPE allocation_status AS ENUM (
    'PENDING',
    'RUNNING',
    'COMPLETED',
    'FAILED'
);

-- =====================================================
-- 1. INVENTORY
-- =====================================================

CREATE TABLE inventory_items (
    item_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    sku VARCHAR(40) NOT NULL UNIQUE,
    item_name VARCHAR(120) NOT NULL,
    item_value NUMERIC(16, 4) NOT NULL,
    item_weight NUMERIC(16, 4) NOT NULL,
    active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT positive_item_value
        CHECK (item_value > 0),

    CONSTRAINT positive_item_weight
        CHECK (item_weight > 0),

    CONSTRAINT valid_sku
        CHECK (length(trim(sku)) > 0),

    CONSTRAINT valid_item_name
        CHECK (length(trim(item_name)) > 0)
);

CREATE INDEX idx_inventory_active
    ON inventory_items(active)
    WHERE active = TRUE;

CREATE INDEX idx_inventory_ratio
    ON inventory_items(
        (item_value / item_weight) DESC
    )
    WHERE active = TRUE;

-- =====================================================
-- 2. ALLOCATION REQUESTS
-- =====================================================

CREATE TABLE allocation_requests (
    request_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    request_reference VARCHAR(60) NOT NULL UNIQUE,
    requested_by VARCHAR(100) NOT NULL,
    capacity NUMERIC(16, 4) NOT NULL,
    algorithm allocation_algorithm NOT NULL,
    status allocation_status NOT NULL DEFAULT 'PENDING',
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    completed_at TIMESTAMPTZ,

    CONSTRAINT positive_capacity
        CHECK (capacity > 0),

    CONSTRAINT valid_requester
        CHECK (length(trim(requested_by)) > 0),

    CONSTRAINT valid_completion_time
        CHECK (
            (status = 'COMPLETED' AND completed_at IS NOT NULL)
            OR
            (status <> 'COMPLETED' AND completed_at IS NULL)
        )
);

CREATE INDEX idx_requests_status
    ON allocation_requests(status, created_at DESC);

-- =====================================================
-- 3. ALLOCATION RESULTS
-- =====================================================

CREATE TABLE allocation_runs (
    run_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    request_id BIGINT NOT NULL
        REFERENCES allocation_requests(request_id)
        ON DELETE RESTRICT,

    algorithm allocation_algorithm NOT NULL,
    total_weight NUMERIC(16, 4) NOT NULL DEFAULT 0,
    total_value NUMERIC(20, 4) NOT NULL DEFAULT 0,
    remaining_capacity NUMERIC(16, 4) NOT NULL,
    execution_status allocation_status NOT NULL DEFAULT 'RUNNING',
    started_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    completed_at TIMESTAMPTZ,

    CONSTRAINT nonnegative_total_weight
        CHECK (total_weight >= 0),

    CONSTRAINT nonnegative_total_value
        CHECK (total_value >= 0),

    CONSTRAINT nonnegative_remaining
        CHECK (remaining_capacity >= 0),

    CONSTRAINT valid_run_completion
        CHECK (
            (execution_status = 'COMPLETED'
                AND completed_at IS NOT NULL)
            OR
            (execution_status <> 'COMPLETED'
                AND completed_at IS NULL)
        ),

    CONSTRAINT unique_request_algorithm
        UNIQUE(request_id, algorithm)
);

CREATE INDEX idx_runs_request
    ON allocation_runs(request_id, algorithm);

-- =====================================================
-- 4. SELECTED ITEMS
-- =====================================================

CREATE TABLE allocation_selections (
    selection_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    run_id BIGINT NOT NULL
        REFERENCES allocation_runs(run_id)
        ON DELETE CASCADE,

    item_id BIGINT NOT NULL
        REFERENCES inventory_items(item_id)
        ON DELETE RESTRICT,

    selected_weight NUMERIC(16, 4) NOT NULL,
    selected_fraction NUMERIC(12, 8) NOT NULL,
    allocated_value NUMERIC(20, 4) NOT NULL,
    recorded_ratio NUMERIC(16, 8) NOT NULL,

    CONSTRAINT positive_selected_weight
        CHECK (selected_weight > 0),

    CONSTRAINT valid_fraction
        CHECK (
            selected_fraction > 0
            AND selected_fraction <= 1
        ),

    CONSTRAINT nonnegative_allocated_value
        CHECK (allocated_value >= 0),

    CONSTRAINT nonnegative_ratio
        CHECK (recorded_ratio > 0),

    CONSTRAINT unique_item_per_run
        UNIQUE(run_id, item_id)
);

CREATE INDEX idx_selections_run
    ON allocation_selections(run_id);

CREATE INDEX idx_selections_item
    ON allocation_selections(item_id);

-- =====================================================
-- 5. SAMPLE INVENTORY
-- =====================================================

INSERT INTO inventory_items (
    sku,
    item_name,
    item_value,
    item_weight
)
VALUES
    ('SKU-GOLD', 'Gold', 60, 10),
    ('SKU-SILVER', 'Silver', 100, 20),
    ('SKU-DIAMOND', 'Diamond', 120, 30),
    ('SKU-PLATINUM', 'Platinum', 80, 40),
    ('SKU-COPPER', 'Copper', 30, 5);

-- =====================================================
-- 6. SAMPLE REQUESTS
-- =====================================================

INSERT INTO allocation_requests (
    request_reference,
    requested_by,
    capacity,
    algorithm
)
VALUES
    ('REQ-FRAC-001', 'Inventory Manager', 50, 'FRACTIONAL'),
    ('REQ-01-001', 'Inventory Manager', 50, 'ZERO_ONE'),
    ('REQ-FRAC-002', 'Operations Manager', 15, 'FRACTIONAL'),
    ('REQ-01-002', 'Operations Manager', 15, 'ZERO_ONE');

-- =====================================================
-- 7. VALUE-TO-WEIGHT RATIO VIEW
-- =====================================================

CREATE OR REPLACE VIEW inventory_value_ratios AS
SELECT
    item_id,
    sku,
    item_name,
    item_value,
    item_weight,
    item_value / item_weight AS value_weight_ratio
FROM inventory_items
WHERE active = TRUE;

-- =====================================================
-- 8. FRACTIONAL KNAPSACK FUNCTION
-- =====================================================

CREATE OR REPLACE FUNCTION calculate_fractional_knapsack(
    p_request_id BIGINT
)
RETURNS TABLE (
    selected_sku VARCHAR(40),
    selected_weight NUMERIC,
    selected_fraction NUMERIC,
    allocated_value NUMERIC,
    value_weight_ratio NUMERIC
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_capacity NUMERIC(16, 4);
    v_remaining NUMERIC(16, 4);
    v_item RECORD;
    v_selected NUMERIC(16, 4);
    v_fraction NUMERIC(12, 8);
BEGIN
    SELECT capacity
    INTO v_capacity
    FROM allocation_requests
    WHERE request_id = p_request_id
      AND algorithm = 'FRACTIONAL'
      AND status = 'PENDING'
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'Pending fractional request % not found',
            p_request_id;
    END IF;

    v_remaining := v_capacity;

    FOR v_item IN
        SELECT
            item_id,
            sku,
            item_name,
            item_value,
            item_weight,
            item_value / item_weight AS ratio
        FROM inventory_items
        WHERE active = TRUE
        ORDER BY ratio DESC, sku ASC
    LOOP
        EXIT WHEN v_remaining <= 0;

        v_selected := LEAST(
            v_remaining,
            v_item.item_weight
        );

        v_fraction := ROUND(
            v_selected / v_item.item_weight,
            8
        );

        selected_sku := v_item.sku;
        selected_weight := v_selected;
        selected_fraction := v_fraction;

        allocated_value := ROUND(
            v_item.item_value * v_fraction,
            4
        );

        value_weight_ratio := v_item.ratio;

        v_remaining := v_remaining - v_selected;

        RETURN NEXT;
    END LOOP;
END;
$$;

-- =====================================================
-- 9. ALLOCATION PROCEDURE
-- =====================================================

CREATE OR REPLACE PROCEDURE execute_fractional_allocation(
    p_request_id BIGINT
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_capacity NUMERIC(16, 4);
    v_run_id BIGINT;
    v_total_weight NUMERIC(16, 4) := 0;
    v_total_value NUMERIC(20, 4) := 0;
    v_selection RECORD;
BEGIN
    SELECT capacity
    INTO v_capacity
    FROM allocation_requests
    WHERE request_id = p_request_id
      AND algorithm = 'FRACTIONAL'
      AND status = 'PENDING'
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'Fractional request is missing or already processed';
    END IF;

    UPDATE allocation_requests
    SET status = 'RUNNING'
    WHERE request_id = p_request_id;

    INSERT INTO allocation_runs (
        request_id,
        algorithm,
        remaining_capacity,
        execution_status
    )
    VALUES (
        p_request_id,
        'FRACTIONAL',
        v_capacity,
        'RUNNING'
    )
    RETURNING run_id INTO v_run_id;

    FOR v_selection IN
        SELECT *
        FROM calculate_fractional_knapsack(p_request_id)
    LOOP
        INSERT INTO allocation_selections (
            run_id,
            item_id,
            selected_weight,
            selected_fraction,
            allocated_value,
            recorded_ratio
        )
        SELECT
            v_run_id,
            item_id,
            v_selection.selected_weight,
            v_selection.selected_fraction,
            v_selection.allocated_value,
            v_selection.value_weight_ratio
        FROM inventory_items
        WHERE sku = v_selection.selected_sku;

        v_total_weight :=
            v_total_weight + v_selection.selected_weight;

        v_total_value :=
            v_total_value + v_selection.allocated_value;
    END LOOP;

    IF v_total_weight > v_capacity THEN
        RAISE EXCEPTION
            'Capacity constraint violated';
    END IF;

    UPDATE allocation_runs
    SET
        total_weight = v_total_weight,
        total_value = v_total_value,
        remaining_capacity = v_capacity - v_total_weight,
        execution_status = 'COMPLETED',
        completed_at = CURRENT_TIMESTAMP
    WHERE run_id = v_run_id;

    UPDATE allocation_requests
    SET
        status = 'COMPLETED',
        completed_at = CURRENT_TIMESTAMP
    WHERE request_id = p_request_id;

EXCEPTION
    WHEN OTHERS THEN
        RAISE;
END;
$$;

-- =====================================================
-- 10. INTEGRITY TRIGGER
-- =====================================================

CREATE OR REPLACE FUNCTION enforce_selection_capacity()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_algorithm allocation_algorithm;
    v_capacity NUMERIC(16, 4);
    v_item_weight NUMERIC(16, 4);
    v_item_value NUMERIC(16, 4);
    v_current_weight NUMERIC(16, 4);
BEGIN
    SELECT
        r.algorithm,
        r.capacity
    INTO
        v_algorithm,
        v_capacity
    FROM allocation_runs ar
    JOIN allocation_requests r
      ON r.request_id = ar.request_id
    WHERE ar.run_id = NEW.run_id
    FOR UPDATE OF ar;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Allocation run does not exist';
    END IF;

    SELECT item_weight, item_value
    INTO v_item_weight, v_item_value
    FROM inventory_items
    WHERE item_id = NEW.item_id
      AND active = TRUE;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'Selected inventory item is unavailable';
    END IF;

    IF v_algorithm = 'ZERO_ONE'
       AND NEW.selected_fraction <> 1 THEN
        RAISE EXCEPTION
            '0/1 allocation cannot select fractional items';
    END IF;

    IF ABS(
        NEW.selected_weight -
        (v_item_weight * NEW.selected_fraction)
    ) > 0.0001 THEN
        RAISE EXCEPTION
            'Selected weight and fraction are inconsistent';
    END IF;

    IF ABS(
        NEW.allocated_value -
        (v_item_value * NEW.selected_fraction)
    ) > 0.0001 THEN
        RAISE EXCEPTION
            'Allocated value is inconsistent';
    END IF;

    IF ABS(
        NEW.recorded_ratio -
        (v_item_value / v_item_weight)
    ) > 0.0001 THEN
        RAISE EXCEPTION
            'Recorded value-to-weight ratio is inconsistent';
    END IF;

    SELECT COALESCE(SUM(selected_weight), 0)
    INTO v_current_weight
    FROM allocation_selections
    WHERE run_id = NEW.run_id;

    IF v_current_weight + NEW.selected_weight > v_capacity THEN
        RAISE EXCEPTION
            'Allocation exceeds available capacity';
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_enforce_selection_capacity
BEFORE INSERT OR UPDATE
ON allocation_selections
FOR EACH ROW
EXECUTE FUNCTION enforce_selection_capacity();

-- =====================================================
-- 11. FRACTIONAL ALLOCATION EXECUTION
-- =====================================================

DO $$
DECLARE
    v_request_id BIGINT;
BEGIN
    SELECT request_id
    INTO v_request_id
    FROM allocation_requests
    WHERE request_reference = 'REQ-FRAC-001';

    CALL execute_fractional_allocation(v_request_id);
END;
$$;

-- =====================================================
-- 12. 0/1 DYNAMIC PROGRAMMING
-- =====================================================

CREATE OR REPLACE FUNCTION calculate_zero_one_knapsack(
    p_request_id BIGINT
)
RETURNS TABLE (
    selected_sku VARCHAR(40),
    selected_weight NUMERIC,
    selected_fraction NUMERIC,
    allocated_value NUMERIC,
    value_weight_ratio NUMERIC
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_capacity INTEGER;
    v_items RECORD;
    v_count INTEGER := 0;
    v_i INTEGER;
    v_c INTEGER;
    v_weight INTEGER;
    v_value NUMERIC;
    v_dp NUMERIC[];
    v_take BOOLEAN[];
    v_selected RECORD;
BEGIN
    SELECT capacity::INTEGER
    INTO v_capacity
    FROM allocation_requests
    WHERE request_id = p_request_id
      AND algorithm = 'ZERO_ONE'
      AND status = 'PENDING'
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'Pending 0/1 request % not found',
            p_request_id;
    END IF;

    IF v_capacity > 10000 THEN
        RAISE EXCEPTION
            'Capacity exceeds configured SQL DP limit';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM inventory_items
        WHERE active = TRUE
          AND item_weight <> TRUNC(item_weight)
    ) THEN
        RAISE EXCEPTION
            '0/1 algorithm requires integer item weights';
    END IF;

    SELECT COUNT(*)::INTEGER
    INTO v_count
    FROM inventory_items
    WHERE active = TRUE;

    IF v_count = 0 THEN
        RAISE EXCEPTION 'No active inventory items';
    END IF;

    CREATE TEMP TABLE IF NOT EXISTS knapsack_work_items (
        position INTEGER PRIMARY KEY,
        item_id BIGINT NOT NULL,
        sku VARCHAR(40) NOT NULL,
        item_weight INTEGER NOT NULL,
        item_value NUMERIC NOT NULL,
        ratio NUMERIC NOT NULL
    ) ON COMMIT DROP;

    TRUNCATE knapsack_work_items;

    INSERT INTO knapsack_work_items
    SELECT
        ROW_NUMBER() OVER (ORDER BY sku)::INTEGER,
        item_id,
        sku,
        item_weight::INTEGER,
        item_value,
        item_value / item_weight
    FROM inventory_items
    WHERE active = TRUE;

    v_count := (
        SELECT COUNT(*)::INTEGER
        FROM knapsack_work_items
    );

    v_dp := array_fill(
        0::NUMERIC,
        ARRAY[v_capacity + 1]
    );

    v_take := array_fill(
        FALSE,
        ARRAY[v_count * (v_capacity + 1)]
    );

    -- Descending capacity prevents item reuse.
    FOR v_i IN 1..v_count LOOP
        SELECT item_weight, item_value
        INTO v_weight, v_value
        FROM knapsack_work_items
        WHERE position = v_i;

        FOR v_c IN REVERSE v_capacity..v_weight LOOP
            IF v_dp[v_c - v_weight + 1] + v_value
                > v_dp[v_c + 1] THEN

                v_dp[v_c + 1] :=
                    v_dp[v_c - v_weight + 1] + v_value;

                v_take[
                    (v_i - 1) * (v_capacity + 1) + v_c + 1
                ] := TRUE;
            END IF;
        END LOOP;
    END LOOP;

    v_c := v_capacity;

    FOR v_i IN REVERSE v_count..1 LOOP
        IF v_take[
            (v_i - 1) * (v_capacity + 1) + v_c + 1
        ] THEN

            SELECT *
            INTO v_selected
            FROM knapsack_work_items
            WHERE position = v_i;

            selected_sku := v_selected.sku;
            selected_weight := v_selected.item_weight;
            selected_fraction := 1;
            allocated_value := v_selected.item_value;
            value_weight_ratio := v_selected.ratio;

            v_c := v_c - v_selected.item_weight;

            RETURN NEXT;
        END IF;
    END LOOP;
END;
$$;

-- =====================================================
-- 13. 0/1 EXECUTION
-- =====================================================

CREATE OR REPLACE PROCEDURE execute_zero_one_allocation(
    p_request_id BIGINT
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_capacity NUMERIC(16, 4);
    v_run_id BIGINT;
    v_total_weight NUMERIC(16, 4) := 0;
    v_total_value NUMERIC(20, 4) := 0;
    v_selection RECORD;
BEGIN
    SELECT capacity
    INTO v_capacity
    FROM allocation_requests
    WHERE request_id = p_request_id
      AND algorithm = 'ZERO_ONE'
      AND status = 'PENDING'
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            '0/1 request is missing or already processed';
    END IF;

    UPDATE allocation_requests
    SET status = 'RUNNING'
    WHERE request_id = p_request_id;

    INSERT INTO allocation_runs (
        request_id,
        algorithm,
        remaining_capacity,
        execution_status
    )
    VALUES (
        p_request_id,
        'ZERO_ONE',
        v_capacity,
        'RUNNING'
    )
    RETURNING run_id INTO v_run_id;

    FOR v_selection IN
        SELECT *
        FROM calculate_zero_one_knapsack(p_request_id)
    LOOP
        INSERT INTO allocation_selections (
            run_id,
            item_id,
            selected_weight,
            selected_fraction,
            allocated_value,
            recorded_ratio
        )
        SELECT
            v_run_id,
            item_id,
            v_selection.selected_weight,
            1,
            v_selection.allocated_value,
            v_selection.value_weight_ratio
        FROM inventory_items
        WHERE sku = v_selection.selected_sku;

        v_total_weight :=
            v_total_weight + v_selection.selected_weight;

        v_total_value :=
            v_total_value + v_selection.allocated_value;
    END LOOP;

    UPDATE allocation_runs
    SET
        total_weight = v_total_weight,
        total_value = v_total_value,
        remaining_capacity = v_capacity - v_total_weight,
        execution_status = 'COMPLETED',
        completed_at = CURRENT_TIMESTAMP
    WHERE run_id = v_run_id;

    UPDATE allocation_requests
    SET
        status = 'COMPLETED',
        completed_at = CURRENT_TIMESTAMP
    WHERE request_id = p_request_id;
END;
$$;

DO $$
DECLARE
    v_request_id BIGINT;
BEGIN
    SELECT request_id
    INTO v_request_id
    FROM allocation_requests
    WHERE request_reference = 'REQ-01-001';

    CALL execute_zero_one_allocation(v_request_id);
END;
$$;

-- =====================================================
-- 14. RETRIEVAL AND REPORTING
-- =====================================================

-- Inventory sorted by value-to-weight ratio.
SELECT
    sku,
    item_name,
    item_value,
    item_weight,
    ROUND(value_weight_ratio, 4) AS ratio
FROM inventory_value_ratios
ORDER BY value_weight_ratio DESC, sku;

-- Allocation result comparison.
SELECT
    r.request_reference,
    ar.algorithm,
    ar.total_weight,
    ar.total_value,
    ar.remaining_capacity,
    ar.execution_status
FROM allocation_runs ar
JOIN allocation_requests r
    ON r.request_id = ar.request_id
ORDER BY r.request_reference;

-- Selected items and fractions.
SELECT
    r.request_reference,
    ar.algorithm,
    i.sku,
    i.item_name,
    s.selected_weight,
    s.selected_fraction,
    s.allocated_value,
    s.recorded_ratio
FROM allocation_selections s
JOIN allocation_runs ar
    ON ar.run_id = s.run_id
JOIN allocation_requests r
    ON r.request_id = ar.request_id
JOIN inventory_items i
    ON i.item_id = s.item_id
ORDER BY
    r.request_reference,
    s.recorded_ratio DESC;

-- Aggregate algorithm performance.
SELECT
    ar.algorithm,
    COUNT(*) AS completed_runs,
    ROUND(AVG(ar.total_value), 4) AS average_value,
    ROUND(MAX(ar.total_value), 4) AS maximum_value,
    ROUND(AVG(ar.total_weight), 4) AS average_weight
FROM allocation_runs ar
WHERE ar.execution_status = 'COMPLETED'
GROUP BY ar.algorithm;

-- Fractional versus 0/1 comparison for capacity 50.
WITH comparison AS (
    SELECT
        r.request_reference,
        ar.algorithm,
        ar.total_value
    FROM allocation_runs ar
    JOIN allocation_requests r
      ON r.request_id = ar.request_id
    WHERE r.request_reference IN (
        'REQ-FRAC-001',
        'REQ-01-001'
    )
)
SELECT
    MAX(total_value) FILTER (
        WHERE algorithm = 'FRACTIONAL'
    ) AS fractional_value,
    MAX(total_value) FILTER (
        WHERE algorithm = 'ZERO_ONE'
    ) AS zero_one_value,
    MAX(total_value) FILTER (
        WHERE algorithm = 'FRACTIONAL'
    )
    -
    MAX(total_value) FILTER (
        WHERE algorithm = 'ZERO_ONE'
    ) AS fractional_advantage
FROM comparison;

-- =====================================================
-- 15. VALIDATION QUERIES
-- =====================================================

-- Detect capacity violations.
SELECT
    ar.run_id,
    r.capacity,
    ar.total_weight
FROM allocation_runs ar
JOIN allocation_requests r
    ON r.request_id = ar.request_id
WHERE ar.total_weight > r.capacity;

-- Detect invalid 0/1 fractions.
SELECT
    ar.run_id,
    s.item_id,
    s.selected_fraction
FROM allocation_selections s
JOIN allocation_runs ar
    ON ar.run_id = s.run_id
WHERE ar.algorithm = 'ZERO_ONE'
  AND s.selected_fraction <> 1;

-- Verify that stored totals match selected lines.
SELECT
    ar.run_id,
    ar.total_value,
    SUM(s.allocated_value) AS calculated_value
FROM allocation_runs ar
LEFT JOIN allocation_selections s
    ON s.run_id = ar.run_id
GROUP BY ar.run_id, ar.total_value
HAVING ABS(
    ar.total_value - COALESCE(SUM(s.allocated_value), 0)
) > 0.0001;

-- =====================================================
-- 16. FAILURE CASE: INVALID CAPACITY
-- =====================================================

-- The following statement is intentionally commented out.
-- Uncomment to verify CHECK constraint enforcement.
--
-- INSERT INTO allocation_requests (
--     request_reference, requested_by, capacity, algorithm
-- )
-- VALUES ('INVALID-001', 'Tester', -10, 'FRACTIONAL');

-- =====================================================
-- 17. ADDITIONAL REPORT
-- =====================================================

CREATE OR REPLACE VIEW allocation_performance_report AS
SELECT
    r.request_reference,
    r.requested_by,
    r.capacity,
    ar.algorithm,
    ar.total_weight,
    ar.total_value,
    ar.remaining_capacity,
    CASE
        WHEN r.capacity = 0 THEN 0
        ELSE ROUND(
            ar.total_weight / r.capacity * 100,
            2
        )
    END AS capacity_utilization_percentage,
    ar.started_at,
    ar.completed_at
FROM allocation_requests r
JOIN allocation_runs ar
    ON ar.request_id = r.request_id;

SELECT *
FROM allocation_performance_report
ORDER BY request_reference;

COMMIT;
