/*
===============================================================================
SCHEDULING AND INTERVAL MANAGEMENT DATABASE
===============================================================================

PostgreSQL implementation covering:

1. Job scheduling and profit optimization.
2. Minimum platform/resource allocation.
3. Interval merging and interval retrieval.
4. Maximum non-overlapping interval selection.
5. Meeting scheduling and resource conflict prevention.

Interval convention: [start_time, end_time).

PostgreSQL requirement: PostgreSQL 14 or later.
No external extensions are required.

The tstzrange exclusion constraint prevents overlapping active
reservations for the same resource, including concurrent transactions.
*/

BEGIN;

CREATE SCHEMA IF NOT EXISTS scheduling;

SET search_path TO scheduling, public;

-- ============================================================================
-- 1. DOMAIN TYPES
-- ============================================================================

CREATE TYPE scheduling.meeting_status AS ENUM (
    'CONFIRMED',
    'CANCELLED'
);

CREATE TYPE scheduling.job_status AS ENUM (
    'PENDING',
    'SCHEDULED',
    'REJECTED',
    'COMPLETED',
    'CANCELLED'
);

CREATE TYPE scheduling.resource_type AS ENUM (
    'ROOM',
    'PLATFORM',
    'MACHINE',
    'PERSON',
    'VEHICLE'
);

-- ============================================================================
-- 2. RESOURCE MANAGEMENT
-- ============================================================================

CREATE TABLE scheduling.resources (
    resource_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    resource_code VARCHAR(40) NOT NULL UNIQUE,
    resource_name VARCHAR(120) NOT NULL,
    resource_category scheduling.resource_type NOT NULL,
    capacity INTEGER NOT NULL DEFAULT 1,
    active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT positive_resource_capacity
        CHECK (capacity > 0),

    CONSTRAINT valid_resource_code
        CHECK (length(trim(resource_code)) > 0)
);

-- ============================================================================
-- 3. EMPLOYEE AND PARTICIPANT MANAGEMENT
-- ============================================================================

CREATE TABLE scheduling.participants (
    participant_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    employee_code VARCHAR(40) NOT NULL UNIQUE,
    full_name VARCHAR(150) NOT NULL,
    email VARCHAR(255) NOT NULL UNIQUE,
    active BOOLEAN NOT NULL DEFAULT TRUE,

    CONSTRAINT valid_participant_name
        CHECK (length(trim(full_name)) > 0)
);

-- ============================================================================
-- 4. JOB SCHEDULING
-- ============================================================================

CREATE TABLE scheduling.jobs (
    job_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    job_code VARCHAR(40) NOT NULL UNIQUE,
    job_name VARCHAR(150) NOT NULL,
    start_time TIMESTAMPTZ NOT NULL,
    end_time TIMESTAMPTZ NOT NULL,
    expected_profit NUMERIC(14, 2) NOT NULL,
    status scheduling.job_status NOT NULL DEFAULT 'PENDING',
    priority INTEGER NOT NULL DEFAULT 0,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT valid_job_interval
        CHECK (start_time < end_time),

    CONSTRAINT nonnegative_job_profit
        CHECK (expected_profit >= 0)
);

CREATE INDEX idx_jobs_end_start
ON scheduling.jobs (end_time, start_time);

CREATE INDEX idx_jobs_status
ON scheduling.jobs (status);

-- ============================================================================
-- 5. MEETING MANAGEMENT
-- ============================================================================

