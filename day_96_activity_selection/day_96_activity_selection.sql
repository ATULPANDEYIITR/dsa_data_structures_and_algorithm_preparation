-- ============================================================
-- ACTIVITY SELECTION AND INTERVAL SCHEDULING
-- PostgreSQL implementation
--
-- Interval convention: [start_time, end_time)
-- Activities can touch at their boundaries.
-- Optimization objective: maximize selected activity count.
-- ============================================================

BEGIN;

CREATE SCHEMA IF NOT EXISTS activity_selection;

SET search_path TO activity_selection, public;

-- ------------------------------------------------------------
-- 1. ACTIVITY MASTER DATA
-- ------------------------------------------------------------

CREATE TABLE IF NOT EXISTS activities (
    activity_id       VARCHAR(30) PRIMARY KEY,
    activity_name     VARCHAR(150) NOT NULL,
    start_time        NUMERIC(12, 2) NOT NULL,
    end_time          NUMERIC(12, 2) NOT NULL,
    category          VARCHAR(50) NOT NULL DEFAULT 'GENERAL',
    priority_label    VARCHAR(20) NOT NULL DEFAULT 'NORMAL',
    created_at        TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT valid_activity_interval
        CHECK (start_time < end_time),

    CONSTRAINT valid_activity_name
        CHECK (length(trim(activity_name)) > 0),

    CONSTRAINT valid_activity_category
        CHECK (length(trim(category)) > 0),

    CONSTRAINT valid_priority_label
        CHECK (
            priority_label IN ('LOW', 'NORMAL', 'HIGH', 'CRITICAL')
        )
);

-- ------------------------------------------------------------
-- 2. SCHEDULE EXECUTION HISTORY
-- ------------------------------------------------------------

CREATE TABLE IF NOT EXISTS schedule_runs (
    run_id             BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    run_name           VARCHAR(150) NOT NULL,
    algorithm_name     VARCHAR(50) NOT NULL DEFAULT 'GREEDY_EARLIEST_FINISH',
    execution_status   VARCHAR(20) NOT NULL DEFAULT 'CREATED',
    input_count        INTEGER NOT NULL DEFAULT 0,
    selected_count     INTEGER NOT NULL DEFAULT 0,
    total_duration     NUMERIC(14, 2) NOT NULL DEFAULT 0,
    created_at         TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    completed_at       TIMESTAMPTZ,

    CONSTRAINT valid_execution_status
        CHECK (
            execution_status IN (
                'CREATED',
                'RUNNING',
                'COMPLETED',
                'FAILED'
            )
        ),

    CONSTRAINT valid_run_counts
        CHECK (
            input_count >= 0
            AND selected_count >= 0
            AND selected_count <= input_count
        ),

    CONSTRAINT valid_total_duration
        CHECK (total_duration >= 0)
);

-- ------------------------------------------------------------
-- 3. SELECTED ACTIVITIES
-- ------------------------------------------------------------

CREATE TABLE IF NOT EXISTS selected_activities (
    selection_id       BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    run_id             BIGINT NOT NULL,
    activity_id        VARCHAR(30) NOT NULL,
    selection_order    INTEGER NOT NULL,
    selected_at        TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_selection_run
        FOREIGN KEY (run_id)
        REFERENCES schedule_runs(run_id)
        ON DELETE CASCADE,

    CONSTRAINT fk_selection_activity
        FOREIGN KEY (activity_id)
        REFERENCES activities(activity_id)
        ON DELETE RESTRICT,

    CONSTRAINT unique_activity_per_run
        UNIQUE (run_id, activity_id),

    CONSTRAINT unique_position_per_run
        UNIQUE (run_id, selection_order),

    CONSTRAINT positive_selection_order
        CHECK (selection_order > 0)
);

-- ------------------------------------------------------------
-- 4. PERFORMANCE INDEXES
-- ------------------------------------------------------------

