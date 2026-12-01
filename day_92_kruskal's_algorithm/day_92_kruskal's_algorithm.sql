-- ============================================================
-- KRUSKAL'S ALGORITHM
-- PostgreSQL 14+
-- Weighted undirected graphs and minimum spanning forests.
-- ============================================================

BEGIN;

CREATE SCHEMA IF NOT EXISTS kruskal_lab;

SET search_path TO kruskal_lab, public;

-- ------------------------------------------------------------
-- 1. GRAPH DOMAIN
-- ------------------------------------------------------------

CREATE TABLE IF NOT EXISTS graph (
    graph_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    graph_name VARCHAR(150) NOT NULL UNIQUE,
    description TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS vertex (
    vertex_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    graph_id BIGINT NOT NULL
        REFERENCES graph(graph_id) ON DELETE CASCADE,
    vertex_name VARCHAR(150) NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    UNIQUE (graph_id, vertex_name),
    UNIQUE (graph_id, vertex_id)
);

CREATE TABLE IF NOT EXISTS graph_edge (
    edge_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    graph_id BIGINT NOT NULL,
    source_vertex_id BIGINT NOT NULL,
    target_vertex_id BIGINT NOT NULL,
    weight NUMERIC(18, 4) NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    FOREIGN KEY (graph_id, source_vertex_id)
        REFERENCES vertex(graph_id, vertex_id)
        ON DELETE CASCADE,

    FOREIGN KEY (graph_id, target_vertex_id)
        REFERENCES vertex(graph_id, vertex_id)
        ON DELETE CASCADE,

    CHECK (source_vertex_id <> target_vertex_id),
    CHECK (weight > '-99999999999999.9999'::NUMERIC),
    CHECK (weight < '99999999999999.9999'::NUMERIC)
);

CREATE INDEX IF NOT EXISTS idx_vertex_graph
    ON vertex(graph_id);

CREATE INDEX IF NOT EXISTS idx_edge_graph_weight
    ON graph_edge(graph_id, weight, edge_id);

CREATE INDEX IF NOT EXISTS idx_edge_source
    ON graph_edge(graph_id, source_vertex_id);

CREATE INDEX IF NOT EXISTS idx_edge_target
    ON graph_edge(graph_id, target_vertex_id);

-- ------------------------------------------------------------
-- 2. EXECUTION AND RESULT TABLES
-- ------------------------------------------------------------

CREATE TABLE IF NOT EXISTS mst_run (
    run_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    graph_id BIGINT NOT NULL
        REFERENCES graph(graph_id) ON DELETE CASCADE,

    run_status VARCHAR(20) NOT NULL DEFAULT 'RUNNING',
    require_connected BOOLEAN NOT NULL DEFAULT TRUE,

    vertex_count INTEGER NOT NULL DEFAULT 0,
    edge_count INTEGER NOT NULL DEFAULT 0,
    selected_edge_count INTEGER NOT NULL DEFAULT 0,
    rejected_edge_count INTEGER NOT NULL DEFAULT 0,
    component_count INTEGER NOT NULL DEFAULT 0,

    total_weight NUMERIC(24, 4) NOT NULL DEFAULT 0,
    started_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    completed_at TIMESTAMPTZ,
    error_message TEXT,

    CHECK (
        run_status IN (
            'RUNNING',
            'COMPLETED',
            'DISCONNECTED',
            'FAILED'
        )
    ),

    CHECK (vertex_count >= 0),
    CHECK (edge_count >= 0),
    CHECK (selected_edge_count >= 0),
    CHECK (rejected_edge_count >= 0),
    CHECK (component_count >= 0)
);

CREATE INDEX IF NOT EXISTS idx_mst_run_graph_time
    ON mst_run(graph_id, started_at DESC);

CREATE TABLE IF NOT EXISTS mst_edge (
    run_id BIGINT NOT NULL
        REFERENCES mst_run(run_id) ON DELETE CASCADE,

    edge_id BIGINT NOT NULL
        REFERENCES graph_edge(edge_id),

    selection_order INTEGER NOT NULL,
    weight NUMERIC(18, 4) NOT NULL,

    PRIMARY KEY (run_id, edge_id),
    UNIQUE (run_id, selection_order),
    CHECK (selection_order > 0)
);

CREATE TABLE IF NOT EXISTS edge_evaluation (
    evaluation_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    run_id BIGINT NOT NULL
        REFERENCES mst_run(run_id) ON DELETE CASCADE,

    edge_id BIGINT NOT NULL
        REFERENCES graph_edge(edge_id),

    processing_order INTEGER NOT NULL,
    decision VARCHAR(20) NOT NULL,
    components_remaining INTEGER NOT NULL,

    CHECK (decision IN ('SELECTED', 'CYCLE_REJECTED')),
    CHECK (processing_order > 0),
    CHECK (components_remaining >= 0),

    UNIQUE (run_id, edge_id),
    UNIQUE (run_id, processing_order)
);

-- ------------------------------------------------------------
-- 3. IMMUTABILITY OF COMPLETED RUN RESULTS
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION prevent_completed_run_change()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_status VARCHAR(20);
BEGIN
    SELECT run_status
    INTO v_status
    FROM mst_run
    WHERE run_id = COALESCE(NEW.run_id, OLD.run_id);

    IF v_status <> 'RUNNING' THEN
        RAISE EXCEPTION
            'Results cannot be changed after run completion.';
    END IF;

    IF TG_OP = 'DELETE' THEN
        RETURN OLD;
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_mst_edge_immutable ON mst_edge;

CREATE TRIGGER trg_mst_edge_immutable
BEFORE INSERT OR UPDATE OR DELETE ON mst_edge
FOR EACH ROW
EXECUTE FUNCTION prevent_completed_run_change();

DROP TRIGGER IF EXISTS trg_evaluation_immutable ON edge_evaluation;

CREATE TRIGGER trg_evaluation_immutable
BEFORE INSERT OR UPDATE OR DELETE ON edge_evaluation
FOR EACH ROW
EXECUTE FUNCTION prevent_completed_run_change();

-- ------------------------------------------------------------
-- 4. INPUT VALIDATION
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION validate_graph_input(
    p_graph_id BIGINT
)
RETURNS TABLE (
    vertices INTEGER,
    edges INTEGER,
    valid BOOLEAN
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_exists BOOLEAN;
    v_vertices INTEGER;
    v_edges INTEGER;
BEGIN
    SELECT EXISTS (
        SELECT 1
        FROM graph
        WHERE graph_id = p_graph_id
    )
    INTO v_exists;

    IF NOT v_exists THEN
        RAISE EXCEPTION 'Graph % does not exist.', p_graph_id;
    END IF;

    SELECT COUNT(*)::INTEGER
    INTO v_vertices
    FROM vertex
    WHERE graph_id = p_graph_id;

    SELECT COUNT(*)::INTEGER
    INTO v_edges
    FROM graph_edge
    WHERE graph_id = p_graph_id;

    RETURN QUERY
    SELECT
        v_vertices,
        v_edges,
        TRUE;
END;
$$;

-- ------------------------------------------------------------
-- 5. KRUSKAL ALGORITHM IMPLEMENTATION
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION compute_kruskal(
    p_graph_id BIGINT,
    p_require_connected BOOLEAN DEFAULT TRUE
)
RETURNS BIGINT
LANGUAGE plpgsql
AS $$
DECLARE
    v_run_id BIGINT;

    v_vertex_count INTEGER;
    v_edge_count INTEGER;
    v_selected_count INTEGER := 0;
    v_rejected_count INTEGER := 0;
    v_components INTEGER;

    v_total_weight NUMERIC(24, 4) := 0;

    v_source BIGINT;
    v_target BIGINT;
    v_edge_id BIGINT;
    v_weight NUMERIC(18, 4);

    v_root_source INTEGER;
    v_root_target INTEGER;
    v_next INTEGER;

    v_parent INTEGER[];
    v_rank INTEGER[];

    v_vertex_map JSONB;
    v_vertex_index INTEGER;
    v_processing_order INTEGER := 0;

    v_status VARCHAR(20);
BEGIN
    -- Serialize computations for the same graph.
    -- The graph row acts as the coordination lock.
    PERFORM 1
    FROM graph
    WHERE graph_id = p_graph_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Graph % does not exist.', p_graph_id;
    END IF;

    -- A graph must not change while the algorithm is running.
    SELECT COUNT(*)::INTEGER
    INTO v_vertex_count
    FROM vertex
    WHERE graph_id = p_graph_id;

    SELECT COUNT(*)::INTEGER
    INTO v_edge_count
    FROM graph_edge
    WHERE graph_id = p_graph_id;

    INSERT INTO mst_run (
        graph_id,
        run_status,
        require_connected,
        vertex_count,
        edge_count,
        component_count
    )
    VALUES (
        p_graph_id,
        'RUNNING',
        p_require_connected,
        v_vertex_count,
        v_edge_count,
        v_vertex_count
    )
    RETURNING run_id INTO v_run_id;

    -- Empty graph has zero components.
    IF v_vertex_count = 0 THEN
        UPDATE mst_run
        SET
            run_status = 'COMPLETED',
            completed_at = CURRENT_TIMESTAMP,
            component_count = 0
        WHERE run_id = v_run_id;

        RETURN v_run_id;
    END IF;

    -- Map arbitrary BIGINT vertex IDs to contiguous DSU indices.
    SELECT jsonb_object_agg(vertex_id::TEXT, position)
    INTO v_vertex_map
    FROM (
        SELECT
            vertex_id,
            ROW_NUMBER() OVER (
                ORDER BY vertex_id
            )::INTEGER AS position
        FROM vertex
        WHERE graph_id = p_graph_id
    ) mapped_vertices;

    v_parent := ARRAY(
        SELECT generate_series(1, v_vertex_count)
    );

    v_rank := ARRAY(
        SELECT 0
        FROM generate_series(1, v_vertex_count)
    );

    v_components := v_vertex_count;

    -- Greedy edge sorting.
    -- Edge ID provides deterministic tie-breaking.
    FOR v_edge_id, v_source, v_target, v_weight
    IN
        SELECT
            edge_id,
            source_vertex_id,
            target_vertex_id,
            weight
        FROM graph_edge
        WHERE graph_id = p_graph_id
        ORDER BY weight ASC, edge_id ASC
    LOOP
        v_processing_order := v_processing_order + 1;

        v_vertex_index := (
            v_vertex_map ->> v_source::TEXT
        )::INTEGER;

        v_root_source := v_vertex_index;

        -- Find source representative.
        WHILE v_parent[v_root_source] <> v_root_source LOOP
            v_root_source := v_parent[v_root_source];
        END LOOP;

        -- Path compression for source.
        WHILE v_parent[v_vertex_index] <> v_vertex_index LOOP
            v_next := v_parent[v_vertex_index];
            v_parent[v_vertex_index] := v_root_source;
            v_vertex_index := v_next;
        END LOOP;

        v_vertex_index := (
            v_vertex_map ->> v_target::TEXT
        )::INTEGER;

        v_root_target := v_vertex_index;

        -- Find target representative.
        WHILE v_parent[v_root_target] <> v_root_target LOOP
            v_root_target := v_parent[v_root_target];
        END LOOP;

        -- Path compression for target.
        WHILE v_parent[v_vertex_index] <> v_vertex_index LOOP
            v_next := v_parent[v_vertex_index];
            v_parent[v_vertex_index] := v_root_target;
            v_vertex_index := v_next;
        END LOOP;

        IF v_root_source <> v_root_target THEN

            -- Union by rank.
            IF v_rank[v_root_source] < v_rank[v_root_target] THEN
                v_next := v_root_source;
                v_root_source := v_root_target;
                v_root_target := v_next;
            END IF;

            v_parent[v_root_target] := v_root_source;

            IF v_rank[v_root_source] = v_rank[v_root_target] THEN
                v_rank[v_root_source] :=
                    v_rank[v_root_source] + 1;
            END IF;

            v_components := v_components - 1;
            v_selected_count := v_selected_count + 1;
            v_total_weight := v_total_weight + v_weight;

            INSERT INTO mst_edge (
                run_id,
                edge_id,
                selection_order,
                weight
            )
            VALUES (
                v_run_id,
                v_edge_id,
                v_selected_count,
                v_weight
            );

            INSERT INTO edge_evaluation (
                run_id,
                edge_id,
                processing_order,
                decision,
                components_remaining
            )
            VALUES (
                v_run_id,
                v_edge_id,
                v_processing_order,
                'SELECTED',
                v_components
            );

        ELSE
            v_rejected_count := v_rejected_count + 1;

            INSERT INTO edge_evaluation (
                run_id,
                edge_id,
                processing_order,
                decision,
                components_remaining
            )
            VALUES (
                v_run_id,
                v_edge_id,
                v_processing_order,
                'CYCLE_REJECTED',
                v_components
            );
        END IF;

        -- Stop when V-1 edges have been selected.
        IF v_selected_count = v_vertex_count - 1 THEN
            EXIT;
        END IF;
    END LOOP;

    IF v_components > 1 THEN
        v_status := 'DISCONNECTED';
    ELSE
        v_status := 'COMPLETED';
    END IF;

    UPDATE mst_run
    SET
        run_status = v_status,
        selected_edge_count = v_selected_count,
        rejected_edge_count = v_rejected_count,
        component_count = v_components,
        total_weight = v_total_weight,
        completed_at = CURRENT_TIMESTAMP,
        error_message = CASE
            WHEN v_status = 'DISCONNECTED'
            THEN 'Graph contains multiple connected components.'
            ELSE NULL
        END
    WHERE run_id = v_run_id;

    IF p_require_connected AND v_status = 'DISCONNECTED' THEN
        RAISE EXCEPTION
            'Graph % is disconnected. Components: %.',
            p_graph_id,
            v_components;
    END IF;

    RETURN v_run_id;

EXCEPTION
    WHEN OTHERS THEN
        -- A raised exception rolls back the function's transaction
        -- changes, including the RUNNING record and partial results.
        RAISE;
END;
$$;

-- ------------------------------------------------------------
-- 6. ELIGIBILITY AND REPORTING VIEWS
-- ------------------------------------------------------------

CREATE OR REPLACE VIEW mst_run_report AS
SELECT
    r.run_id,
    g.graph_name,
    r.run_status,
    r.vertex_count,
    r.edge_count,
    r.selected_edge_count,
    r.rejected_edge_count,
    r.component_count,
    r.total_weight,
    r.require_connected,
    CASE
        WHEN r.vertex_count = 0 THEN TRUE
        WHEN r.component_count = 1 THEN TRUE
        ELSE FALSE
    END AS is_spanning_tree,
    r.started_at,
    r.completed_at,
    r.error_message
FROM mst_run r
JOIN graph g
    ON g.graph_id = r.graph_id;

CREATE OR REPLACE VIEW mst_selected_edge_report AS
SELECT
    r.run_id,
    g.graph_name,
    me.selection_order,
    source_vertex.vertex_name AS source_vertex,
    target_vertex.vertex_name AS target_vertex,
    me.weight
FROM mst_edge me
JOIN mst_run r
    ON r.run_id = me.run_id
JOIN graph_edge e
    ON e.edge_id = me.edge_id
JOIN graph g
    ON g.graph_id = r.graph_id
JOIN vertex source_vertex
    ON source_vertex.vertex_id = e.source_vertex_id
JOIN vertex target_vertex
    ON target_vertex.vertex_id = e.target_vertex_id;

-- ------------------------------------------------------------
-- 7. SAMPLE DATA
-- ------------------------------------------------------------

INSERT INTO graph (graph_name, description)
VALUES
    (
        'Enterprise-Network',
        'Weighted network connecting six enterprise data centers.'
    ),
    (
        'Disconnected-Network',
        'Graph containing two separate components.'
    ),
    (
        'Negative-Weight-Network',
        'Graph demonstrating negative edge weights.'
    ),
    (
        'Single-Vertex-Network',
        'Graph with one vertex and no edges.'
    ),
    (
        'Empty-Network',
        'Graph with no vertices or edges.'
    )
ON CONFLICT (graph_name) DO NOTHING;

-- Main network vertices.
INSERT INTO vertex (graph_id, vertex_name)
SELECT g.graph_id, v.vertex_name
FROM graph g
CROSS JOIN (
    VALUES
        ('A'), ('B'), ('C'), ('D'), ('E'), ('F')
) AS v(vertex_name)
WHERE g.graph_name = 'Enterprise-Network'
ON CONFLICT (graph_id, vertex_name) DO NOTHING;

-- Main network weighted edges.
INSERT INTO graph_edge (
    graph_id,
    source_vertex_id,
    target_vertex_id,
    weight
)
SELECT
    g.graph_id,
    source_vertex.vertex_id,
    target_vertex.vertex_id,
    edge_data.weight
FROM graph g
JOIN (
    VALUES
        ('A', 'B', 4.0::NUMERIC),
        ('A', 'C', 3.0::NUMERIC),
        ('B', 'C', 1.0::NUMERIC),
        ('B', 'D', 2.0::NUMERIC),
        ('C', 'D', 4.0::NUMERIC),
        ('C', 'E', 5.0::NUMERIC),
        ('D', 'E', 2.0::NUMERIC),
        ('D', 'F', 6.0::NUMERIC),
        ('E', 'F', 3.0::NUMERIC)
) AS edge_data(source_name, target_name, weight)
    ON TRUE
JOIN vertex source_vertex
    ON source_vertex.graph_id = g.graph_id
    AND source_vertex.vertex_name = edge_data.source_name
JOIN vertex target_vertex
    ON target_vertex.graph_id = g.graph_id
    AND target_vertex.vertex_name = edge_data.target_name
WHERE g.graph_name = 'Enterprise-Network'
AND NOT EXISTS (
    SELECT 1
    FROM graph_edge existing
    WHERE existing.graph_id = g.graph_id
      AND existing.source_vertex_id = source_vertex.vertex_id
      AND existing.target_vertex_id = target_vertex.vertex_id
      AND existing.weight = edge_data.weight
);

-- Disconnected graph.
INSERT INTO vertex (graph_id, vertex_name)
SELECT g.graph_id, v.vertex_name
FROM graph g
CROSS JOIN (
    VALUES ('A'), ('B'), ('C'), ('X'), ('Y')
) AS v(vertex_name)
WHERE g.graph_name = 'Disconnected-Network'
ON CONFLICT (graph_id, vertex_name) DO NOTHING;

INSERT INTO graph_edge (
    graph_id,
    source_vertex_id,
    target_vertex_id,
    weight
)
SELECT
    g.graph_id,
    s.vertex_id,
    t.vertex_id,
    e.weight
FROM graph g
JOIN (
    VALUES
        ('A', 'B', 2.0::NUMERIC),
        ('B', 'C', 3.0::NUMERIC),
        ('X', 'Y', 1.0::NUMERIC)
) AS e(source_name, target_name, weight)
    ON TRUE
JOIN vertex s
    ON s.graph_id = g.graph_id
    AND s.vertex_name = e.source_name
JOIN vertex t
    ON t.graph_id = g.graph_id
    AND t.vertex_name = e.target_name
WHERE g.graph_name = 'Disconnected-Network'
AND NOT EXISTS (
    SELECT 1
    FROM graph_edge existing
    WHERE existing.graph_id = g.graph_id
      AND existing.source_vertex_id = s.vertex_id
      AND existing.target_vertex_id = t.vertex_id
      AND existing.weight = e.weight
);

-- Negative-weight graph.
INSERT INTO vertex (graph_id, vertex_name)
SELECT g.graph_id, v.vertex_name
FROM graph g
CROSS JOIN (
    VALUES ('P'), ('Q'), ('R'), ('S')
) AS v(vertex_name)
WHERE g.graph_name = 'Negative-Weight-Network'
ON CONFLICT (graph_id, vertex_name) DO NOTHING;

INSERT INTO graph_edge (
    graph_id,
    source_vertex_id,
    target_vertex_id,
    weight
)
SELECT
    g.graph_id,
    s.vertex_id,
    t.vertex_id,
    e.weight
FROM graph g
JOIN (
    VALUES
        ('P', 'Q', -5.0::NUMERIC),
        ('Q', 'R', 2.0::NUMERIC),
        ('P', 'R', 4.0::NUMERIC),
        ('R', 'S', -1.0::NUMERIC),
        ('Q', 'S', 3.0::NUMERIC)
) AS e(source_name, target_name, weight)
    ON TRUE
JOIN vertex s
    ON s.graph_id = g.graph_id
    AND s.vertex_name = e.source_name
JOIN vertex t
    ON t.graph_id = g.graph_id
    AND t.vertex_name = e.target_name
WHERE g.graph_name = 'Negative-Weight-Network'
AND NOT EXISTS (
    SELECT 1
    FROM graph_edge existing
    WHERE existing.graph_id = g.graph_id
      AND existing.source_vertex_id = s.vertex_id
      AND existing.target_vertex_id = t.vertex_id
      AND existing.weight = e.weight
);

-- Single vertex.
INSERT INTO vertex (graph_id, vertex_name)
SELECT graph_id, 'ONLY'
FROM graph
WHERE graph_name = 'Single-Vertex-Network'
ON CONFLICT (graph_id, vertex_name) DO NOTHING;

-- ------------------------------------------------------------
-- 8. EXECUTION
-- ------------------------------------------------------------

-- Successful MST.
SELECT compute_kruskal(
    graph_id,
    TRUE
) AS main_mst_run_id
FROM graph
WHERE graph_name = 'Enterprise-Network';

-- Minimum spanning forest.
SELECT compute_kruskal(
    graph_id,
    FALSE
) AS forest_run_id
FROM graph
WHERE graph_name = 'Disconnected-Network';

-- Negative weights.
SELECT compute_kruskal(
    graph_id,
    TRUE
) AS negative_weight_run_id
FROM graph
WHERE graph_name = 'Negative-Weight-Network';

-- Single vertex.
SELECT compute_kruskal(
    graph_id,
    TRUE
) AS single_vertex_run_id
FROM graph
WHERE graph_name = 'Single-Vertex-Network';

-- Empty graph.
SELECT compute_kruskal(
    graph_id,
    TRUE
) AS empty_graph_run_id
FROM graph
WHERE graph_name = 'Empty-Network';

-- ------------------------------------------------------------
-- 9. RETRIEVAL
-- ------------------------------------------------------------

SELECT *
FROM mst_run_report
ORDER BY run_id;

SELECT *
FROM mst_selected_edge_report
ORDER BY run_id, selection_order;

-- ------------------------------------------------------------
-- 10. EDGE DECISION REPORT
-- ------------------------------------------------------------

SELECT
    r.run_id,
    g.graph_name,
    ev.processing_order,
    source_vertex.vertex_name AS source_vertex,
    target_vertex.vertex_name AS target_vertex,
    e.weight,
    ev.decision,
    ev.components_remaining
FROM edge_evaluation ev
JOIN mst_run r
    ON r.run_id = ev.run_id
JOIN graph g
    ON g.graph_id = r.graph_id
JOIN graph_edge e
    ON e.edge_id = ev.edge_id
JOIN vertex source_vertex
    ON source_vertex.vertex_id = e.source_vertex_id
JOIN vertex target_vertex
    ON target_vertex.vertex_id = e.target_vertex_id
ORDER BY r.run_id, ev.processing_order;

-- ------------------------------------------------------------
-- 11. AGGREGATION
-- ------------------------------------------------------------

SELECT
    g.graph_name,
    COUNT(DISTINCT r.run_id) AS execution_count,
    MIN(r.total_weight) AS minimum_observed_weight,
    MAX(r.total_weight) AS maximum_observed_weight,
    AVG(r.total_weight) AS average_weight,
    SUM(r.selected_edge_count) AS total_selected_edges
FROM graph g
LEFT JOIN mst_run r
    ON r.graph_id = g.graph_id
GROUP BY g.graph_id, g.graph_name
ORDER BY g.graph_name;

-- ------------------------------------------------------------
-- 12. VALIDATION
-- ------------------------------------------------------------

SELECT
    r.run_id,
    r.graph_id,
    r.vertex_count,
    r.selected_edge_count,
    r.component_count,
    CASE
        WHEN r.vertex_count = 0 THEN
            r.selected_edge_count = 0
        ELSE
            r.selected_edge_count =
                r.vertex_count - r.component_count
    END AS forest_edge_count_valid,
    CASE
        WHEN r.vertex_count = 0 THEN TRUE
        WHEN r.component_count = 1 THEN
            r.selected_edge_count = r.vertex_count - 1
        ELSE TRUE
    END AS spanning_tree_count_valid
FROM mst_run r
ORDER BY r.run_id;

-- Verify selected edge weight equals the recorded total.
SELECT
    r.run_id,
    r.total_weight,
    COALESCE(SUM(me.weight), 0) AS calculated_weight,
    r.total_weight = COALESCE(SUM(me.weight), 0)
        AS weight_consistent
FROM mst_run r
LEFT JOIN mst_edge me
    ON me.run_id = r.run_id
GROUP BY r.run_id, r.total_weight
ORDER BY r.run_id;

-- ------------------------------------------------------------
-- 13. CTE-BASED REPORTING
-- ------------------------------------------------------------

WITH selected_summary AS (
    SELECT
        run_id,
        COUNT(*) AS selected_count,
        SUM(weight) AS selected_weight
    FROM mst_edge
    GROUP BY run_id
),
evaluation_summary AS (
    SELECT
        run_id,
        COUNT(*) FILTER (
            WHERE decision = 'SELECTED'
        ) AS accepted_edges,
        COUNT(*) FILTER (
            WHERE decision = 'CYCLE_REJECTED'
        ) AS cycle_rejections
    FROM edge_evaluation
    GROUP BY run_id
)
SELECT
    r.run_id,
    g.graph_name,
    r.run_status,
    r.vertex_count,
    COALESCE(s.selected_count, 0) AS selected_edges,
    COALESCE(e.cycle_rejections, 0) AS rejected_cycles,
    COALESCE(s.selected_weight, 0) AS verified_weight,
    r.component_count
FROM mst_run r
JOIN graph g
    ON g.graph_id = r.graph_id
LEFT JOIN selected_summary s
    ON s.run_id = r.run_id
LEFT JOIN evaluation_summary e
    ON e.run_id = r.run_id
ORDER BY r.run_id;

-- ------------------------------------------------------------
-- 14. TRANSACTION DEMONSTRATION
-- ------------------------------------------------------------

-- A separate execution is atomic. An exception rolls back
-- its run record and partially inserted result rows.
--
-- Example disconnected strict execution:
--
-- BEGIN;
-- SELECT compute_kruskal(
--     graph_id,
--     TRUE
-- )
-- FROM graph
-- WHERE graph_name = 'Disconnected-Network';
-- ROLLBACK;
--
-- A disconnected graph can be processed successfully by
-- passing FALSE, which stores a minimum spanning forest.

COMMIT;