CREATE TABLE scheduling.meetings (
    meeting_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    meeting_code VARCHAR(40) NOT NULL UNIQUE,
    title VARCHAR(200) NOT NULL,
    description TEXT,
    resource_id BIGINT NOT NULL
        REFERENCES scheduling.resources(resource_id),
    start_time TIMESTAMPTZ NOT NULL,
    end_time TIMESTAMPTZ NOT NULL,
    status scheduling.meeting_status NOT NULL DEFAULT 'CONFIRMED',
    created_by BIGINT NOT NULL
        REFERENCES scheduling.participants(participant_id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT valid_meeting_interval
        CHECK (start_time < end_time),

    CONSTRAINT valid_meeting_title
        CHECK (length(trim(title)) > 0)
);

-- This GiST exclusion constraint is the authoritative concurrency-safe
-- protection against double-booking one resource.
--
-- Cancelled meetings are excluded from the conflict check.
-- Half-open ranges allow a meeting to start when another ends.

CREATE EXTENSION IF NOT EXISTS btree_gist;

ALTER TABLE scheduling.meetings
ADD CONSTRAINT prevent_resource_double_booking
EXCLUDE USING GIST (
    resource_id WITH =,
    tstzrange(start_time, end_time, '[)') WITH &&
)
WHERE (status = 'CONFIRMED');

CREATE INDEX idx_meetings_resource_time
ON scheduling.meetings (resource_id, start_time, end_time);

CREATE INDEX idx_meetings_status
ON scheduling.meetings (status);

CREATE INDEX idx_meetings_created_by
ON scheduling.meetings (created_by);

-- ============================================================================
-- 6. MEETING PARTICIPANTS
-- ============================================================================

CREATE TABLE scheduling.meeting_participants (
    meeting_id BIGINT NOT NULL
        REFERENCES scheduling.meetings(meeting_id)
        ON DELETE CASCADE,

    participant_id BIGINT NOT NULL
        REFERENCES scheduling.participants(participant_id),

    attendance_required BOOLEAN NOT NULL DEFAULT TRUE,

    PRIMARY KEY (meeting_id, participant_id)
);

CREATE INDEX idx_meeting_participant_lookup
ON scheduling.meeting_participants (participant_id, meeting_id);

-- ============================================================================
-- 7. RESOURCE AVAILABILITY
-- ============================================================================

CREATE TABLE scheduling.resource_availability (
    availability_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    resource_id BIGINT NOT NULL
        REFERENCES scheduling.resources(resource_id),
    available_from TIMESTAMPTZ NOT NULL,
    available_until TIMESTAMPTZ NOT NULL,

    CONSTRAINT valid_availability_interval
        CHECK (available_from < available_until)
);

CREATE INDEX idx_resource_availability
ON scheduling.resource_availability (
    resource_id,
    available_from,
    available_until
);

-- ============================================================================
-- 8. AUDIT LOG
-- ============================================================================

CREATE TABLE scheduling.meeting_audit (
    audit_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    meeting_id BIGINT,
    action VARCHAR(40) NOT NULL,
    old_status scheduling.meeting_status,
    new_status scheduling.meeting_status,
    changed_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    database_user TEXT NOT NULL DEFAULT CURRENT_USER
);

-- ============================================================================
-- 9. AUTOMATIC UPDATED TIMESTAMP
-- ============================================================================

CREATE OR REPLACE FUNCTION scheduling.update_modified_timestamp()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    NEW.updated_at := CURRENT_TIMESTAMP;
    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_meeting_updated_at
BEFORE UPDATE ON scheduling.meetings
FOR EACH ROW
EXECUTE FUNCTION scheduling.update_modified_timestamp();

-- ============================================================================
-- 10. MEETING AUDIT TRIGGER
-- ============================================================================

CREATE OR REPLACE FUNCTION scheduling.audit_meeting_changes()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN
        INSERT INTO scheduling.meeting_audit (
            meeting_id,
            action,
            new_status
        )
        VALUES (
            NEW.meeting_id,
            'CREATED',
            NEW.status
        );

        RETURN NEW;

    ELSIF TG_OP = 'UPDATE' THEN
        INSERT INTO scheduling.meeting_audit (
            meeting_id,
            action,
            old_status,
            new_status
        )
        VALUES (
            NEW.meeting_id,
            CASE
                WHEN OLD.status <> NEW.status
                    THEN 'STATUS_CHANGED'
                ELSE 'UPDATED'
            END,
            OLD.status,
            NEW.status
        );

        RETURN NEW;
    END IF;

    RETURN NULL;
END;
$$;

CREATE TRIGGER trg_meeting_audit
AFTER INSERT OR UPDATE ON scheduling.meetings
FOR EACH ROW
EXECUTE FUNCTION scheduling.audit_meeting_changes();

-- ============================================================================
-- 11. MEETING BOOKING FUNCTION
-- ============================================================================

CREATE OR REPLACE FUNCTION scheduling.book_meeting(
    p_meeting_code VARCHAR,
    p_title VARCHAR,
    p_resource_id BIGINT,
    p_start TIMESTAMPTZ,
    p_end TIMESTAMPTZ,
    p_created_by BIGINT,
    p_participants BIGINT[]
)
RETURNS BIGINT
LANGUAGE plpgsql
AS $$
DECLARE
    v_meeting_id BIGINT;
    v_resource_active BOOLEAN;
    v_participant_count INTEGER;
    v_unique_count INTEGER;
BEGIN
    IF p_start IS NULL OR p_end IS NULL OR p_start >= p_end THEN
        RAISE EXCEPTION 'Invalid meeting interval';
    END IF;

    IF p_meeting_code IS NULL
       OR length(trim(p_meeting_code)) = 0 THEN
        RAISE EXCEPTION 'Meeting code is required';
    END IF;

    IF p_title IS NULL OR length(trim(p_title)) = 0 THEN
        RAISE EXCEPTION 'Meeting title is required';
    END IF;

    SELECT active
    INTO v_resource_active
    FROM scheduling.resources
    WHERE resource_id = p_resource_id
    FOR SHARE;

    IF NOT FOUND OR NOT v_resource_active THEN
        RAISE EXCEPTION 'Resource is unavailable';
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM scheduling.participants
        WHERE participant_id = p_created_by
          AND active = TRUE
    ) THEN
        RAISE EXCEPTION 'Invalid meeting organizer';
    END IF;

    IF p_participants IS NULL OR cardinality(p_participants) = 0 THEN
        RAISE EXCEPTION 'At least one participant is required';
    END IF;

    SELECT COUNT(*), COUNT(DISTINCT participant_id)
    INTO v_participant_count, v_unique_count
    FROM unnest(p_participants) AS participant_id;

    IF v_participant_count <> v_unique_count THEN
        RAISE EXCEPTION 'Duplicate participants are not allowed';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM unnest(p_participants) AS requested(id)
        LEFT JOIN scheduling.participants p
            ON p.participant_id = requested.id
           AND p.active = TRUE
        WHERE p.participant_id IS NULL
    ) THEN
        RAISE EXCEPTION 'One or more participants are invalid';
    END IF;

    -- The exclusion constraint handles conflicts even when two
    -- booking transactions execute concurrently.

    INSERT INTO scheduling.meetings (
        meeting_code,
        title,
        resource_id,
        start_time,
        end_time,
        created_by
    )
    VALUES (
        p_meeting_code,
        p_title,
        p_resource_id,
        p_start,
        p_end,
        p_created_by
    )
    RETURNING meeting_id INTO v_meeting_id;

    INSERT INTO scheduling.meeting_participants (
        meeting_id,
        participant_id
    )
    SELECT v_meeting_id, id
    FROM unnest(p_participants) AS requested(id);

    RETURN v_meeting_id;
