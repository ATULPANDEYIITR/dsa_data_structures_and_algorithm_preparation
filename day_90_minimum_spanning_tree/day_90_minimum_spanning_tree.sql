-- ============================================================
-- MINIMUM SPANNING TREE
-- PostgreSQL 15+
-- Network infrastructure optimization and MST analysis
-- ============================================================

DROP SCHEMA IF EXISTS mst CASCADE;
CREATE SCHEMA mst;

SET search_path TO mst, public;

-- ------------------------------------------------------------
-- 1. DOMAIN MODEL
-- ------------------------------------------------------------

CREATE TABLE networks (
    network_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    network_name VARCHAR(150) NOT NULL UNIQUE,
    description TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE vertices (
    vertex_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    network_id BIGINT NOT NULL
        REFERENCES networks(network_id) ON DELETE CASCADE,
    vertex_code VARCHAR(30) NOT NULL,
    vertex_name VARCHAR(150) NOT NULL,
    location VARCHAR(150),
    enabled BOOLEAN NOT NULL DEFAULT TRUE,
    UNIQUE (network_id, vertex_code),
    UNIQUE (network_id, vertex_id)
);

CREATE TABLE edges (
    edge_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    network_id BIGINT NOT NULL,
    source_vertex_id BIGINT NOT NULL,
    destination_vertex_id BIGINT NOT NULL,
    weight NUMERIC(14, 3) NOT NULL,
    edge_status VARCHAR(20) NOT NULL DEFAULT 'ACTIVE',
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_edge_network
        FOREIGN KEY (network_id)
        REFERENCES networks(network_id)
        ON DELETE CASCADE,

    CONSTRAINT fk_edge_source
        FOREIGN KEY (network_id, source_vertex_id)
        REFERENCES vertices(network_id, vertex_id),

    CONSTRAINT fk_edge_destination
        FOREIGN KEY (network_id, destination_vertex_id)
        REFERENCES vertices(network_id, vertex_id),

    CONSTRAINT chk_edge_vertices
        CHECK (source_vertex_id <> destination_vertex_id),

    CONSTRAINT chk_edge_weight
        CHECK (
            weight > '-1000000000'::NUMERIC
            AND weight < '1000000000'::NUMERIC
        ),

    CONSTRAINT chk_edge_status
        CHECK (edge_status IN ('ACTIVE', 'DISABLED'))
);

CREATE TABLE mst_runs (
    run_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    network_id BIGINT NOT NULL
        REFERENCES networks(network_id) ON DELETE CASCADE,
    algorithm VARCHAR(20) NOT NULL,
    run_status VARCHAR(20) NOT NULL DEFAULT 'PENDING',
    total_weight NUMERIC(18, 3),
    vertex_count INTEGER NOT NULL,
    selected_edge_count INTEGER NOT NULL DEFAULT 0,
    component_count INTEGER NOT NULL,
    executed_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT chk_algorithm
        CHECK (algorithm IN ('KRUSKAL', 'PRIM')),

    CONSTRAINT chk_run_status
        CHECK (
            run_status IN (
                'PENDING',
                'COMPLETED',
                'DISCONNECTED',
                'FAILED'
            )
        ),

    CONSTRAINT chk_run_counts
        CHECK (
            vertex_count >= 0
            AND selected_edge_count >= 0
            AND component_count >= 0
        )
);

CREATE TABLE mst_selected_edges (
    run_id BIGINT NOT NULL
        REFERENCES mst_runs(run_id) ON DELETE CASCADE,
    sequence_number INTEGER NOT NULL,
    edge_id BIGINT NOT NULL
        REFERENCES edges(edge_id),
    selection_weight NUMERIC(14, 3) NOT NULL,

    PRIMARY KEY (run_id, sequence_number),
    UNIQUE (run_id, edge_id),

    CHECK (sequence_number > 0)
);

CREATE TABLE cut_analysis (
    cut_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    network_id BIGINT NOT NULL
        REFERENCES networks(network_id) ON DELETE CASCADE,
    cut_name VARCHAR(120) NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE (network_id, cut_name)
);

CREATE TABLE cut_members (
    cut_id BIGINT NOT NULL
        REFERENCES cut_analysis(cut_id) ON DELETE CASCADE,
    vertex_id BIGINT NOT NULL
        REFERENCES vertices(vertex_id),
    partition_name VARCHAR(10) NOT NULL
        CHECK (partition_name IN ('LEFT', 'RIGHT')),
    PRIMARY KEY (cut_id, vertex_id)
);

-- ------------------------------------------------------------
-- 2. PERFORMANCE INDEXES
-- ------------------------------------------------------------

CREATE INDEX idx_vertices_network
    ON vertices(network_id);

CREATE INDEX idx_edges_network_weight
    ON edges(network_id, weight, edge_id)
    WHERE edge_status = 'ACTIVE';

CREATE INDEX idx_edges_source
    ON edges(network_id, source_vertex_id);

CREATE INDEX idx_edges_destination
    ON edges(network_id, destination_vertex_id);

CREATE INDEX idx_mst_runs_network_time
    ON mst_runs(network_id, executed_at DESC);

CREATE INDEX idx_selected_edges_edge
    ON mst_selected_edges(edge_id);

CREATE INDEX idx_cut_members_partition
    ON cut_members(cut_id, partition_name);

-- ------------------------------------------------------------
-- 3. INTEGRITY TRIGGER
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION validate_cut_vertex_network()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    cut_network BIGINT;
    vertex_network BIGINT;
BEGIN
    SELECT network_id
    INTO cut_network
    FROM cut_analysis
    WHERE cut_id = NEW.cut_id;

    SELECT network_id
    INTO vertex_network
    FROM vertices
    WHERE vertex_id = NEW.vertex_id;

    IF cut_network IS NULL OR vertex_network IS NULL THEN
        RAISE EXCEPTION 'Cut or vertex does not exist';
    END IF;

    IF cut_network <> vertex_network THEN
        RAISE EXCEPTION
            'Cut and vertex must belong to the same network';
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_validate_cut_vertex
BEFORE INSERT OR UPDATE ON cut_members
FOR EACH ROW
EXECUTE FUNCTION validate_cut_vertex_network();

-- ------------------------------------------------------------
-- 4. SAMPLE NETWORK
-- ------------------------------------------------------------

INSERT INTO networks(network_name, description)
VALUES (
    'DATA_CENTER_NETWORK',
    'Weighted links between six enterprise data centers'
);

INSERT INTO vertices(
    network_id,
    vertex_code,
    vertex_name,
    location
)
SELECT
    n.network_id,
    v.vertex_code,
    v.vertex_name,
    v.location
FROM networks n
CROSS JOIN (
    VALUES
        ('A', 'Data Center A', 'Lucknow'),
        ('B', 'Data Center B', 'Delhi'),
        ('C', 'Data Center C', 'Kanpur'),
        ('D', 'Data Center D', 'Jaipur'),
        ('E', 'Data Center E', 'Mumbai'),
        ('F', 'Data Center F', 'Pune')
) AS v(vertex_code, vertex_name, location)
WHERE n.network_name = 'DATA_CENTER_NETWORK';

INSERT INTO edges(
    network_id,
    source_vertex_id,
    destination_vertex_id,
    weight
)
SELECT
    n.network_id,
    source.vertex_id,
    destination.vertex_id,
    data.weight
FROM networks n
CROSS JOIN (
    VALUES
        ('A', 'B', 4.0),
        ('A', 'C', 3.0),
        ('B', 'C', 1.0),
        ('B', 'D', 2.0),
        ('C', 'D', 4.0),
        ('C', 'E', 5.0),
        ('D', 'E', 2.0),
        ('D', 'F', 3.0),
        ('E', 'F', 1.0),
        ('B', 'F', 7.0)
) AS data(source_code, destination_code, weight)
JOIN vertices source
    ON source.network_id = n.network_id
    AND source.vertex_code = data.source_code
JOIN vertices destination
    ON destination.network_id = n.network_id
    AND destination.vertex_code = data.destination_code
WHERE n.network_name = 'DATA_CENTER_NETWORK';

-- ------------------------------------------------------------
-- 5. NETWORK RETRIEVAL
-- ------------------------------------------------------------

CREATE OR REPLACE VIEW active_network_edges AS
SELECT
    e.edge_id,
    n.network_name,
    source.vertex_code AS source_vertex,
    destination.vertex_code AS destination_vertex,
    e.weight
FROM edges e
JOIN networks n
    ON n.network_id = e.network_id
JOIN vertices source
    ON source.vertex_id = e.source_vertex_id
JOIN vertices destination
    ON destination.vertex_id = e.destination_vertex_id
WHERE e.edge_status = 'ACTIVE';

-- ------------------------------------------------------------
-- 6. EDGE VALIDATION
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION validate_network_edges(
    p_network_id BIGINT
)
RETURNS TABLE (
    edge_id BIGINT,
    source_vertex TEXT,
    destination_vertex TEXT,
    edge_weight NUMERIC,
    validation_status TEXT
)
LANGUAGE SQL
STABLE
AS $$
    SELECT
        e.edge_id,
        source.vertex_code::TEXT,
        destination.vertex_code::TEXT,
        e.weight,
        CASE
            WHEN e.source_vertex_id = e.destination_vertex_id
                THEN 'INVALID_SELF_LOOP'
            WHEN e.edge_status <> 'ACTIVE'
                THEN 'INACTIVE'
            ELSE 'VALID'
        END
    FROM edges e
    JOIN vertices source
        ON source.vertex_id = e.source_vertex_id
    JOIN vertices destination
        ON destination.vertex_id = e.destination_vertex_id
    WHERE e.network_id = p_network_id;
$$;

-- ------------------------------------------------------------
-- 7. KRUSKAL MST FUNCTION
--
-- Recursive CTE maintains component labels.
-- The cheapest edge joining two different components is
-- selected at each iteration.
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION calculate_kruskal_mst(
    p_network_id BIGINT
)
RETURNS TABLE (
    sequence_number INTEGER,
    edge_id BIGINT,
    source_vertex TEXT,
    destination_vertex TEXT,
    edge_weight NUMERIC,
    component_count INTEGER
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_vertex_count INTEGER;
    v_component_count INTEGER;
    v_selected_count INTEGER := 0;
    v_source BIGINT;
    v_destination BIGINT;
    v_edge_id BIGINT;
    v_weight NUMERIC;
    v_selected BIGINT[] := ARRAY[]::BIGINT[];
    v_components BIGINT[];
    v_sequence INTEGER := 0;
    v_root_source BIGINT;
    v_root_destination BIGINT;
    v_i INTEGER;
BEGIN
    SELECT COUNT(*)
    INTO v_vertex_count
    FROM vertices
    WHERE network_id = p_network_id
      AND enabled = TRUE;

    SELECT COALESCE(
        array_agg(vertex_id ORDER BY vertex_id),
        ARRAY[]::BIGINT[]
    )
    INTO v_components
    FROM vertices
    WHERE network_id = p_network_id
      AND enabled = TRUE;

    v_component_count := v_vertex_count;

    WHILE v_component_count > 1 LOOP

        SELECT
            e.edge_id,
            e.source_vertex_id,
            e.destination_vertex_id,
            e.weight
        INTO
            v_edge_id,
            v_source,
            v_destination,
            v_weight
        FROM edges e
        WHERE e.network_id = p_network_id
          AND e.edge_status = 'ACTIVE'
          AND NOT (e.edge_id = ANY(v_selected))
        ORDER BY
            e.weight,
            e.edge_id
        LIMIT 1;

        EXIT WHEN NOT FOUND;

        -- Resolve the current component of each endpoint.
        v_root_source := v_source;
        v_root_destination := v_destination;

        FOR v_i IN 1..v_vertex_count LOOP
            IF v_components[v_root_source] <> v_root_source THEN
                v_root_source := v_components[v_root_source];
            END IF;

            IF v_components[v_root_destination] <> v_root_destination THEN
                v_root_destination :=
                    v_components[v_root_destination];
            END IF;
        END LOOP;

        IF v_root_source = v_root_destination THEN
            v_selected := array_append(v_selected, v_edge_id);
            CONTINUE;
        END IF;

        v_sequence := v_sequence + 1;
        v_selected_count := v_selected_count + 1;

        v_selected := array_append(v_selected, v_edge_id);

        -- Merge all vertices belonging to the destination component.
        FOR v_i IN 1..v_vertex_count LOOP
            IF v_components[v_i] = v_root_destination THEN
                v_components[v_i] := v_root_source;
            END IF;
        END LOOP;

        v_component_count := v_component_count - 1;

        RETURN QUERY
        SELECT
            v_sequence,
            e.edge_id,
            source.vertex_code::TEXT,
            destination.vertex_code::TEXT,
            e.weight,
            v_component_count
        FROM edges e
        JOIN vertices source
            ON source.vertex_id = e.source_vertex_id
        JOIN vertices destination
            ON destination.vertex_id = e.destination_vertex_id
        WHERE e.edge_id = v_edge_id;
    END LOOP;

    -- No result rows indicate that no edges could be selected.
END;
$$;

-- ------------------------------------------------------------
-- 8. RUN MST AND PERSIST RESULTS
-- ------------------------------------------------------------

CREATE OR REPLACE PROCEDURE execute_kruskal(
    p_network_id BIGINT
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_vertex_count INTEGER;
    v_selected_count INTEGER;
    v_run_id BIGINT;
    v_component_count INTEGER;
    v_total_weight NUMERIC;
    v_sequence INTEGER := 0;
    v_edge RECORD;
BEGIN
    PERFORM 1
    FROM networks
    WHERE network_id = p_network_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Network does not exist';
    END IF;

    SELECT COUNT(*)
    INTO v_vertex_count
    FROM vertices
    WHERE network_id = p_network_id
      AND enabled = TRUE;

    INSERT INTO mst_runs(
        network_id,
        algorithm,
        run_status,
        vertex_count,
        component_count
    )
    VALUES (
        p_network_id,
        'KRUSKAL',
        'PENDING',
        v_vertex_count,
        v_vertex_count
    )
    RETURNING run_id INTO v_run_id;

    CREATE TEMP TABLE IF NOT EXISTS temporary_mst_edges (
        sequence_number INTEGER,
        edge_id BIGINT,
        edge_weight NUMERIC
    ) ON COMMIT DROP;

    TRUNCATE TABLE temporary_mst_edges;

    FOR v_edge IN
        SELECT *
        FROM calculate_kruskal_mst(p_network_id)
    LOOP
        INSERT INTO temporary_mst_edges
        VALUES (
            v_edge.sequence_number,
            v_edge.edge_id,
            v_edge.edge_weight
        );
    END LOOP;

    SELECT
        COUNT(*),
        COALESCE(SUM(edge_weight), 0)
    INTO
        v_selected_count,
        v_total_weight
    FROM temporary_mst_edges;

    v_component_count :=
        GREATEST(v_vertex_count - v_selected_count, 0);

    INSERT INTO mst_selected_edges(
        run_id,
        sequence_number,
        edge_id,
        selection_weight
    )
    SELECT
        v_run_id,
        sequence_number,
        edge_id,
        edge_weight
    FROM temporary_mst_edges
    ORDER BY sequence_number;

    UPDATE mst_runs
    SET
        selected_edge_count = v_selected_count,
        total_weight = v_total_weight,
        component_count = v_component_count,
        run_status = CASE
            WHEN v_vertex_count = 0 THEN 'COMPLETED'
            WHEN v_selected_count = v_vertex_count - 1
                THEN 'COMPLETED'
            ELSE 'DISCONNECTED'
        END
    WHERE run_id = v_run_id;

    RAISE NOTICE
        'MST run %, selected %, weight %, components %',
        v_run_id,
        v_selected_count,
        v_total_weight,
        v_component_count;
END;
$$;

-- ------------------------------------------------------------
-- 9. CUT PROPERTY ANALYSIS
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION analyze_cut(
    p_cut_id BIGINT
)
RETURNS TABLE (
    edge_id BIGINT,
    source_vertex TEXT,
    destination_vertex TEXT,
    edge_weight NUMERIC,
    minimum_crossing_edge BOOLEAN
)
LANGUAGE SQL
STABLE
AS $$
    WITH crossing_edges AS (
        SELECT
            e.edge_id,
            source.vertex_code AS source_vertex,
            destination.vertex_code AS destination_vertex,
            e.weight
        FROM edges e
        JOIN cut_members left_member
            ON left_member.vertex_id = e.source_vertex_id
           AND left_member.cut_id = p_cut_id
           AND left_member.partition_name = 'LEFT'
        JOIN cut_members right_member
            ON right_member.vertex_id = e.destination_vertex_id
           AND right_member.cut_id = p_cut_id
           AND right_member.partition_name = 'RIGHT'
        JOIN vertices source
            ON source.vertex_id = e.source_vertex_id
        JOIN vertices destination
            ON destination.vertex_id = e.destination_vertex_id
        WHERE e.edge_status = 'ACTIVE'

        UNION ALL

        SELECT
            e.edge_id,
            source.vertex_code,
            destination.vertex_code,
            e.weight
        FROM edges e
        JOIN cut_members right_member
            ON right_member.vertex_id = e.source_vertex_id
           AND right_member.cut_id = p_cut_id
           AND right_member.partition_name = 'RIGHT'
        JOIN cut_members left_member
            ON left_member.vertex_id = e.destination_vertex_id
           AND left_member.cut_id = p_cut_id
           AND left_member.partition_name = 'LEFT'
        JOIN vertices source
            ON source.vertex_id = e.source_vertex_id
        JOIN vertices destination
            ON destination.vertex_id = e.destination_vertex_id
        WHERE e.edge_status = 'ACTIVE'
    ),
    ranked AS (
        SELECT
            *,
            ROW_NUMBER() OVER (
                ORDER BY weight, edge_id
            ) AS edge_rank
        FROM crossing_edges
    )
    SELECT
        edge_id,
        source_vertex::TEXT,
        destination_vertex::TEXT,
        weight,
        edge_rank = 1
    FROM ranked;
$$;

-- ------------------------------------------------------------
-- 10. REPORTING
-- ------------------------------------------------------------

CREATE OR REPLACE VIEW mst_run_report AS
SELECT
    r.run_id,
    n.network_name,
    r.algorithm,
    r.run_status,
    r.vertex_count,
    r.selected_edge_count,
    r.component_count,
    r.total_weight,
    r.executed_at
FROM mst_runs r
JOIN networks n
    ON n.network_id = r.network_id;

-- ------------------------------------------------------------
-- 11. TRANSACTIONAL EXECUTION
-- ------------------------------------------------------------

BEGIN;

CALL execute_kruskal(
    (
        SELECT network_id
        FROM networks
        WHERE network_name = 'DATA_CENTER_NETWORK'
    )
);

COMMIT;

-- ------------------------------------------------------------
-- 12. RETRIEVAL QUERIES
-- ------------------------------------------------------------

SELECT *
FROM active_network_edges
ORDER BY network_name, weight;

SELECT *
FROM mst_run_report
ORDER BY executed_at DESC;

SELECT
    r.run_id,
    source.vertex_code AS source_vertex,
    destination.vertex_code AS destination_vertex,
    se.selection_weight,
    se.sequence_number
FROM mst_selected_edges se
JOIN mst_runs r
    ON r.run_id = se.run_id
JOIN edges e
    ON e.edge_id = se.edge_id
JOIN vertices source
    ON source.vertex_id = e.source_vertex_id
JOIN vertices destination
    ON destination.vertex_id = e.destination_vertex_id
ORDER BY r.run_id, se.sequence_number;

-- ------------------------------------------------------------
-- 13. AGGREGATION AND EVALUATION
-- ------------------------------------------------------------

SELECT
    network_id,
    COUNT(*) AS total_edges,
    MIN(weight) AS minimum_weight,
    MAX(weight) AS maximum_weight,
    AVG(weight) AS average_weight,
    SUM(weight) AS total_available_weight
FROM edges
WHERE edge_status = 'ACTIVE'
GROUP BY network_id;

SELECT
    network_name,
    vertex_count,
    selected_edge_count,
    component_count,
    total_weight,
    CASE
        WHEN run_status = 'COMPLETED'
            THEN 'SPANNING TREE AVAILABLE'
        WHEN run_status = 'DISCONNECTED'
            THEN 'SPANNING TREE UNAVAILABLE'
        ELSE 'NOT COMPLETED'
    END AS eligibility
FROM mst_run_report;

-- ------------------------------------------------------------
-- 14. VALIDATION QUERIES
-- ------------------------------------------------------------

-- A connected MST must have V-1 selected edges.
SELECT
    run_id,
    vertex_count,
    selected_edge_count,
    CASE
        WHEN run_status = 'COMPLETED'
         AND selected_edge_count = vertex_count - 1
            THEN TRUE
        WHEN vertex_count = 0
         AND run_status = 'COMPLETED'
            THEN TRUE
        ELSE FALSE
    END AS structural_count_valid
FROM mst_runs;

-- Verify that selected edges do not create cycles.
WITH RECURSIVE selected_walk AS (
    SELECT
        se.run_id,
        e.source_vertex_id AS origin,
        e.destination_vertex_id AS current_vertex,
        ARRAY[
            e.source_vertex_id,
            e.destination_vertex_id
        ]::BIGINT[] AS visited
    FROM mst_selected_edges se
    JOIN edges e ON e.edge_id = se.edge_id

    UNION ALL

    SELECT
        sw.run_id,
        sw.origin,
        CASE
            WHEN e.source_vertex_id = sw.current_vertex
                THEN e.destination_vertex_id
            ELSE e.source_vertex_id
        END,
        sw.visited || CASE
            WHEN e.source_vertex_id = sw.current_vertex
                THEN e.destination_vertex_id
            ELSE e.source_vertex_id
        END
    FROM selected_walk sw
    JOIN mst_selected_edges se
        ON se.run_id = sw.run_id
    JOIN edges e
        ON e.edge_id = se.edge_id
    WHERE (
        e.source_vertex_id = sw.current_vertex
        OR e.destination_vertex_id = sw.current_vertex
    )
    AND NOT (
        CASE
            WHEN e.source_vertex_id = sw.current_vertex
                THEN e.destination_vertex_id
            ELSE e.source_vertex_id
        END = ANY(sw.visited)
    )
)
SELECT *
FROM mst_run_report
WHERE run_status = 'COMPLETED';

-- ------------------------------------------------------------
-- 15. CUT PROPERTY EXAMPLE
-- ------------------------------------------------------------

INSERT INTO cut_analysis(network_id, cut_name)
SELECT network_id, 'NORTHERN_SOUTHERN_CUT'
FROM networks
WHERE network_name = 'DATA_CENTER_NETWORK';

INSERT INTO cut_members(cut_id, vertex_id, partition_name)
SELECT
    c.cut_id,
    v.vertex_id,
    CASE
        WHEN v.vertex_code IN ('A', 'B', 'C')
            THEN 'LEFT'
        ELSE 'RIGHT'
    END
FROM cut_analysis c
JOIN vertices v
    ON v.network_id = c.network_id
WHERE c.cut_name = 'NORTHERN_SOUTHERN_CUT';

SELECT *
FROM analyze_cut(
    (
        SELECT cut_id
        FROM cut_analysis
        WHERE cut_name = 'NORTHERN_SOUTHERN_CUT'
    )
)
ORDER BY edge_weight;

-- ------------------------------------------------------------
-- 16. FAILURE AND EDGE CASE DATA
-- ------------------------------------------------------------

-- A disconnected network demonstrates minimum spanning forest
-- behavior without modifying the primary network.
INSERT INTO networks(network_name, description)
VALUES (
    'DISCONNECTED_TEST_NETWORK',
    'Two components used to test connectivity detection'
);

INSERT INTO vertices(
    network_id,
    vertex_code,
    vertex_name
)
SELECT
    n.network_id,
    data.vertex_code,
    data.vertex_name
FROM networks n
CROSS JOIN (
    VALUES
        ('X', 'Test Node X'),
        ('Y', 'Test Node Y'),
        ('Z', 'Test Node Z')
) AS data(vertex_code, vertex_name)
WHERE n.network_name = 'DISCONNECTED_TEST_NETWORK';

INSERT INTO edges(
    network_id,
    source_vertex_id,
    destination_vertex_id,
    weight
)
SELECT
    n.network_id,
    source.vertex_id,
    destination.vertex_id,
    5
FROM networks n
JOIN vertices source
    ON source.network_id = n.network_id
   AND source.vertex_code = 'X'
JOIN vertices destination
    ON destination.network_id = n.network_id
   AND destination.vertex_code = 'Y'
WHERE n.network_name = 'DISCONNECTED_TEST_NETWORK';

BEGIN;

CALL execute_kruskal(
    (
        SELECT network_id
        FROM networks
        WHERE network_name = 'DISCONNECTED_TEST_NETWORK'
    )
);

COMMIT;

SELECT *
FROM mst_run_report
WHERE network_name = 'DISCONNECTED_TEST_NETWORK';

-- Invalid self-loops and cross-network edges are rejected by
-- database constraints and the composite foreign keys.
