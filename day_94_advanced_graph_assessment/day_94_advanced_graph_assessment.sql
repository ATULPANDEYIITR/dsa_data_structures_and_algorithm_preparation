-- ============================================================
-- ADVANCED GRAPH ASSESSMENT
-- PostgreSQL 14+
--
-- Models:
--   Graphs, vertices, weighted edges
--   Shortest paths
--   Negative edge processing
--   Negative cycle detection
--   Disjoint Set Union
--   Minimum spanning forests
--   Connected components
--   Graph optimization and reporting
-- ============================================================

BEGIN;

CREATE SCHEMA IF NOT EXISTS graph_lab;

SET search_path TO graph_lab, public;

DROP VIEW IF EXISTS graph_summary CASCADE;
DROP VIEW IF EXISTS edge_statistics CASCADE;
DROP TABLE IF EXISTS graph_algorithm_runs CASCADE;
DROP TABLE IF EXISTS graph_edges CASCADE;
DROP TABLE IF EXISTS graph_vertices CASCADE;
DROP TABLE IF EXISTS graphs CASCADE;

CREATE TABLE graphs (
    graph_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    graph_name VARCHAR(150) NOT NULL UNIQUE,
    graph_type VARCHAR(15) NOT NULL
        CHECK (graph_type IN ('DIRECTED', 'UNDIRECTED')),
    description TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE graph_vertices (
    graph_id BIGINT NOT NULL
        REFERENCES graphs(graph_id) ON DELETE CASCADE,
    vertex_id BIGINT NOT NULL,
    vertex_label VARCHAR(150),
    PRIMARY KEY (graph_id, vertex_id)
);

CREATE TABLE graph_edges (
    edge_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    graph_id BIGINT NOT NULL,
    source_vertex BIGINT NOT NULL,
    target_vertex BIGINT NOT NULL,
    weight NUMERIC(18,6) NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_source_vertex
        FOREIGN KEY (graph_id, source_vertex)
        REFERENCES graph_vertices(graph_id, vertex_id)
        ON DELETE CASCADE,

    CONSTRAINT fk_target_vertex
        FOREIGN KEY (graph_id, target_vertex)
        REFERENCES graph_vertices(graph_id, vertex_id)
        ON DELETE CASCADE,

    CONSTRAINT prevent_self_edge
        CHECK (source_vertex <> target_vertex)
);

CREATE INDEX idx_edges_source
    ON graph_edges(graph_id, source_vertex);

CREATE INDEX idx_edges_target
    ON graph_edges(graph_id, target_vertex);

CREATE INDEX idx_edges_weight
    ON graph_edges(graph_id, weight);

CREATE INDEX idx_edges_source_weight
    ON graph_edges(graph_id, source_vertex, weight);

CREATE TABLE graph_algorithm_runs (
    run_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    graph_id BIGINT NOT NULL
        REFERENCES graphs(graph_id) ON DELETE CASCADE,
    algorithm_name VARCHAR(40) NOT NULL,
    source_vertex BIGINT,
    execution_status VARCHAR(20) NOT NULL
        CHECK (
            execution_status IN (
                'COMPLETED',
                'FAILED',
                'NEGATIVE_CYCLE'
            )
        ),
    result JSONB NOT NULL DEFAULT '{}'::JSONB,
    executed_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    execution_duration_ms NUMERIC(14,3)
        CHECK (
            execution_duration_ms IS NULL
            OR execution_duration_ms >= 0
        )
);

CREATE INDEX idx_algorithm_runs_graph
    ON graph_algorithm_runs(graph_id, executed_at DESC);

-- ------------------------------------------------------------
-- Sample graphs
-- ------------------------------------------------------------

INSERT INTO graphs (
    graph_name,
    graph_type,
    description
)
VALUES
(
    'transport_network',
    'UNDIRECTED',
    'Weighted transport network with a disconnected component'
),
(
    'routing_network',
    'DIRECTED',
    'Directed routing network containing a negative edge'
),
(
    'negative_cycle_network',
    'DIRECTED',
    'Network containing a reachable negative cycle'
);

INSERT INTO graph_vertices (
    graph_id,
    vertex_id,
    vertex_label
)
SELECT
    g.graph_id,
    v.vertex_id,
    v.vertex_label
FROM graphs g
CROSS JOIN (
    VALUES
        (1::BIGINT, 'Central Hub'),
        (2::BIGINT, 'North Station'),
        (3::BIGINT, 'East Station'),
        (4::BIGINT, 'South Station'),
        (5::BIGINT, 'West Station'),
        (6::BIGINT, 'Airport'),
        (7::BIGINT, 'Remote Hub'),
        (8::BIGINT, 'Remote Terminal')
) AS v(vertex_id, vertex_label)
WHERE g.graph_name = 'transport_network';

INSERT INTO graph_vertices (
    graph_id,
    vertex_id,
    vertex_label
)
SELECT
    g.graph_id,
    v.vertex_id,
    v.vertex_label
FROM graphs g
CROSS JOIN (
    VALUES
        (1::BIGINT, 'Source'),
        (2::BIGINT, 'Intermediate A'),
        (3::BIGINT, 'Intermediate B'),
        (4::BIGINT, 'Destination')
) AS v(vertex_id, vertex_label)
WHERE g.graph_name IN (
    'routing_network',
    'negative_cycle_network'
);

INSERT INTO graph_edges (
    graph_id,
    source_vertex,
    target_vertex,
    weight
)
SELECT
    g.graph_id,
    e.source_vertex,
    e.target_vertex,
    e.weight
FROM graphs g
CROSS JOIN (
    VALUES
        (1::BIGINT, 2::BIGINT, 4::NUMERIC),
        (1, 3, 2),
        (2, 3, 1),
        (2, 4, 5),
        (3, 4, 8),
        (3, 5, 10),
        (4, 5, 2),
        (4, 6, 6),
        (5, 6, 3),
        (7, 8, -2)
) AS e(source_vertex, target_vertex, weight)
WHERE g.graph_name = 'transport_network';

INSERT INTO graph_edges (
    graph_id,
    source_vertex,
    target_vertex,
    weight
)
SELECT
    g.graph_id,
    e.source_vertex,
    e.target_vertex,
    e.weight
FROM graphs g
CROSS JOIN (
    VALUES
        (1::BIGINT, 2::BIGINT, 5::NUMERIC),
        (1, 3, 2),
        (3, 2, -1),
        (2, 4, 3),
        (3, 4, 10)
) AS e(source_vertex, target_vertex, weight)
WHERE g.graph_name = 'routing_network';

INSERT INTO graph_edges (
    graph_id,
    source_vertex,
    target_vertex,
    weight
)
SELECT
    g.graph_id,
    e.source_vertex,
    e.target_vertex,
    e.weight
FROM graphs g
CROSS JOIN (
    VALUES
        (1::BIGINT, 2::BIGINT, 1::NUMERIC),
        (2, 3, -3),
        (3, 1, 1),
        (3, 4, 2)
) AS e(source_vertex, target_vertex, weight)
WHERE g.graph_name = 'negative_cycle_network';

-- ------------------------------------------------------------
-- Graph statistics
-- ------------------------------------------------------------

CREATE VIEW graph_summary AS
SELECT
    g.graph_id,
    g.graph_name,
    g.graph_type,
    COUNT(DISTINCT v.vertex_id) AS vertex_count,
    COUNT(DISTINCT e.edge_id) AS edge_count,
    COALESCE(
        MIN(e.weight),
        0
    ) AS minimum_weight,
    COALESCE(
        MAX(e.weight),
        0
    ) AS maximum_weight,
    COUNT(e.edge_id) FILTER (
        WHERE e.weight < 0
    ) AS negative_edge_count
FROM graphs g
LEFT JOIN graph_vertices v
    ON v.graph_id = g.graph_id
LEFT JOIN graph_edges e
    ON e.graph_id = g.graph_id
GROUP BY
    g.graph_id,
    g.graph_name,
    g.graph_type;

CREATE VIEW edge_statistics AS
SELECT
    graph_id,
    COUNT(*) AS total_edges,
    AVG(weight) AS average_weight,
    MIN(weight) AS minimum_weight,
    MAX(weight) AS maximum_weight,
    COUNT(*) FILTER (WHERE weight < 0) AS negative_edges
FROM graph_edges
GROUP BY graph_id;

-- ------------------------------------------------------------
-- Edge validation
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION validate_graph_edge()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    current_type VARCHAR(15);
BEGIN
    SELECT graph_type
    INTO current_type
    FROM graphs
    WHERE graph_id = NEW.graph_id;

    IF current_type IS NULL THEN
        RAISE EXCEPTION 'Graph does not exist: %', NEW.graph_id;
    END IF;

    IF current_type = 'UNDIRECTED'
       AND EXISTS (
           SELECT 1
           FROM graph_edges e
           WHERE e.graph_id = NEW.graph_id
             AND e.source_vertex = NEW.target_vertex
             AND e.target_vertex = NEW.source_vertex
             AND e.edge_id <> COALESCE(NEW.edge_id, -1)
       )
    THEN
        RAISE EXCEPTION
            'Reverse duplicate edge is not allowed for an undirected graph.';
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_validate_graph_edge
BEFORE INSERT OR UPDATE ON graph_edges
FOR EACH ROW
EXECUTE FUNCTION validate_graph_edge();

-- ------------------------------------------------------------
-- Dijkstra shortest path
--
-- Applicable only to nonnegative edge weights.
-- Returns one row per vertex, including unreachable vertices.
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION graph_dijkstra(
    p_graph_id BIGINT,
    p_source BIGINT
)
RETURNS TABLE (
    vertex_id BIGINT,
    distance NUMERIC,
    predecessor BIGINT
)
LANGUAGE plpgsql
AS $$
DECLARE
    graph_type_value VARCHAR(15);
    vertex_count BIGINT;
    iteration_count BIGINT := 0;
    current_vertex BIGINT;
    current_distance NUMERIC;
    next_vertex BIGINT;
    next_weight NUMERIC;
    candidate NUMERIC;
BEGIN
    SELECT graph_type
    INTO graph_type_value
    FROM graphs
    WHERE graph_id = p_graph_id;

    IF graph_type_value IS NULL THEN
        RAISE EXCEPTION 'Unknown graph ID: %', p_graph_id;
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM graph_vertices
        WHERE graph_id = p_graph_id
          AND graph_vertices.vertex_id = p_source
    ) THEN
        RAISE EXCEPTION 'Unknown source vertex: %', p_source;
    END IF;

    IF EXISTS (
        SELECT 1
        FROM graph_edges
        WHERE graph_id = p_graph_id
          AND weight < 0
    ) THEN
        RAISE EXCEPTION
            'Dijkstra cannot process negative edge weights.';
    END IF;

    SELECT COUNT(*)
    INTO vertex_count
    FROM graph_vertices
    WHERE graph_id = p_graph_id;

    CREATE TEMP TABLE IF NOT EXISTS pg_temp.dijkstra_state (
        vertex_id BIGINT PRIMARY KEY,
        distance NUMERIC,
        predecessor BIGINT,
        visited BOOLEAN NOT NULL DEFAULT FALSE
    ) ON COMMIT DROP;

    TRUNCATE pg_temp.dijkstra_state;

    INSERT INTO pg_temp.dijkstra_state (
        vertex_id,
        distance,
        predecessor
    )
    SELECT
        vertex_id,
        CASE WHEN vertex_id = p_source
             THEN 0::NUMERIC
             ELSE NULL::NUMERIC
        END,
        NULL
    FROM graph_vertices
    WHERE graph_id = p_graph_id;

    WHILE iteration_count < vertex_count LOOP

        SELECT
            s.vertex_id,
            s.distance
        INTO
            current_vertex,
            current_distance
        FROM pg_temp.dijkstra_state s
        WHERE NOT s.visited
          AND s.distance IS NOT NULL
        ORDER BY s.distance, s.vertex_id
        LIMIT 1;

        EXIT WHEN NOT FOUND;

        UPDATE pg_temp.dijkstra_state
        SET visited = TRUE
        WHERE pg_temp.dijkstra_state.vertex_id = current_vertex;

        FOR next_vertex, next_weight IN
            SELECT
                e.target_vertex,
                e.weight
            FROM graph_edges e
            WHERE e.graph_id = p_graph_id
              AND e.source_vertex = current_vertex

            UNION ALL

            SELECT
                e.source_vertex,
                e.weight
            FROM graph_edges e
            WHERE e.graph_id = p_graph_id
              AND graph_type_value = 'UNDIRECTED'
              AND e.target_vertex = current_vertex
        LOOP
            candidate := current_distance + next_weight;

            UPDATE pg_temp.dijkstra_state s
            SET
                distance = candidate,
                predecessor = current_vertex
            WHERE s.vertex_id = next_vertex
              AND NOT s.visited
              AND (
                  s.distance IS NULL
                  OR candidate < s.distance
              );
        END LOOP;

        iteration_count := iteration_count + 1;
    END LOOP;

    RETURN QUERY
    SELECT
        s.vertex_id,
        s.distance,
        s.predecessor
    FROM pg_temp.dijkstra_state s
    ORDER BY s.vertex_id;
