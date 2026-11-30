/*
===============================================================================
PRIM'S ALGORITHM: MINIMUM SPANNING TREE USING POSTGRESQL
===============================================================================

Domain:
    Enterprise network infrastructure cost optimization.

Implements:
    1. Graph and vertex management.
    2. Weighted undirected edges.
    3. Prim's minimum spanning tree algorithm.
    4. Minimum crossing-edge selection.
    5. MST construction.
    6. Total MST cost calculation.
    7. Disconnected graph detection.
    8. Graph integrity validation.
    9. MST reporting and aggregation.

Algorithmic complexity:
    This relational implementation selects the minimum crossing edge
    using indexed relational queries. It does not use a binary heap.

    Its practical performance depends on graph size and indexing.

===============================================================================
*/

CREATE SCHEMA IF NOT EXISTS mst_system;

SET search_path TO mst_system, public;


/* ============================================================================
   1. DOMAIN TABLES
   ============================================================================ */

CREATE TABLE IF NOT EXISTS graphs (
    graph_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    graph_name VARCHAR(150) NOT NULL UNIQUE,
    description TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);


CREATE TABLE IF NOT EXISTS vertices (
    vertex_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    graph_id BIGINT NOT NULL REFERENCES graphs(graph_id)
        ON DELETE CASCADE,
    vertex_name VARCHAR(100) NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT unique_vertex_name
        UNIQUE (graph_id, vertex_name),

    CONSTRAINT valid_vertex_name
        CHECK (length(trim(vertex_name)) > 0)
);


CREATE TABLE IF NOT EXISTS edges (
    edge_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    graph_id BIGINT NOT NULL REFERENCES graphs(graph_id)
        ON DELETE CASCADE,

    source_vertex_id BIGINT NOT NULL,
    destination_vertex_id BIGINT NOT NULL,

    weight NUMERIC(15, 4) NOT NULL,

    CONSTRAINT valid_edge_weight
        CHECK (
            weight > '-Infinity'::NUMERIC
            AND weight < 'Infinity'::NUMERIC
        ),

    CONSTRAINT no_self_loop
        CHECK (source_vertex_id <> destination_vertex_id),

    CONSTRAINT ordered_vertices
        CHECK (source_vertex_id < destination_vertex_id),

    CONSTRAINT unique_graph_edge
        UNIQUE (
            graph_id,
            source_vertex_id,
            destination_vertex_id
        ),

    CONSTRAINT source_vertex_fk
        FOREIGN KEY (graph_id, source_vertex_id)
        REFERENCES vertices(graph_id, vertex_id)
        ON DELETE CASCADE,

    CONSTRAINT destination_vertex_fk
        FOREIGN KEY (graph_id, destination_vertex_id)
        REFERENCES vertices(graph_id, vertex_id)
        ON DELETE CASCADE
);


/* ============================================================================
   2. MST EXECUTION HISTORY
   ============================================================================ */

CREATE TABLE IF NOT EXISTS mst_runs (
    run_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    graph_id BIGINT NOT NULL REFERENCES graphs(graph_id)
        ON DELETE CASCADE,

    start_vertex_id BIGINT,

    execution_status VARCHAR(20) NOT NULL DEFAULT 'PENDING',

    total_cost NUMERIC(20, 4),

    vertex_count INTEGER NOT NULL DEFAULT 0,
    selected_edge_count INTEGER NOT NULL DEFAULT 0,

    error_message TEXT,

    executed_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT valid_execution_status
        CHECK (
            execution_status IN (
                'PENDING',
                'COMPLETED',
                'FAILED'
            )
        ),

    CONSTRAINT valid_run_cost
        CHECK (
            total_cost IS NULL
            OR (
                total_cost > '-Infinity'::NUMERIC
                AND total_cost < 'Infinity'::NUMERIC
            )
        ),

    CONSTRAINT valid_edge_count
        CHECK (
            vertex_count >= 0
            AND selected_edge_count >= 0
        ),

    CONSTRAINT run_start_vertex_fk
        FOREIGN KEY (graph_id, start_vertex_id)
        REFERENCES vertices(graph_id, vertex_id)
);