END;
$$;

-- ============================================================================
-- 12. MEETING CANCELLATION PROCEDURE
-- ============================================================================

CREATE OR REPLACE PROCEDURE scheduling.cancel_meeting(
    p_meeting_id BIGINT
)
LANGUAGE plpgsql
AS $$
BEGIN
    UPDATE scheduling.meetings
    SET status = 'CANCELLED'
    WHERE meeting_id = p_meeting_id
      AND status = 'CONFIRMED';

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'Meeting does not exist or is already cancelled';
    END IF;
END;
$$;

-- ============================================================================
-- 13. MERGED INTERVAL FUNCTION
-- ============================================================================

CREATE OR REPLACE FUNCTION scheduling.merge_intervals(
    p_intervals TSTZRANGE[],
    p_merge_adjacent BOOLEAN DEFAULT FALSE
)
RETURNS TABLE(merged_interval TSTZRANGE)
LANGUAGE plpgsql
AS $$
DECLARE
    v_interval TSTZRANGE;
    v_current TSTZRANGE;
BEGIN
    IF p_intervals IS NULL THEN
        RETURN;
    END IF;

    FOR v_interval IN
        SELECT item
        FROM unnest(p_intervals) AS item
        ORDER BY lower(item), upper(item)
    LOOP
        IF isempty(v_interval)
           OR lower(v_interval) IS NULL
           OR upper(v_interval) IS NULL
           OR NOT lower_inc(v_interval)
           OR upper_inc(v_interval) THEN
            RAISE EXCEPTION
                'Intervals must be finite, non-empty [start,end) ranges';
        END IF;

        IF v_current IS NULL THEN
            v_current := v_interval;

        ELSIF
            v_interval && v_current
            OR (
                p_merge_adjacent
                AND lower(v_interval) = upper(v_current)
            )
        THEN
            v_current := tstzrange(
                lower(v_current),
                GREATEST(
                    upper(v_current),
                    upper(v_interval)
                ),
                '[)'
            );

        ELSE
            merged_interval := v_current;
            RETURN NEXT;
            v_current := v_interval;
        END IF;
    END LOOP;

    IF v_current IS NOT NULL THEN
        merged_interval := v_current;
        RETURN NEXT;
    END IF;