CREATE INDEX IF NOT EXISTS idx_activities_finish_start
    ON activities(end_time, start_time, activity_id);

CREATE INDEX IF NOT EXISTS idx_activities_category
    ON activities(category);

CREATE INDEX IF NOT EXISTS idx_schedule_runs_created
    ON schedule_runs(created_at DESC);

CREATE INDEX IF NOT EXISTS idx_selected_run_order
    ON selected_activities(run_id, selection_order);

-- ------------------------------------------------------------
-- 5. ACTIVITY SELECTION FUNCTION
--
-- Greedy algorithm:
--   Sort by earliest finishing time.
--   Select an activity when its start is >= last finish.
--
-- Time complexity:
--   Sorting: O(n log n)
--   Selection: O(n)
--
-- The function stores decisions as selected activities.
-- Activities not stored in selected_activities are rejected.
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION select_activities(
    p_run_id BIGINT
)
RETURNS INTEGER
LANGUAGE plpgsql
AS $function$
DECLARE
    v_activity RECORD;
    v_last_finish NUMERIC(12, 2);
    v_selected_count INTEGER := 0;
    v_input_count INTEGER := 0;
    v_total_duration NUMERIC(14, 2) := 0;
BEGIN
    -- Validate the execution record.
    UPDATE schedule_runs
    SET
        execution_status = 'RUNNING',
        completed_at = NULL
    WHERE run_id = p_run_id
      AND execution_status IN ('CREATED', 'COMPLETED', 'FAILED');

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'Run % does not exist or cannot be executed.',
            p_run_id;
    END IF;

    -- Re-execution replaces the previous result.
    DELETE FROM selected_activities
    WHERE run_id = p_run_id;

    SELECT COUNT(*)
    INTO v_input_count
    FROM activities;

    v_last_finish := NULL;

    FOR v_activity IN
        SELECT
            activity_id,
            activity_name,
            start_time,
            end_time
        FROM activities
        ORDER BY
            end_time ASC,
            start_time ASC,
            activity_id ASC
    LOOP

        IF v_last_finish IS NULL
           OR v_activity.start_time >= v_last_finish
        THEN
            v_selected_count := v_selected_count + 1;

            INSERT INTO selected_activities (
                run_id,
                activity_id,
                selection_order
            )
            VALUES (
                p_run_id,
                v_activity.activity_id,
                v_selected_count
            );

            v_total_duration :=
                v_total_duration
                + (v_activity.end_time - v_activity.start_time);

            v_last_finish := v_activity.end_time;
        END IF;

    END LOOP;

    UPDATE schedule_runs
    SET
        execution_status = 'COMPLETED',
        input_count = v_input_count,
        selected_count = v_selected_count,
        total_duration = v_total_duration,
        completed_at = CURRENT_TIMESTAMP
    WHERE run_id = p_run_id;

    RETURN v_selected_count;

EXCEPTION
    WHEN OTHERS THEN
        -- Preserve the original database error for the caller.
        RAISE;
END;
$function$;

-- ------------------------------------------------------------
-- 6. VIEW: SELECTED SCHEDULE DETAILS
-- ------------------------------------------------------------

CREATE OR REPLACE VIEW selected_schedule_report AS
SELECT
    sr.run_id,
    sr.run_name,
    sr.algorithm_name,
    sr.execution_status,
    sr.input_count,
    sr.selected_count,
    sr.total_duration,
    sa.selection_order,
    a.activity_id,
    a.activity_name,
    a.category,
    a.start_time,
    a.end_time,
    a.end_time - a.start_time AS activity_duration
FROM schedule_runs sr
LEFT JOIN selected_activities sa
    ON sa.run_id = sr.run_id
LEFT JOIN activities a
    ON a.activity_id = sa.activity_id;

-- ------------------------------------------------------------
-- 7. SAMPLE ACTIVITIES
-- ------------------------------------------------------------