CREATE TABLE IF NOT EXISTS mst_selected_edges (
    run_id BIGINT NOT NULL REFERENCES mst_runs(run_id)
        ON DELETE CASCADE,

    selection_order INTEGER NOT NULL,

    edge_id BIGINT NOT NULL REFERENCES edges(edge_id),

    cumulative_cost NUMERIC(20, 4) NOT NULL,

    PRIMARY KEY (run_id, selection_order),

    CONSTRAINT unique_selected_edge
        UNIQUE (run_id, edge_id),

    CONSTRAINT valid_selection_order
        CHECK (selection_order > 0)
);


/* ============================================================================
   3. INDEXES
   ============================================================================ */

CREATE INDEX IF NOT EXISTS idx_vertices_graph
    ON vertices(graph_id, vertex_id);

CREATE INDEX IF NOT EXISTS idx_edges_graph_weight
    ON edges(graph_id, weight, edge_id);

CREATE INDEX IF NOT EXISTS idx_edges_source
    ON edges(graph_id, source_vertex_id);

CREATE INDEX IF NOT EXISTS idx_edges_destination
    ON edges(graph_id, destination_vertex_id);

CREATE INDEX IF NOT EXISTS idx_mst_runs_graph
    ON mst_runs(graph_id, executed_at DESC);

CREATE INDEX IF NOT EXISTS idx_mst_runs_status
    ON mst_runs(execution_status);


/* ============================================================================
   4. GRAPH VALIDATION FUNCTION
   ============================================================================ */

CREATE OR REPLACE FUNCTION validate_graph(
    p_graph_id BIGINT
)
RETURNS TABLE (
    total_vertices BIGINT,
    total_edges BIGINT,
    graph_has_edges BOOLEAN
)
LANGUAGE plpgsql
AS $$
BEGIN

    IF NOT EXISTS (
        SELECT 1
        FROM graphs g
        WHERE g.graph_id = p_graph_id
    ) THEN
        RAISE EXCEPTION
            'Graph % does not exist', p_graph_id;
    END IF;

    RETURN QUERY
    SELECT
        (
            SELECT COUNT(*)
            FROM vertices v
            WHERE v.graph_id = p_graph_id
        ),

        (
            SELECT COUNT(*)
            FROM edges e
            WHERE e.graph_id = p_graph_id
        ),

        EXISTS (
            SELECT 1
            FROM edges e
            WHERE e.graph_id = p_graph_id
        );

END;
$$;


/* ============================================================================
   5. PRIM'S ALGORITHM FUNCTION
   ============================================================================ */

/*
    This implementation uses relational minimum-edge selection.

    At every iteration:

    1. Identify edges crossing the visited/unvisited boundary.
    2. Select the minimum-weight crossing edge.
    3. Add its unvisited endpoint to the MST.
    4. Update cumulative cost.
    5. Repeat until V - 1 edges are selected.

    Negative weights are valid for Prim's algorithm.
    Disconnected graphs cause an exception.
*/