END;
$$;

-- ============================================================================
-- 14. MINIMUM PLATFORM CALCULATION
-- ============================================================================

CREATE OR REPLACE FUNCTION scheduling.minimum_platforms(
    p_intervals TSTZRANGE[]
)
RETURNS INTEGER
LANGUAGE sql
IMMUTABLE
AS $$
    WITH events AS (
        SELECT
            lower(item) AS event_time,
            1 AS change
        FROM unnest(p_intervals) AS item

        UNION ALL

        SELECT
            upper(item) AS event_time,
            -1 AS change
        FROM unnest(p_intervals) AS item
    ),
    timeline AS (
        SELECT
            event_time,
            SUM(change) OVER (
                ORDER BY event_time
                ROWS BETWEEN UNBOUNDED PRECEDING
                AND CURRENT ROW
            ) AS active_resources
        FROM events
        WHERE event_time IS NOT NULL
    )
    SELECT COALESCE(MAX(active_resources), 0)::INTEGER
    FROM timeline;
$$;

-- ============================================================================
-- 15. GREEDY INTERVAL SELECTION
-- ============================================================================

CREATE OR REPLACE FUNCTION scheduling.select_maximum_intervals(
    p_intervals TSTZRANGE[]
)
RETURNS TABLE(selected_interval TSTZRANGE)
LANGUAGE plpgsql
AS $$
DECLARE
    v_interval TSTZRANGE;
    v_last_end TIMESTAMPTZ := NULL;
BEGIN
    FOR v_interval IN
        SELECT item
        FROM unnest(p_intervals) AS item
        ORDER BY upper(item), lower(item)
    LOOP
        IF isempty(v_interval)
           OR lower(v_interval) IS NULL
           OR upper(v_interval) IS NULL THEN
            RAISE EXCEPTION 'Invalid interval supplied';
        END IF;

        IF v_last_end IS NULL OR lower(v_interval) >= v_last_end THEN
            selected_interval := v_interval;
            RETURN NEXT;
            v_last_end := upper(v_interval);
        END IF;
    END LOOP;
END;
$$;

-- ============================================================================
-- 16. WEIGHTED JOB SCHEDULING
-- ============================================================================