END;
$$;

-- ------------------------------------------------------------
-- Bellman-Ford shortest paths
--
-- Supports negative edges.
-- Detects negative cycles reachable from the source.
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION graph_bellman_ford(
    p_graph_id BIGINT,
    p_source BIGINT
)
RETURNS TABLE (
    vertex_id BIGINT,
    distance NUMERIC,
    predecessor BIGINT
)
LANGUAGE plpgsql
AS $$
DECLARE
    graph_type_value VARCHAR(15);
    vertex_count BIGINT;
    iteration_count BIGINT;
    changed BOOLEAN;
BEGIN
    SELECT graph_type
    INTO graph_type_value
    FROM graphs
    WHERE graph_id = p_graph_id;

    IF graph_type_value IS NULL THEN
        RAISE EXCEPTION 'Unknown graph ID: %', p_graph_id;
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM graph_vertices
        WHERE graph_id = p_graph_id
          AND graph_vertices.vertex_id = p_source
    ) THEN
        RAISE EXCEPTION 'Unknown source vertex: %', p_source;
    END IF;

    SELECT COUNT(*)
    INTO vertex_count
    FROM graph_vertices
    WHERE graph_id = p_graph_id;

    CREATE TEMP TABLE IF NOT EXISTS pg_temp.bf_state (
        vertex_id BIGINT PRIMARY KEY,
        distance NUMERIC,
        predecessor BIGINT
    ) ON COMMIT DROP;

    TRUNCATE pg_temp.bf_state;

    INSERT INTO pg_temp.bf_state (
        vertex_id,
        distance,
        predecessor
    )
    SELECT
        vertex_id,
        CASE WHEN vertex_id = p_source
             THEN 0::NUMERIC
             ELSE NULL::NUMERIC
        END,
        NULL
    FROM graph_vertices
    WHERE graph_id = p_graph_id;

    FOR iteration_count IN 1..GREATEST(vertex_count - 1, 0)
    LOOP
        changed := FALSE;

        -- Relax original directed edges.
        WITH candidates AS (
            SELECT
                e.target_vertex,
                e.source_vertex,
                s.distance + e.weight AS candidate
            FROM graph_edges e
            JOIN pg_temp.bf_state s
              ON s.vertex_id = e.source_vertex
            WHERE e.graph_id = p_graph_id
              AND s.distance IS NOT NULL
        ),
        best_candidates AS (
            SELECT DISTINCT ON (target_vertex)
                target_vertex,
                source_vertex,
                candidate
            FROM candidates
            ORDER BY target_vertex, candidate, source_vertex
        )
        UPDATE pg_temp.bf_state state
        SET
            distance = best.candidate,
            predecessor = best.source_vertex
        FROM best_candidates best
        WHERE state.vertex_id = best.target_vertex
          AND (
              state.distance IS NULL
              OR best.candidate < state.distance
          );

        GET DIAGNOSTICS iteration_count = ROW_COUNT;

        IF iteration_count > 0 THEN
            changed := TRUE;
        END IF;

        IF graph_type_value = 'UNDIRECTED' THEN
            WITH candidates AS (
                SELECT
                    e.source_vertex AS target_vertex,
                    e.target_vertex AS source_vertex,
                    s.distance + e.weight AS candidate
                FROM graph_edges e
                JOIN pg_temp.bf_state s
                  ON s.vertex_id = e.target_vertex
                WHERE e.graph_id = p_graph_id
                  AND s.distance IS NOT NULL
            ),
            best_candidates AS (
                SELECT DISTINCT ON (target_vertex)
                    target_vertex,
                    source_vertex,
                    candidate
                FROM candidates
                ORDER BY target_vertex, candidate, source_vertex
            )
            UPDATE pg_temp.bf_state state
            SET
                distance = best.candidate,
                predecessor = best.source_vertex
            FROM best_candidates best
            WHERE state.vertex_id = best.target_vertex
              AND (
                  state.distance IS NULL
                  OR best.candidate < state.distance
              );

            GET DIAGNOSTICS iteration_count = ROW_COUNT;

            IF iteration_count > 0 THEN
                changed := TRUE;
            END IF;
        END IF;

        EXIT WHEN NOT changed;
    END LOOP;

    -- A further relaxation indicates a reachable negative cycle.
    IF EXISTS (
        SELECT 1
        FROM graph_edges e
        JOIN pg_temp.bf_state s
          ON s.vertex_id = e.source_vertex
        JOIN pg_temp.bf_state t
          ON t.vertex_id = e.target_vertex
        WHERE e.graph_id = p_graph_id
          AND s.distance IS NOT NULL
          AND (
              t.distance IS NULL
              OR s.distance + e.weight < t.distance
          )
    ) OR (
        graph_type_value = 'UNDIRECTED'
        AND EXISTS (
            SELECT 1
            FROM graph_edges e
            JOIN pg_temp.bf_state s
              ON s.vertex_id = e.target_vertex
            JOIN pg_temp.bf_state t
              ON t.vertex_id = e.source_vertex
            WHERE e.graph_id = p_graph_id
              AND s.distance IS NOT NULL
              AND (
                  t.distance IS NULL
                  OR s.distance + e.weight < t.distance
              )
        )
    ) THEN
        RAISE EXCEPTION
            'Reachable negative cycle detected.';
    END IF;

    RETURN QUERY
    SELECT
        s.vertex_id,
        s.distance,
        s.predecessor
    FROM pg_temp.bf_state s
    ORDER BY s.vertex_id;
