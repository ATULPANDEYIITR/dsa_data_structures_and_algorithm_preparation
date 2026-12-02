-- ============================================================
-- DISJOINT SET UNION: POSTGRESQL IMPLEMENTATION
-- ============================================================

CREATE SCHEMA IF NOT EXISTS graph_dsu;

SET search_path TO graph_dsu, public;

-- ============================================================
-- 1. DOMAIN TABLES
-- ============================================================

CREATE TABLE IF NOT EXISTS graph (
    graph_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    graph_name VARCHAR(150) NOT NULL UNIQUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS vertex (
    graph_id BIGINT NOT NULL REFERENCES graph(graph_id)
        ON DELETE CASCADE,
    vertex_id BIGINT NOT NULL,
    vertex_name VARCHAR(150) NOT NULL,
    PRIMARY KEY (graph_id, vertex_id),
    UNIQUE (graph_id, vertex_name)
);

CREATE TABLE IF NOT EXISTS dsu_node (
    graph_id BIGINT NOT NULL,
    vertex_id BIGINT NOT NULL,
    parent_id BIGINT NOT NULL,
    component_size INTEGER NOT NULL DEFAULT 1,
    rank_value INTEGER NOT NULL DEFAULT 0,

    PRIMARY KEY (graph_id, vertex_id),

    FOREIGN KEY (graph_id, vertex_id)
        REFERENCES vertex(graph_id, vertex_id)
        ON DELETE CASCADE,

    FOREIGN KEY (graph_id, parent_id)
        REFERENCES vertex(graph_id, vertex_id)
        DEFERRABLE INITIALLY DEFERRED,

    CHECK (component_size > 0),
    CHECK (rank_value >= 0)
);

CREATE TABLE IF NOT EXISTS graph_edge (
    edge_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    graph_id BIGINT NOT NULL,
    source_id BIGINT NOT NULL,
    target_id BIGINT NOT NULL,
    weight NUMERIC(15, 4) NOT NULL DEFAULT 1,

    FOREIGN KEY (graph_id, source_id)
        REFERENCES vertex(graph_id, vertex_id),

    FOREIGN KEY (graph_id, target_id)
        REFERENCES vertex(graph_id, vertex_id),

    CHECK (source_id <> target_id),
    CHECK (weight NOT IN (
        'NaN'::NUMERIC,
        'Infinity'::NUMERIC,
        '-Infinity'::NUMERIC
    ))
);

CREATE INDEX IF NOT EXISTS idx_graph_edge_source
    ON graph_edge(graph_id, source_id);

CREATE INDEX IF NOT EXISTS idx_graph_edge_target
    ON graph_edge(graph_id, target_id);

CREATE INDEX IF NOT EXISTS idx_graph_edge_weight
    ON graph_edge(graph_id, weight);

CREATE INDEX IF NOT EXISTS idx_dsu_parent
    ON dsu_node(graph_id, parent_id);

-- ============================================================
-- 2. MAKE SET
-- ============================================================

CREATE OR REPLACE FUNCTION make_set(
    p_graph_id BIGINT,
    p_vertex_id BIGINT
)
RETURNS VOID
LANGUAGE plpgsql
AS $$
BEGIN
    INSERT INTO vertex (
        graph_id,
        vertex_id,
        vertex_name
    )
    VALUES (
        p_graph_id,
        p_vertex_id,
        'Vertex ' || p_vertex_id
    )
    ON CONFLICT (graph_id, vertex_id) DO NOTHING;

    INSERT INTO dsu_node (
        graph_id,
        vertex_id,
        parent_id,
        component_size,
        rank_value
    )
    VALUES (
        p_graph_id,
        p_vertex_id,
        p_vertex_id,
        1,
        0
    )
    ON CONFLICT (graph_id, vertex_id) DO NOTHING;
END;
$$;

-- ============================================================
-- 3. FIND WITH PATH COMPRESSION
-- ============================================================

CREATE OR REPLACE FUNCTION find_set(
    p_graph_id BIGINT,
    p_vertex_id BIGINT
)
RETURNS BIGINT
LANGUAGE plpgsql
AS $$
DECLARE
    v_current BIGINT := p_vertex_id;
    v_parent BIGINT;
    v_root BIGINT;
    v_iterations INTEGER := 0;
BEGIN
    LOOP
        SELECT parent_id
        INTO v_parent
        FROM dsu_node
        WHERE graph_id = p_graph_id
          AND vertex_id = v_current;

        IF NOT FOUND THEN
            RAISE EXCEPTION
                'Unknown vertex % in graph %',
                p_vertex_id, p_graph_id;
        END IF;

        IF v_parent = v_current THEN
            v_root := v_current;
            EXIT;
        END IF;

        v_current := v_parent;
        v_iterations := v_iterations + 1;

        IF v_iterations > 100000 THEN
            RAISE EXCEPTION
                'Invalid parent cycle detected in graph %',
                p_graph_id;
        END IF;
    END LOOP;

    -- Compress every node on the path to the root.
    v_current := p_vertex_id;

    LOOP
        EXIT WHEN v_current = v_root;

        SELECT parent_id
        INTO v_parent
        FROM dsu_node
        WHERE graph_id = p_graph_id
          AND vertex_id = v_current;

        UPDATE dsu_node
        SET parent_id = v_root
        WHERE graph_id = p_graph_id
          AND vertex_id = v_current
          AND parent_id <> v_root;

        v_current := v_parent;
    END LOOP;

    RETURN v_root;
END;
$$;

-- ============================================================
-- 4. UNION BY SIZE
-- ============================================================

CREATE OR REPLACE FUNCTION union_set(
    p_graph_id BIGINT,
    p_a BIGINT,
    p_b BIGINT
)
RETURNS BOOLEAN
LANGUAGE plpgsql
AS $$
DECLARE
    v_root_a BIGINT;
    v_root_b BIGINT;
    v_size_a INTEGER;
    v_size_b INTEGER;
BEGIN
    -- Serialize mutations within one graph to avoid
    -- conflicting concurrent parent changes.
    PERFORM pg_advisory_xact_lock(p_graph_id);

    v_root_a := find_set(p_graph_id, p_a);
    v_root_b := find_set(p_graph_id, p_b);

    IF v_root_a = v_root_b THEN
        RETURN FALSE;
    END IF;

    SELECT component_size
    INTO STRICT v_size_a
    FROM dsu_node
    WHERE graph_id = p_graph_id
      AND vertex_id = v_root_a
    FOR UPDATE;

    SELECT component_size
    INTO STRICT v_size_b
    FROM dsu_node
    WHERE graph_id = p_graph_id
      AND vertex_id = v_root_b
    FOR UPDATE;

    IF v_size_a < v_size_b THEN
        v_root_a := v_root_a;
        v_root_b := v_root_b;

        UPDATE dsu_node
        SET parent_id = v_root_a
        WHERE graph_id = p_graph_id
          AND vertex_id = v_root_b;

        UPDATE dsu_node
        SET component_size = v_size_a + v_size_b
        WHERE graph_id = p_graph_id
          AND vertex_id = v_root_a;
    ELSE
        UPDATE dsu_node
        SET parent_id = v_root_a
        WHERE graph_id = p_graph_id
          AND vertex_id = v_root_b;

        UPDATE dsu_node
        SET component_size = v_size_a + v_size_b
        WHERE graph_id = p_graph_id
          AND vertex_id = v_root_a;
    END IF;

    RETURN TRUE;
END;
$$;

-- ============================================================
-- 5. CONNECTIVITY QUERY
-- ============================================================

CREATE OR REPLACE FUNCTION are_connected(
    p_graph_id BIGINT,
    p_a BIGINT,
    p_b BIGINT
)
RETURNS BOOLEAN
LANGUAGE plpgsql
AS $$
BEGIN
    RETURN find_set(p_graph_id, p_a)
        = find_set(p_graph_id, p_b);
END;
$$;

-- ============================================================
-- 6. COMPONENT SIZE
-- ============================================================

CREATE OR REPLACE FUNCTION get_component_size(
    p_graph_id BIGINT,
    p_vertex_id BIGINT
)
RETURNS INTEGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_root BIGINT;
    v_size INTEGER;
BEGIN
    v_root := find_set(p_graph_id, p_vertex_id);

    SELECT component_size
    INTO STRICT v_size
    FROM dsu_node
    WHERE graph_id = p_graph_id
      AND vertex_id = v_root;

    RETURN v_size;
END;
$$;

-- ============================================================
-- 7. COMPONENT COUNT
-- ============================================================

CREATE OR REPLACE FUNCTION get_component_count(
    p_graph_id BIGINT
)
RETURNS BIGINT
LANGUAGE SQL
STABLE
AS $$
    SELECT COUNT(*)
    FROM dsu_node
    WHERE graph_id = p_graph_id
      AND vertex_id = parent_id;
$$;

-- ============================================================
-- 8. GRAPH EDGE PROCESSING
-- ============================================================

CREATE OR REPLACE PROCEDURE process_graph_edges(
    p_graph_id BIGINT
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_edge RECORD;
BEGIN
    -- The procedure executes inside the caller's transaction.
    PERFORM pg_advisory_xact_lock(p_graph_id);

    FOR v_edge IN
        SELECT source_id, target_id
        FROM graph_edge
        WHERE graph_id = p_graph_id
        ORDER BY edge_id
    LOOP
        PERFORM union_set(
            p_graph_id,
            v_edge.source_id,
            v_edge.target_id
        );
    END LOOP;
END;
$$;

-- ============================================================
-- 9. COMPONENT VIEW
-- ============================================================

CREATE OR REPLACE VIEW component_membership AS
SELECT
    v.graph_id,
    v.vertex_id,
    v.vertex_name,
    d.parent_id AS representative,
    d.component_size
FROM vertex v
JOIN dsu_node d
  ON d.graph_id = v.graph_id
 AND d.vertex_id = v.vertex_id;

-- ============================================================
-- 10. SAMPLE DATA
-- ============================================================

INSERT INTO graph (graph_name)
VALUES
    ('Enterprise Network'),
    ('Transport Network')
ON CONFLICT (graph_name) DO NOTHING;

DO $$
DECLARE
    v_enterprise BIGINT;
    v_transport BIGINT;
    i INTEGER;
BEGIN
    SELECT graph_id INTO v_enterprise
    FROM graph
    WHERE graph_name = 'Enterprise Network';

    SELECT graph_id INTO v_transport
    FROM graph
    WHERE graph_name = 'Transport Network';

    FOR i IN 1..8 LOOP
        PERFORM make_set(v_enterprise, i);
    END LOOP;

    FOR i IN 1..6 LOOP
        PERFORM make_set(v_transport, i);
    END LOOP;

    INSERT INTO graph_edge (
        graph_id, source_id, target_id, weight
    )
    VALUES
        (v_enterprise, 1, 2, 4),
        (v_enterprise, 2, 3, 2),
        (v_enterprise, 3, 4, 5),
        (v_enterprise, 5, 6, 3),
        (v_enterprise, 6, 7, 2),
        (v_enterprise, 1, 4, 7),
        (v_enterprise, 7, 5, 8),

        (v_transport, 1, 2, 10),
        (v_transport, 2, 3, 15),
        (v_transport, 4, 5, 12)
    ON CONFLICT DO NOTHING;
END;
$$;

-- ============================================================
-- 11. EXECUTE GRAPH WORKFLOW
-- ============================================================

DO $$
DECLARE
    v_graph_id BIGINT;
BEGIN
    SELECT graph_id INTO v_graph_id
    FROM graph
    WHERE graph_name = 'Enterprise Network';

    PERFORM union_set(v_graph_id, 1, 2);
    PERFORM union_set(v_graph_id, 2, 3);
    PERFORM union_set(v_graph_id, 3, 4);
    PERFORM union_set(v_graph_id, 5, 6);
    PERFORM union_set(v_graph_id, 6, 7);
END;
$$;

-- ============================================================
-- 12. RETRIEVAL
-- ============================================================

SELECT *
FROM graph
ORDER BY graph_id;

SELECT *
FROM vertex
ORDER BY graph_id, vertex_id;

SELECT *
FROM dsu_node
ORDER BY graph_id, vertex_id;

SELECT *
FROM component_membership
ORDER BY graph_id, representative, vertex_id;

-- ============================================================
-- 13. CONNECTIVITY EVALUATION
-- ============================================================

SELECT
    are_connected(
        (SELECT graph_id FROM graph
         WHERE graph_name = 'Enterprise Network'),
        1,
        4
    ) AS vertices_1_and_4_connected;

SELECT
    get_component_size(
        (SELECT graph_id FROM graph
         WHERE graph_name = 'Enterprise Network'),
        1
    ) AS component_size;

-- ============================================================
-- 14. AGGREGATION AND REPORTING
-- ============================================================

SELECT
    graph_id,
    parent_id AS representative,
    COUNT(*) AS actual_members,
    MAX(component_size) AS stored_component_size
FROM dsu_node
GROUP BY graph_id, parent_id
ORDER BY graph_id, representative;

SELECT
    g.graph_name,
    COUNT(DISTINCT v.vertex_id) AS vertex_count,
    COUNT(DISTINCT CASE
        WHEN d.vertex_id = d.parent_id
        THEN d.vertex_id
    END) AS component_count,
    COUNT(e.edge_id) AS edge_count
FROM graph g
LEFT JOIN vertex v
    ON v.graph_id = g.graph_id
LEFT JOIN dsu_node d
    ON d.graph_id = v.graph_id
   AND d.vertex_id = v.vertex_id
LEFT JOIN graph_edge e
    ON e.graph_id = g.graph_id
GROUP BY g.graph_id, g.graph_name
ORDER BY g.graph_id;

-- ============================================================
-- 15. CYCLE DETECTION QUERY
-- ============================================================

-- A failed union identifies an edge that joins vertices
-- already belonging to the same component.
WITH RECURSIVE ordered_edges AS (
    SELECT
        edge_id,
        source_id,
        target_id,
        ROW_NUMBER() OVER (
            PARTITION BY graph_id
            ORDER BY edge_id
        ) AS edge_order
    FROM graph_edge
    WHERE graph_id = (
        SELECT graph_id
        FROM graph
        WHERE graph_name = 'Enterprise Network'
    )
)
SELECT *
FROM ordered_edges
ORDER BY edge_order;

-- ============================================================
-- 16. VALIDATION REPORT
-- ============================================================

SELECT
    d.graph_id,
    d.vertex_id,
    d.parent_id,
    d.component_size,
    CASE
        WHEN root.vertex_id IS NULL THEN 'INVALID ROOT'
        WHEN root.parent_id <> root.vertex_id THEN 'INVALID PARENT'
        ELSE 'VALID ROOT'
    END AS validation_status
FROM dsu_node d
LEFT JOIN dsu_node root
    ON root.graph_id = d.graph_id
   AND root.vertex_id = d.parent_id
ORDER BY d.graph_id, d.vertex_id;

-- ============================================================
-- 17. TRANSACTION AND FAILURE HANDLING
-- ============================================================

-- The following transaction demonstrates atomic processing.
BEGIN;

DO $$
DECLARE
    v_graph_id BIGINT;
BEGIN
    SELECT graph_id INTO v_graph_id
    FROM graph
    WHERE graph_name = 'Transport Network';

    CALL process_graph_edges(v_graph_id);

    RAISE NOTICE 'Transport graph processing completed.';
END;
$$;

COMMIT;

-- Invalid vertex access raises an exception.
-- Run separately when testing the failure:
--
-- SELECT find_set(
--     (SELECT graph_id FROM graph
--      WHERE graph_name = 'Enterprise Network'),
--     9999
-- );

-- ============================================================
-- 18. FINAL COMPONENT REPORT
-- ============================================================

SELECT
    g.graph_name,
    d.graph_id,
    d.vertex_id,
    d.parent_id AS component_representative,
    d.component_size
FROM graph g
JOIN dsu_node d
    ON d.graph_id = g.graph_id
ORDER BY g.graph_name, d.parent_id, d.vertex_id;