CREATE OR REPLACE FUNCTION scheduling.optimize_jobs()
RETURNS TABLE(
    selected_job_id BIGINT,
    selected_job_code VARCHAR,
    selected_profit NUMERIC
)
LANGUAGE plpgsql
AS $$
BEGIN
    RETURN QUERY
    WITH RECURSIVE ordered_jobs AS (
        SELECT
            j.job_id,
            j.job_code,
            j.start_time,
            j.end_time,
            j.expected_profit,
            ROW_NUMBER() OVER (
                ORDER BY j.end_time, j.start_time, j.job_id
            ) AS position
        FROM scheduling.jobs j
        WHERE j.status IN ('PENDING', 'SCHEDULED')
    ),
    best AS (
        SELECT
            position,
            job_id,
            job_code,
            start_time,
            end_time,
            expected_profit,
            expected_profit AS total_profit,
            ARRAY[job_id]::BIGINT[] AS selected_ids
        FROM ordered_jobs
        WHERE position = 1

        UNION ALL

        SELECT
            current_job.position,
            current_job.job_id,
            current_job.job_code,
            current_job.start_time,
            current_job.end_time,
            current_job.expected_profit,

            GREATEST(
                previous_best.total_profit,
                current_job.expected_profit
                +
                COALESCE(
                    (
                        SELECT MAX(prior.total_profit)
                        FROM best prior
                        WHERE prior.end_time <= current_job.start_time
                          AND prior.position < current_job.position
                    ),
                    0
                )
            ) AS total_profit,

            CASE
                WHEN current_job.expected_profit
                     +
                     COALESCE(
                         (
                             SELECT MAX(prior.total_profit)
                             FROM best prior
                             WHERE prior.end_time <= current_job.start_time
                               AND prior.position < current_job.position
                         ),
                         0
                     )
                     > previous_best.total_profit
                THEN
                    COALESCE(
                        (
                            SELECT prior.selected_ids
                            FROM best prior
                            WHERE prior.end_time <= current_job.start_time
                              AND prior.position < current_job.position
                            ORDER BY prior.total_profit DESC
                            LIMIT 1
                        ),
                        ARRAY[]::BIGINT[]
                    ) || current_job.job_id
                ELSE previous_best.selected_ids
            END AS selected_ids

        FROM ordered_jobs current_job
        JOIN best previous_best
          ON previous_best.position = current_job.position - 1
    ),
    final_selection AS (
        SELECT selected_ids
        FROM best
        ORDER BY total_profit DESC, position DESC
        LIMIT 1
    )
    SELECT
        j.job_id,
        j.job_code,
        j.expected_profit
    FROM scheduling.jobs j
    JOIN final_selection f
      ON j.job_id = ANY(f.selected_ids)
    ORDER BY j.start_time, j.job_id;
END;
$$;

-- ============================================================================
-- 17. AVAILABLE MEETING SLOTS
-- ============================================================================

CREATE OR REPLACE FUNCTION scheduling.find_available_slots(
    p_resource_id BIGINT,
    p_work_start TIMESTAMPTZ,
    p_work_end TIMESTAMPTZ,
    p_duration_minutes INTEGER
)
RETURNS TABLE(
    available_start TIMESTAMPTZ,
    available_end TIMESTAMPTZ,
    duration_minutes NUMERIC
)
LANGUAGE plpgsql
AS $$
BEGIN
    IF p_work_start >= p_work_end THEN
        RAISE EXCEPTION 'Invalid working-hours interval';
    END IF;

    IF p_duration_minutes <= 0 THEN
        RAISE EXCEPTION 'Duration must be positive';
    END IF;

    RETURN QUERY
    WITH busy AS (
        SELECT
            GREATEST(m.start_time, p_work_start) AS busy_start,
            LEAST(m.end_time, p_work_end) AS busy_end
        FROM scheduling.meetings m
        WHERE m.resource_id = p_resource_id
          AND m.status = 'CONFIRMED'
          AND m.start_time < p_work_end
          AND m.end_time > p_work_start
    ),
    ordered AS (
        SELECT
            busy_start,
            busy_end,
            MAX(busy_end) OVER (
                ORDER BY busy_start, busy_end
                ROWS BETWEEN UNBOUNDED PRECEDING
                AND 1 PRECEDING
            ) AS previous_max_end
        FROM busy
    ),
    islands AS (
        SELECT
            busy_start,
            busy_end,
            SUM(
                CASE
                    WHEN previous_max_end IS NULL
                         OR busy_start > previous_max_end
                    THEN 1
                    ELSE 0
                END
            ) OVER (
                ORDER BY busy_start, busy_end
            ) AS group_id
        FROM ordered
    ),
    merged AS (
        SELECT
            MIN(busy_start) AS busy_start,
            MAX(busy_end) AS busy_end
        FROM islands
        GROUP BY group_id
    ),
    gaps AS (
        SELECT
            p_work_start AS gap_start,
            COALESCE(
                (
                    SELECT MIN(busy_start)
                    FROM merged
                ),
                p_work_end
            ) AS gap_end

        UNION ALL

        SELECT
            busy_end,
            LEAD(busy_start, 1, p_work_end)
                OVER (ORDER BY busy_start)
        FROM merged
    )
    SELECT
        gap_start,
        gap_end,
        EXTRACT(EPOCH FROM (gap_end - gap_start)) / 60
    FROM gaps
    WHERE gap_end - gap_start >=
          make_interval(mins => p_duration_minutes);
END;
$$;

-- ============================================================================
-- 18. REPORTING VIEW
-- ============================================================================