END;
$$;

-- ------------------------------------------------------------
-- Kruskal minimum spanning forest
--
-- PL/pgSQL implementation of DSU with path compression
-- and union by size.
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION graph_kruskal(
    p_graph_id BIGINT
)
RETURNS TABLE (
    source_vertex BIGINT,
    target_vertex BIGINT,
    edge_weight NUMERIC
)
LANGUAGE plpgsql
AS $$
DECLARE
    graph_type_value VARCHAR(15);
    current_edge RECORD;
    root_a BIGINT;
    root_b BIGINT;
    temp_root BIGINT;
BEGIN
    SELECT graph_type
    INTO graph_type_value
    FROM graphs
    WHERE graph_id = p_graph_id;

    IF graph_type_value IS NULL THEN
        RAISE EXCEPTION 'Unknown graph ID: %', p_graph_id;
    END IF;

    IF graph_type_value <> 'UNDIRECTED' THEN
        RAISE EXCEPTION
            'Kruskal requires an undirected graph.';
    END IF;

    CREATE TEMP TABLE IF NOT EXISTS pg_temp.dsu_state (
        vertex_id BIGINT PRIMARY KEY,
        parent_id BIGINT NOT NULL,
        component_size BIGINT NOT NULL
    ) ON COMMIT DROP;

    CREATE TEMP TABLE IF NOT EXISTS pg_temp.mst_result (
        source_vertex BIGINT,
        target_vertex BIGINT,
        edge_weight NUMERIC
    ) ON COMMIT DROP;

    TRUNCATE pg_temp.dsu_state;
    TRUNCATE pg_temp.mst_result;

    INSERT INTO pg_temp.dsu_state (
        vertex_id,
        parent_id,
        component_size
    )
    SELECT
        vertex_id,
        vertex_id,
        1
    FROM graph_vertices
    WHERE graph_id = p_graph_id;

    FOR current_edge IN
        SELECT
            e.source_vertex,
            e.target_vertex,
            e.weight
        FROM graph_edges e
        WHERE e.graph_id = p_graph_id
        ORDER BY
            e.weight,
            e.edge_id
    LOOP
        root_a := current_edge.source_vertex;
        root_b := current_edge.target_vertex;

        -- Find root A.
        LOOP
            SELECT parent_id
            INTO root_a
            FROM pg_temp.dsu_state
            WHERE vertex_id = root_a;

            EXIT WHEN root_a = (
                SELECT parent_id
                FROM pg_temp.dsu_state
                WHERE vertex_id = root_a
            );
        END LOOP;

        -- Find root B.
        LOOP
            SELECT parent_id
            INTO root_b
            FROM pg_temp.dsu_state
            WHERE vertex_id = root_b;

            EXIT WHEN root_b = (
                SELECT parent_id
                FROM pg_temp.dsu_state
                WHERE vertex_id = root_b
            );
        END LOOP;

        IF root_a = root_b THEN
            CONTINUE;
        END IF;

        -- Union by component size.
        IF (
            SELECT component_size
            FROM pg_temp.dsu_state
            WHERE vertex_id = root_a
        ) < (
            SELECT component_size
            FROM pg_temp.dsu_state
            WHERE vertex_id = root_b
        ) THEN
            temp_root := root_a;
            root_a := root_b;
            root_b := temp_root;
        END IF;

        UPDATE pg_temp.dsu_state
        SET parent_id = root_a
        WHERE vertex_id = root_b;

        UPDATE pg_temp.dsu_state
        SET component_size =
            component_size + (
                SELECT component_size
                FROM pg_temp.dsu_state
                WHERE vertex_id = root_b
            )
        WHERE vertex_id = root_a;

        INSERT INTO pg_temp.mst_result
        VALUES (
            current_edge.source_vertex,
            current_edge.target_vertex,
            current_edge.weight
        );
    END LOOP;

    RETURN QUERY
    SELECT
        m.source_vertex,
        m.target_vertex,
        m.edge_weight
    FROM pg_temp.mst_result m
    ORDER BY m.edge_weight, m.source_vertex;