INSERT INTO activities (
    activity_id,
    activity_name,
    start_time,
    end_time,
    category,
    priority_label
)
VALUES
    ('A1', 'Lecture',       1,  4, 'EDUCATION', 'NORMAL'),
    ('A2', 'Meeting',       3,  5, 'BUSINESS',  'HIGH'),
    ('A3', 'Workshop',      0,  6, 'EDUCATION', 'NORMAL'),
    ('A4', 'Interview',     5,  7, 'HR',        'HIGH'),
    ('A5', 'Training',      8,  9, 'EDUCATION', 'NORMAL'),
    ('A6', 'Conference',    5,  9, 'BUSINESS',  'HIGH'),
    ('A7', 'Presentation',  6, 10, 'BUSINESS',  'NORMAL'),
    ('A8', 'Discussion',    8, 11, 'BUSINESS',  'LOW'),
    ('A9', 'Seminar',       2, 14, 'EDUCATION', 'CRITICAL'),
    ('A10', 'Review',      12, 16, 'BUSINESS',  'NORMAL')
ON CONFLICT (activity_id)
DO UPDATE SET
    activity_name = EXCLUDED.activity_name,
    start_time = EXCLUDED.start_time,
    end_time = EXCLUDED.end_time,
    category = EXCLUDED.category,
    priority_label = EXCLUDED.priority_label;

-- ------------------------------------------------------------
-- 8. VALIDATION EXAMPLES
-- ------------------------------------------------------------

-- Invalid interval: rejected by valid_activity_interval.
-- Uncomment to test the constraint.
--
-- INSERT INTO activities (
--     activity_id, activity_name, start_time, end_time
-- )
-- VALUES ('INVALID', 'Invalid Activity', 5, 5);

-- Duplicate ID: rejected by the primary key.
-- Uncomment to test.
--
-- INSERT INTO activities (
--     activity_id, activity_name, start_time, end_time
-- )
-- VALUES ('A1', 'Duplicate Activity', 20, 22);

-- ------------------------------------------------------------
-- 9. CREATE AND EXECUTE A SCHEDULE
-- ------------------------------------------------------------

INSERT INTO schedule_runs (
    run_name,
    algorithm_name
)
VALUES (
    'Conference Room Scheduling',
    'GREEDY_EARLIEST_FINISH'
);

-- Execute the most recently created run.
SELECT select_activities(
    (
        SELECT MAX(run_id)
        FROM schedule_runs
        WHERE run_name = 'Conference Room Scheduling'
    )
) AS selected_activity_count;

COMMIT;

-- ------------------------------------------------------------
-- 10. RETRIEVAL: SELECTED ACTIVITIES
-- ------------------------------------------------------------

SELECT
    run_id,
    selection_order,
    activity_id,
    activity_name,
    start_time,
    end_time,
    activity_duration
FROM selected_schedule_report
WHERE execution_status = 'COMPLETED'
ORDER BY run_id DESC, selection_order;

-- ------------------------------------------------------------
-- 11. RETRIEVAL: ALL ACTIVITIES
-- ------------------------------------------------------------

SELECT
    activity_id,
    activity_name,
    start_time,
    end_time,
    category
FROM activities
ORDER BY end_time, start_time, activity_id;

-- ------------------------------------------------------------
-- 12. EVALUATION: NON-OVERLAPPING VALIDATION
--
-- LAG obtains the previous finishing time.
-- ------------------------------------------------------------

WITH ordered_schedule AS (
    SELECT
        run_id,
        activity_id,
        activity_name,
        start_time,
        end_time,
        LAG(end_time) OVER (
            PARTITION BY run_id
            ORDER BY selection_order
        ) AS previous_finish
    FROM selected_schedule_report
    WHERE execution_status = 'COMPLETED'
)
SELECT
    run_id,
    activity_id,
    activity_name,
    start_time,
    end_time,
    previous_finish,
    CASE
        WHEN previous_finish IS NULL THEN 'VALID'
        WHEN start_time >= previous_finish THEN 'VALID'
        ELSE 'OVERLAP'
    END AS validation_result