CREATE OR REPLACE VIEW scheduling.meeting_report AS
SELECT
    m.meeting_id,
    m.meeting_code,
    m.title,
    r.resource_code,
    r.resource_name,
    m.start_time,
    m.end_time,
    m.status,
    p.full_name AS organizer,
    COUNT(mp.participant_id) AS participant_count,
    EXTRACT(
        EPOCH FROM (m.end_time - m.start_time)
    ) / 60 AS duration_minutes
FROM scheduling.meetings m
JOIN scheduling.resources r
    ON r.resource_id = m.resource_id
JOIN scheduling.participants p
    ON p.participant_id = m.created_by
LEFT JOIN scheduling.meeting_participants mp
    ON mp.meeting_id = m.meeting_id
GROUP BY
    m.meeting_id,
    m.meeting_code,
    m.title,
    r.resource_code,
    r.resource_name,
    m.start_time,
    m.end_time,
    m.status,
    p.full_name;

-- ============================================================================
-- 19. SAMPLE RESOURCES
-- ============================================================================

INSERT INTO scheduling.resources (
    resource_code,
    resource_name,
    resource_category,
    capacity
)
VALUES
    ('ROOM-101', 'Conference Room 101', 'ROOM', 12),
    ('ROOM-102', 'Conference Room 102', 'ROOM', 8),
    ('PLATFORM-01', 'Railway Platform 01', 'PLATFORM', 1),
    ('MACHINE-01', 'Production Machine 01', 'MACHINE', 1);

-- ============================================================================
-- 20. SAMPLE PARTICIPANTS
-- ============================================================================

INSERT INTO scheduling.participants (
    employee_code,
    full_name,
    email
)
VALUES
    ('EMP001', 'Alice Sharma', 'alice@example.com'),
    ('EMP002', 'Bob Kumar', 'bob@example.com'),
    ('EMP003', 'Charlie Singh', 'charlie@example.com'),
    ('EMP004', 'David Verma', 'david@example.com');

-- ============================================================================
-- 21. SAMPLE JOBS
-- ============================================================================

INSERT INTO scheduling.jobs (
    job_code,
    job_name,
    start_time,
    end_time,
    expected_profit
)
VALUES
    (
        'JOB001',
        'System Upgrade',
        '2026-12-08 09:00:00+05:30',
        '2026-12-08 11:00:00+05:30',
        5000
    ),
    (
        'JOB002',
        'Database Migration',
        '2026-12-08 10:00:00+05:30',
        '2026-12-08 13:00:00+05:30',
        10000
    ),
    (
        'JOB003',
        'Security Assessment',
        '2026-12-08 12:00:00+05:30',
        '2026-12-08 14:00:00+05:30',
        7000
    ),
    (
        'JOB004',
        'Infrastructure Audit',
        '2026-12-08 14:00:00+05:30',
        '2026-12-08 16:00:00+05:30',
        6000
    ),
    (
        'JOB005',
        'Documentation',
        '2026-12-08 15:00:00+05:30',
        '2026-12-08 17:00:00+05:30',
        4000
    );

-- ============================================================================
-- 22. SAMPLE MEETING BOOKINGS
-- ============================================================================

SELECT scheduling.book_meeting(
    'MTG001',
    'Project Planning',
    1,
    '2026-12-08 09:00:00+05:30',
    '2026-12-08 10:00:00+05:30',
    1,
    ARRAY[1, 2]::BIGINT[]
);

SELECT scheduling.book_meeting(
    'MTG002',
    'Technical Architecture',
    1,
    '2026-12-08 10:30:00+05:30',
    '2026-12-08 11:30:00+05:30',
    2,
    ARRAY[1, 3]::BIGINT[]
);

SELECT scheduling.book_meeting(
    'MTG003',
    'Security Assessment Meeting',
    2,
    '2026-12-08 09:30:00+05:30',
    '2026-12-08 11:00:00+05:30',
    3,
    ARRAY[3, 4]::BIGINT[]
);

-- ============================================================================
-- 23. SAMPLE RESOURCE AVAILABILITY
-- ============================================================================