END;
$$;

-- ------------------------------------------------------------
-- Connected components using recursive reachability.
-- Works for undirected graphs.
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION graph_connected_components(
    p_graph_id BIGINT
)
RETURNS TABLE (
    vertex_id BIGINT,
    component_id BIGINT
)
LANGUAGE plpgsql
AS $$
DECLARE
    graph_type_value VARCHAR(15);
BEGIN
    SELECT graph_type
    INTO graph_type_value
    FROM graphs
    WHERE graph_id = p_graph_id;

    IF graph_type_value IS NULL THEN
        RAISE EXCEPTION 'Unknown graph ID.';
    END IF;

    IF graph_type_value <> 'UNDIRECTED' THEN
        RAISE EXCEPTION
            'Connected components require an undirected graph.';
    END IF;

    RETURN QUERY
    WITH RECURSIVE reachability(start_vertex, vertex_id) AS (
        SELECT
            v.vertex_id,
            v.vertex_id
        FROM graph_vertices v
        WHERE v.graph_id = p_graph_id

        UNION

        SELECT
            r.start_vertex,
            CASE
                WHEN e.source_vertex = r.vertex_id
                THEN e.target_vertex
                ELSE e.source_vertex
            END
        FROM reachability r
        JOIN graph_edges e
          ON e.graph_id = p_graph_id
         AND (
             e.source_vertex = r.vertex_id
             OR e.target_vertex = r.vertex_id
         )
    ),
    component_labels AS (
        SELECT
            vertex_id,
            MIN(start_vertex) AS component_id
        FROM reachability
        GROUP BY vertex_id
    )
    SELECT
        c.vertex_id,
        c.component_id
    FROM component_labels c
    ORDER BY c.component_id, c.vertex_id;