CREATE OR REPLACE FUNCTION construct_mst(
    p_graph_id BIGINT,
    p_start_vertex_id BIGINT DEFAULT NULL
)
RETURNS TABLE (
    mst_run_id BIGINT,
    selection_order INTEGER,
    source_vertex VARCHAR,
    destination_vertex VARCHAR,
    edge_weight NUMERIC,
    cumulative_cost NUMERIC
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_start BIGINT;
    v_current BIGINT;
    v_next BIGINT;
    v_source BIGINT;
    v_destination BIGINT;
    v_edge_id BIGINT;

    v_weight NUMERIC;

    v_vertices INTEGER;
    v_selected INTEGER := 0;

    v_total_cost NUMERIC := 0;

    v_run_id BIGINT;

    v_visited BIGINT[] := ARRAY[]::BIGINT[];

    v_source_name VARCHAR;
    v_destination_name VARCHAR;

BEGIN

    /* Validate graph existence. */

    IF NOT EXISTS (
        SELECT 1
        FROM graphs g
        WHERE g.graph_id = p_graph_id
    ) THEN
        RAISE EXCEPTION
            'Graph % does not exist', p_graph_id;
    END IF;


    SELECT COUNT(*)::INTEGER
    INTO v_vertices
    FROM vertices
    WHERE graph_id = p_graph_id;


    /* Empty graph is a valid empty MST. */

    IF v_vertices = 0 THEN

        INSERT INTO mst_runs (
            graph_id,
            execution_status,
            total_cost,
            vertex_count,
            selected_edge_count
        )
        VALUES (
            p_graph_id,
            'COMPLETED',
            0,
            0,
            0
        )
        RETURNING run_id INTO v_run_id;

        RETURN;

    END IF;


    /* Determine starting vertex. */

    IF p_start_vertex_id IS NULL THEN

        SELECT MIN(vertex_id)
        INTO v_start
        FROM vertices
        WHERE graph_id = p_graph_id;

    ELSE

        v_start := p_start_vertex_id;

    END IF;


    IF NOT EXISTS (
        SELECT 1
        FROM vertices
        WHERE graph_id = p_graph_id
          AND vertex_id = v_start
    ) THEN
        RAISE EXCEPTION
            'Starting vertex % does not belong to graph %',
            v_start,
            p_graph_id;
    END IF;


    INSERT INTO mst_runs (
        graph_id,
        start_vertex_id,
        execution_status,
        vertex_count
    )
    VALUES (
        p_graph_id,
        v_start,
        'PENDING',
        v_vertices
    )
    RETURNING run_id INTO v_run_id;


    BEGIN

        v_current := v_start;

        v_visited := ARRAY[v_start]::BIGINT[];

        /*
         * The first vertex is included without selecting an edge.
         * Therefore exactly V - 1 edges are required.
         */

        WHILE v_selected < v_vertices - 1 LOOP

            /*
             * Select the minimum crossing edge.
             *
             * The CASE expression identifies the unvisited endpoint.
             * Edge endpoints are normalized by the table constraint.
             */

            SELECT
                e.edge_id,
                e.source_vertex_id,
                e.destination_vertex_id,

                CASE
                    WHEN e.source_vertex_id = ANY(v_visited)
                        THEN e.destination_vertex_id
                    ELSE e.source_vertex_id
                END,

                e.weight

            INTO
                v_edge_id,
                v_source,
                v_destination,
                v_next,
                v_weight

            FROM edges e

            WHERE e.graph_id = p_graph_id

              AND (
                    (
                        e.source_vertex_id = ANY(v_visited)
                        AND NOT (
                            e.destination_vertex_id = ANY(v_visited)
                        )
                    )
                    OR
                    (
                        e.destination_vertex_id = ANY(v_visited)
                        AND NOT (
                            e.source_vertex_id = ANY(v_visited)
                        )
                    )
              )

            ORDER BY
                e.weight ASC,
                e.edge_id ASC

            LIMIT 1;


            /*
             * No crossing edge means the graph is disconnected
             * relative to the selected starting vertex.
             */

            IF NOT FOUND THEN
                RAISE EXCEPTION
                    'Graph % is disconnected. MST construction failed.',
                    p_graph_id;
            END IF;


            SELECT vertex_name
            INTO v_source_name
            FROM vertices
            WHERE vertex_id = v_current
              AND graph_id = p_graph_id;

            SELECT vertex_name
            INTO v_destination_name
            FROM vertices
            WHERE vertex_id = v_next
              AND graph_id = p_graph_id;


            v_total_cost := v_total_cost + v_weight;
            v_selected := v_selected + 1;

            v_visited := array_append(v_visited, v_next);


            INSERT INTO mst_selected_edges (
                run_id,
                selection_order,
                edge_id,
                cumulative_cost
            )
            VALUES (
                v_run_id,
                v_selected,
                v_edge_id,
                v_total_cost
            );


            /*
             * Move to the newly selected vertex.
             */

            v_current := v_next;


            RETURN QUERY
            SELECT
                v_run_id,
                v_selected,
                v_source_name,
                v_destination_name,
                v_weight,
                v_total_cost;

        END LOOP;


        UPDATE mst_runs
        SET
            execution_status = 'COMPLETED',
            total_cost = v_total_cost,
            selected_edge_count = v_selected
        WHERE run_id = v_run_id;

    EXCEPTION WHEN OTHERS THEN

        /*
         * Persist failure information without retaining a partial MST.
         */

        UPDATE mst_runs
        SET
            execution_status = 'FAILED',
            error_message = SQLERRM,
            total_cost = NULL,
            selected_edge_count = 0
        WHERE run_id = v_run_id;

        DELETE FROM mst_selected_edges
        WHERE run_id = v_run_id;

        RAISE;

    END;

END;
$$;


/* ============================================================================
   6. MST REPORTING VIEW
   ============================================================================ */

CREATE OR REPLACE VIEW mst_run_report AS
SELECT
    r.run_id,
    g.graph_name,
    r.execution_status,
    r.vertex_count,
    r.selected_edge_count,
    r.total_cost,
    r.error_message,
    r.executed_at

FROM mst_runs r

JOIN graphs g
    ON g.graph_id = r.graph_id;


/* ============================================================================
   7. SAMPLE GRAPH DATA
   ============================================================================ */

BEGIN;

INSERT INTO graphs (
    graph_name,
    description
)
VALUES (
    'Enterprise_Network',
    'Weighted infrastructure network for minimum connection cost.'
)
ON CONFLICT (graph_name) DO NOTHING;


INSERT INTO vertices (graph_id, vertex_name)
SELECT g.graph_id, v.vertex_name
FROM graphs g
CROSS JOIN (
    VALUES
        ('A'),
        ('B'),
        ('C'),
        ('D'),
        ('E'),
        ('F')
) AS v(vertex_name)
WHERE g.graph_name = 'Enterprise_Network'
ON CONFLICT (graph_id, vertex_name) DO NOTHING;


INSERT INTO edges (
    graph_id,
    source_vertex_id,
    destination_vertex_id,
    weight
)
SELECT
    g.graph_id,
    LEAST(v1.vertex_id, v2.vertex_id),
    GREATEST(v1.vertex_id, v2.vertex_id),
    e.weight

FROM graphs g

CROSS JOIN (
    VALUES
        ('A', 'B', 2.0::NUMERIC),
        ('A', 'C', 3.0::NUMERIC),
        ('B', 'C', 1.0::NUMERIC),
        ('B', 'D', 4.0::NUMERIC),
        ('C', 'D', 5.0::NUMERIC),
        ('C', 'E', 6.0::NUMERIC),
        ('D', 'E', 2.0::NUMERIC),
        ('D', 'F', 3.0::NUMERIC),
        ('E', 'F', 1.0::NUMERIC)
) AS e(source_name, destination_name, weight)

JOIN vertices v1
    ON v1.graph_id = g.graph_id
   AND v1.vertex_name = e.source_name

JOIN vertices v2
    ON v2.graph_id = g.graph_id
   AND v2.vertex_name = e.destination_name

WHERE g.graph_name = 'Enterprise_Network'

ON CONFLICT (
    graph_id,
    source_vertex_id,
    destination_vertex_id
) DO NOTHING;


/*
 * Separate disconnected graph for failure testing.
 */

INSERT INTO graphs (
    graph_name,
    description
)
VALUES (
    'Disconnected_Network',
    'Disconnected graph for MST failure validation.'
)
ON CONFLICT (graph_name) DO NOTHING;


INSERT INTO vertices (graph_id, vertex_name)
SELECT g.graph_id, v.vertex_name
FROM graphs g
CROSS JOIN (
    VALUES ('X'), ('Y'), ('P'), ('Q')
) AS v(vertex_name)
WHERE g.graph_name = 'Disconnected_Network'
ON CONFLICT (graph_id, vertex_name) DO NOTHING;


INSERT INTO edges (
    graph_id,
    source_vertex_id,
    destination_vertex_id,
    weight
)
SELECT
    g.graph_id,
    LEAST(v1.vertex_id, v2.vertex_id),
    GREATEST(v1.vertex_id, v2.vertex_id),
    5

FROM graphs g

JOIN vertices v1
    ON v1.graph_id = g.graph_id
   AND v1.vertex_name = 'X'

JOIN vertices v2
    ON v2.graph_id = g.graph_id
   AND v2.vertex_name = 'Y'

WHERE g.graph_name = 'Disconnected_Network'

ON CONFLICT DO NOTHING;

COMMIT;


/* ============================================================================
   8. GRAPH RETRIEVAL
   ============================================================================ */

SELECT
    g.graph_name,
    v.vertex_id,
    v.vertex_name

FROM graphs g

JOIN vertices v
    ON v.graph_id = g.graph_id

WHERE g.graph_name = 'Enterprise_Network'

ORDER BY v.vertex_id;


SELECT
    g.graph_name,
    e.edge_id,
    v1.vertex_name AS source,
    v2.vertex_name AS destination,
    e.weight

FROM edges e

JOIN graphs g
    ON g.graph_id = e.graph_id

JOIN vertices v1
    ON v1.vertex_id = e.source_vertex_id

JOIN vertices v2
    ON v2.vertex_id = e.destination_vertex_id

WHERE g.graph_name = 'Enterprise_Network'

ORDER BY e.weight, e.edge_id;


/* ============================================================================
   9. GRAPH VALIDATION
   ============================================================================ */

SELECT *
FROM validate_graph(
    (
        SELECT graph_id
        FROM graphs
        WHERE graph_name = 'Enterprise_Network'
    )
);


/* ============================================================================
   10. MST CONSTRUCTION
   ============================================================================ */

/*
 * The result contains each selected edge and the running total.
 * Starting vertex A is used.
 */

SELECT *
FROM construct_mst(
    (
        SELECT graph_id
        FROM graphs
        WHERE graph_name = 'Enterprise_Network'
    ),
    (
        SELECT vertex_id
        FROM vertices
        WHERE graph_id = (
            SELECT graph_id
            FROM graphs
            WHERE graph_name = 'Enterprise_Network'
        )
        AND vertex_name = 'A'
    )
);


/* ============================================================================
   11. MST EDGE RETRIEVAL
   ============================================================================ */

SELECT
    r.run_id,
    se.selection_order,
    v1.vertex_name AS source,
    v2.vertex_name AS destination,
    e.weight,
    se.cumulative_cost

FROM mst_selected_edges se

JOIN mst_runs r
    ON r.run_id = se.run_id

JOIN edges e
    ON e.edge_id = se.edge_id

JOIN vertices v1
    ON v1.vertex_id = e.source_vertex_id

JOIN vertices v2
    ON v2.vertex_id = e.destination_vertex_id

WHERE r.execution_status = 'COMPLETED'

ORDER BY
    r.run_id,
    se.selection_order;


/* ============================================================================
   12. AGGREGATION AND REPORTING
   ============================================================================ */

SELECT
    graph_name,
    COUNT(*) AS completed_runs,
    AVG(total_cost) AS average_mst_cost,
    MIN(total_cost) AS minimum_mst_cost,
    MAX(total_cost) AS maximum_mst_cost

FROM mst_run_report

WHERE execution_status = 'COMPLETED'

GROUP BY graph_name;


/* ============================================================================
   13. CTE: MST COST VERIFICATION
   ============================================================================ */

WITH edge_totals AS (

    SELECT
        se.run_id,
        COUNT(*) AS selected_edges,
        SUM(e.weight) AS calculated_cost

    FROM mst_selected_edges se

    JOIN edges e
        ON e.edge_id = se.edge_id

    GROUP BY se.run_id

)

SELECT
    r.run_id,
    r.vertex_count,
    r.selected_edge_count,
    COALESCE(et.selected_edges, 0) AS actual_edges,
    r.total_cost,
    COALESCE(et.calculated_cost, 0) AS calculated_cost,

    (
        r.selected_edge_count = GREATEST(r.vertex_count - 1, 0)
        AND
        COALESCE(et.selected_edges, 0) = r.selected_edge_count
        AND
        r.total_cost = COALESCE(et.calculated_cost, 0)
    ) AS mst_integrity_valid

FROM mst_runs r

LEFT JOIN edge_totals et
    ON et.run_id = r.run_id

WHERE r.execution_status = 'COMPLETED';


/* ============================================================================
   14. FAILED GRAPH TEST
   ============================================================================ */

/*
 * This query intentionally raises an exception because the graph
 * contains two disconnected components.

 * Run it separately from the successful demonstration.
 */

/*
SELECT *
FROM construct_mst(
    (
        SELECT graph_id
        FROM graphs
        WHERE graph_name = 'Disconnected_Network'
    )
);
*/


/* ============================================================================
   15. EXECUTION HISTORY
   ============================================================================ */

SELECT
    run_id,
    graph_name,
    execution_status,
    vertex_count,
    selected_edge_count,
    total_cost,
    error_message,
    executed_at

FROM mst_run_report

ORDER BY executed_at DESC, run_id DESC;