INSERT INTO scheduling.resource_availability (
    resource_id,
    available_from,
    available_until
)
VALUES
    (
        1,
        '2026-12-08 09:00:00+05:30',
        '2026-12-08 18:00:00+05:30'
    ),
    (
        2,
        '2026-12-08 09:00:00+05:30',
        '2026-12-08 18:00:00+05:30'
    );

-- ============================================================================
-- 24. RETRIEVAL QUERIES
-- ============================================================================

-- Retrieve active meetings in chronological order.

SELECT *
FROM scheduling.meeting_report
WHERE status = 'CONFIRMED'
ORDER BY start_time;

-- Retrieve all meetings for a particular participant.

SELECT
    p.full_name,
    m.meeting_code,
    m.title,
    m.start_time,
    m.end_time,
    m.status
FROM scheduling.meeting_participants mp
JOIN scheduling.participants p
    ON p.participant_id = mp.participant_id
JOIN scheduling.meetings m
    ON m.meeting_id = mp.meeting_id
WHERE p.participant_id = 1
ORDER BY m.start_time;

-- ============================================================================
-- 25. INTERVAL MERGING
-- ============================================================================

SELECT *
FROM scheduling.merge_intervals(
    ARRAY[
        tstzrange(
            '2026-12-08 09:00+05:30',
            '2026-12-08 10:00+05:30',
            '[)'
        ),
        tstzrange(
            '2026-12-08 09:30+05:30',
            '2026-12-08 11:00+05:30',
            '[)'
        ),
        tstzrange(
            '2026-12-08 12:00+05:30',
            '2026-12-08 13:00+05:30',
            '[)'
        )
    ],
    FALSE
);

-- ============================================================================
-- 26. MINIMUM PLATFORM CALCULATION
-- ============================================================================

SELECT scheduling.minimum_platforms(
    ARRAY[
        tstzrange(
            '2026-12-08 09:00+05:30',
            '2026-12-08 09:40+05:30',
            '[)'
        ),
        tstzrange(
            '2026-12-08 09:10+05:30',
            '2026-12-08 09:50+05:30',
            '[)'
        ),
        tstzrange(
            '2026-12-08 09:40+05:30',
            '2026-12-08 10:00+05:30',
            '[)'
        )
    ]
);

-- ============================================================================
-- 27. GREEDY INTERVAL SELECTION
-- ============================================================================

SELECT *
FROM scheduling.select_maximum_intervals(
    ARRAY[
        tstzrange(
            '2026-12-08 09:00+05:30',
            '2026-12-08 10:00+05:30',
            '[)'
        ),
        tstzrange(
            '2026-12-08 09:30+05:30',
            '2026-12-08 10:30+05:30',
            '[)'
        ),
        tstzrange(
            '2026-12-08 10:00+05:30',
            '2026-12-08 11:00+05:30',
            '[)'
        ),
        tstzrange(
            '2026-12-08 11:00+05:30',
            '2026-12-08 12:00+05:30',
            '[)'
        )
    ]
);

-- ============================================================================
-- 28. WEIGHTED JOB SCHEDULING
-- ============================================================================

SELECT *
FROM scheduling.optimize_jobs();

-- ============================================================================
-- 29. AVAILABLE MEETING SLOTS
-- ============================================================================

SELECT *
FROM scheduling.find_available_slots(
    1,
    '2026-12-08 09:00:00+05:30',
    '2026-12-08 18:00:00+05:30',
    60
);

-- ============================================================================
-- 30. AGGREGATION AND REPORTING
-- ============================================================================

SELECT
    r.resource_code,
    r.resource_name,
    COUNT(m.meeting_id) AS total_meetings,
    COUNT(*) FILTER (
        WHERE m.status = 'CONFIRMED'
    ) AS confirmed_meetings,
    COUNT(*) FILTER (
        WHERE m.status = 'CANCELLED'
    ) AS cancelled_meetings,
    COALESCE(
        SUM(
            EXTRACT(
                EPOCH FROM (m.end_time - m.start_time)
            ) / 60
        ) FILTER (
            WHERE m.status = 'CONFIRMED'
        ),
        0
    ) AS confirmed_minutes
FROM scheduling.resources r
LEFT JOIN scheduling.meetings m
    ON m.resource_id = r.resource_id
GROUP BY r.resource_id, r.resource_code, r.resource_name
ORDER BY r.resource_code;