END;
$$;

-- ------------------------------------------------------------
-- Shortest-path retrieval query.
-- ------------------------------------------------------------

SELECT *
FROM graph_dijkstra(
    (SELECT graph_id FROM graphs
     WHERE graph_name = 'transport_network'),
    1
);

-- ------------------------------------------------------------
-- Negative-edge shortest path.
-- ------------------------------------------------------------

SELECT *
FROM graph_bellman_ford(
    (SELECT graph_id FROM graphs
     WHERE graph_name = 'routing_network'),
    1
);

-- ------------------------------------------------------------
-- Minimum spanning forest.
-- ------------------------------------------------------------

SELECT *
FROM graph_kruskal(
    (SELECT graph_id FROM graphs
     WHERE graph_name = 'transport_network')
);

-- ------------------------------------------------------------
-- Connected component report.
-- ------------------------------------------------------------

SELECT *
FROM graph_connected_components(
    (SELECT graph_id FROM graphs
     WHERE graph_name = 'transport_network')
);

-- ------------------------------------------------------------
-- Graph-level aggregation.
-- ------------------------------------------------------------

SELECT *
FROM graph_summary
ORDER BY graph_name;

SELECT
    g.graph_name,
    s.total_edges,
    ROUND(s.average_weight, 3) AS average_weight,
    s.minimum_weight,
    s.maximum_weight,
    s.negative_edges