FROM ordered_schedule
ORDER BY run_id, start_time;

-- ------------------------------------------------------------
-- 13. AGGREGATION: SCHEDULE PERFORMANCE
-- ------------------------------------------------------------

SELECT
    run_id,
    run_name,
    input_count,
    selected_count,
    total_duration,
    CASE
        WHEN input_count = 0 THEN 0
        ELSE ROUND(
            selected_count::NUMERIC
            / input_count * 100,
            2
        )
    END AS selection_percentage
FROM schedule_runs
ORDER BY created_at DESC;

-- ------------------------------------------------------------
-- 14. REPORTING: CATEGORY DISTRIBUTION
-- ------------------------------------------------------------

SELECT
    a.category,
    COUNT(*) AS selected_activity_count,
    SUM(a.end_time - a.start_time) AS occupied_duration
FROM selected_activities sa
JOIN activities a
    ON a.activity_id = sa.activity_id
GROUP BY a.category
ORDER BY selected_activity_count DESC;

-- ------------------------------------------------------------
-- 15. WORKFLOW: REJECTED ACTIVITIES
--
-- The selected activities are compared with the complete
-- activity collection.
-- ------------------------------------------------------------

SELECT
    a.activity_id,
    a.activity_name,
    a.start_time,
    a.end_time,
    'NOT SELECTED' AS decision
FROM activities a
WHERE NOT EXISTS (
    SELECT 1
    FROM selected_activities sa
    WHERE sa.activity_id = a.activity_id
      AND sa.run_id = (
          SELECT MAX(run_id)
          FROM schedule_runs
          WHERE run_name = 'Conference Room Scheduling'
      )
)
ORDER BY a.end_time, a.start_time;

-- ------------------------------------------------------------
-- 16. ELIGIBILITY: VERIFY THE GREEDY RESULT
--
-- For unweighted interval scheduling, earliest-finish-time
-- greedy selection maximizes the number of compatible
-- activities.
-- ------------------------------------------------------------

WITH latest_run AS (
    SELECT MAX(run_id) AS run_id
    FROM schedule_runs
    WHERE run_name = 'Conference Room Scheduling'
),
selected_count AS (
    SELECT COUNT(*) AS total
    FROM selected_activities
    WHERE run_id = (SELECT run_id FROM latest_run)
),
activity_count AS (
    SELECT COUNT(*) AS total
    FROM activities
)
SELECT
    (SELECT run_id FROM latest_run) AS run_id,
    (SELECT total FROM activity_count) AS available_activities,
    (SELECT total FROM selected_count) AS selected_activities,
    'GREEDY OPTIMAL FOR UNWEIGHTED INTERVAL SCHEDULING'
        AS algorithm_property;

-- ------------------------------------------------------------
-- 17. PERFORMANCE INSPECTION
-- ------------------------------------------------------------

EXPLAIN (ANALYZE, BUFFERS)
SELECT activity_id, start_time, end_time
FROM activities
ORDER BY end_time, start_time, activity_id;

-- ------------------------------------------------------------
-- 18. TRANSACTIONAL RE-EXECUTION
--
-- A second execution creates a fresh result for an existing
-- run. The transaction ensures that partial results are not
-- committed if execution fails.
-- ------------------------------------------------------------

BEGIN;

SELECT select_activities(
    (
        SELECT MAX(run_id)
        FROM schedule_runs
        WHERE run_name = 'Conference Room Scheduling'
    )
);

COMMIT;

-- Final execution history.
SELECT
    run_id,
    run_name,
    execution_status,
    input_count,
    selected_count,
    total_duration,
    created_at,
    completed_at
FROM schedule_runs
ORDER BY run_id DESC;