-- ============================================================================
-- 31. VALIDATION QUERIES
-- ============================================================================

-- Detect duplicate active resource reservations.
-- The exclusion constraint should prevent such records.

SELECT
    a.meeting_code AS meeting_a,
    b.meeting_code AS meeting_b,
    a.resource_id
FROM scheduling.meetings a
JOIN scheduling.meetings b
    ON a.resource_id = b.resource_id
   AND a.meeting_id < b.meeting_id
   AND tstzrange(
        a.start_time,
        a.end_time,
        '[)'
   ) &&
   tstzrange(
        b.start_time,
        b.end_time,
        '[)'
   )
WHERE a.status = 'CONFIRMED'
  AND b.status = 'CONFIRMED';

-- Find jobs with zero or negative duration.
-- The CHECK constraint prevents these records.

SELECT *
FROM scheduling.jobs
WHERE start_time >= end_time;

-- Identify inactive participants in confirmed meetings.

SELECT DISTINCT
    p.participant_id,
    p.full_name
FROM scheduling.meeting_participants mp
JOIN scheduling.participants p
    ON p.participant_id = mp.participant_id
JOIN scheduling.meetings m
    ON m.meeting_id = mp.meeting_id
WHERE p.active = FALSE
  AND m.status = 'CONFIRMED';

-- ============================================================================
-- 32. TRANSACTION AND CANCELLATION EXAMPLE
-- ============================================================================

-- The following block demonstrates atomic cancellation.
-- It is rolled back so that sample data remains available.

SAVEPOINT before_cancellation;

DO $$
DECLARE
    v_meeting_id BIGINT;
BEGIN
    SELECT meeting_id
    INTO v_meeting_id
    FROM scheduling.meetings
    WHERE meeting_code = 'MTG003'
    FOR UPDATE;

    IF v_meeting_id IS NULL THEN
        RAISE EXCEPTION 'Sample meeting not found';
    END IF;

    CALL scheduling.cancel_meeting(v_meeting_id);
END;
$$;

ROLLBACK TO SAVEPOINT before_cancellation;

RELEASE SAVEPOINT before_cancellation;

-- ============================================================================
-- 33. QUERY PLANNING
-- ============================================================================

EXPLAIN
SELECT *
FROM scheduling.meetings
WHERE resource_id = 1
  AND status = 'CONFIRMED'
  AND start_time < '2026-12-08 17:00:00+05:30'
  AND end_time > '2026-12-08 09:00:00+05:30';

-- ============================================================================
-- 34. DATABASE PERMISSION EXAMPLE
-- ============================================================================

-- Production deployment should create dedicated database roles.
-- These grants demonstrate separation between reading and booking.

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_roles WHERE rolname = 'scheduling_reader'
    ) THEN
        CREATE ROLE scheduling_reader NOLOGIN;
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM pg_roles WHERE rolname = 'scheduling_operator'
    ) THEN
        CREATE ROLE scheduling_operator NOLOGIN;
    END IF;
END;
$$;

GRANT USAGE ON SCHEMA scheduling TO scheduling_reader;
GRANT SELECT ON ALL TABLES IN SCHEMA scheduling TO scheduling_reader;

GRANT USAGE ON SCHEMA scheduling TO scheduling_operator;
GRANT SELECT ON ALL TABLES IN SCHEMA scheduling_operator;
GRANT EXECUTE ON FUNCTION scheduling.book_meeting(
    VARCHAR, VARCHAR, BIGINT, TIMESTAMPTZ,
    TIMESTAMPTZ, BIGINT, BIGINT[]
) TO scheduling_operator;

GRANT EXECUTE ON PROCEDURE scheduling.cancel_meeting(BIGINT)
TO scheduling_operator;

-- ============================================================================
-- 35. FINAL REPORT
-- ============================================================================

SELECT
    'Resources' AS entity,
    COUNT(*) AS total_records
FROM scheduling.resources

UNION ALL

SELECT
    'Participants',
    COUNT(*)
FROM scheduling.participants

UNION ALL

SELECT
    'Jobs',
    COUNT(*)
FROM scheduling.jobs

UNION ALL

SELECT
    'Meetings',
    COUNT(*)
FROM scheduling.meetings;

COMMIT;