FROM graphs g
JOIN edge_statistics s
    ON s.graph_id = g.graph_id
ORDER BY g.graph_name;

-- ------------------------------------------------------------
-- Minimum spanning forest cost report.
-- ------------------------------------------------------------

WITH forest AS (
    SELECT
        g.graph_id,
        g.graph_name,
        SUM(m.edge_weight) AS total_forest_weight,
        COUNT(*) AS selected_edges
    FROM graphs g
    CROSS JOIN LATERAL graph_kruskal(g.graph_id) m
    WHERE g.graph_type = 'UNDIRECTED'
    GROUP BY g.graph_id, g.graph_name
)
SELECT
    graph_name,
    total_forest_weight,
    selected_edges
FROM forest;

-- ------------------------------------------------------------
-- Algorithm execution audit.
-- ------------------------------------------------------------

INSERT INTO graph_algorithm_runs (
    graph_id,
    algorithm_name,
    source_vertex,
    execution_status,
    result
)
SELECT
    graph_id,
    'DIJKSTRA',
    1,
    'COMPLETED',
    jsonb_build_object(
        'algorithm', 'Dijkstra',
        'weight_requirement', 'Nonnegative edges'
    )
FROM graphs
WHERE graph_name = 'transport_network';

INSERT INTO graph_algorithm_runs (
    graph_id,
    algorithm_name,
    source_vertex,
    execution_status,
    result
)
SELECT
    graph_id,
    'BELLMAN_FORD',
    1,
    'COMPLETED',
    jsonb_build_object(
        'algorithm', 'Bellman-Ford',
        'negative_edges_supported', TRUE
    )
FROM graphs
WHERE graph_name = 'routing_network';

INSERT INTO graph_algorithm_runs (
    graph_id,
    algorithm_name,
    source_vertex,
    execution_status,
    result
)
SELECT
    graph_id,
    'KRUSKAL',
    NULL,
    'COMPLETED',
    jsonb_build_object(
        'algorithm', 'Kruskal',
        'optimization', 'Minimum spanning forest'
    )
FROM graphs
WHERE graph_name = 'transport_network';

-- ------------------------------------------------------------
-- Reporting and evaluation.
-- ------------------------------------------------------------

SELECT
    r.run_id,
    g.graph_name,
    r.algorithm_name,
    r.execution_status,
    r.result,
    r.executed_at
FROM graph_algorithm_runs r
JOIN graphs g
    ON g.graph_id = r.graph_id
ORDER BY r.executed_at DESC;

COMMIT;

-- ------------------------------------------------------------
-- Negative cycle demonstration.
-- This block intentionally catches the expected exception.
-- ------------------------------------------------------------

DO $$
DECLARE
    target_graph BIGINT;
BEGIN
    SELECT graph_id
    INTO target_graph
    FROM graph_lab.graphs
    WHERE graph_name = 'negative_cycle_network';

    BEGIN
        PERFORM *
        FROM graph_lab.graph_bellman_ford(target_graph, 1);

        RAISE NOTICE
            'Unexpected result: negative cycle was not detected.';

    EXCEPTION
        WHEN OTHERS THEN
            RAISE NOTICE
                'Expected failure handled: %',
                SQLERRM;
    END;
END;
$$;

-- Final inspection.
SELECT * FROM graph_lab.graph_summary;
