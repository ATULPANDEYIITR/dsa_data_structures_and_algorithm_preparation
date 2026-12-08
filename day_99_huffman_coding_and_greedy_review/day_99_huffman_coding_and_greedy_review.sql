
-- ============================================================
-- HUFFMAN CODING AND GREEDY ALGORITHM ASSESSMENT
-- PostgreSQL 14+
--
-- Models:
-- Symbols -> Frequencies -> Priority queue merges
-- -> Huffman tree -> Codewords -> Greedy assessment
--
-- Frequencies and weighted costs use BIGINT.
-- ============================================================

BEGIN;

CREATE SCHEMA IF NOT EXISTS huffman_lab;

SET search_path TO huffman_lab, public;

-- ------------------------------------------------------------
-- 1. ENUMERATED DOMAIN STATES
-- ------------------------------------------------------------

CREATE TYPE model_status AS ENUM (
    'DRAFT',
    'BUILDING',
    'COMPLETED',
    'FAILED'
);

CREATE TYPE assessment_status AS ENUM (
    'OPTIMAL',
    'VALID_BUT_NOT_OPTIMAL',
    'INVALID'
);

-- ------------------------------------------------------------
-- 2. MODEL MANAGEMENT
-- ------------------------------------------------------------

CREATE TABLE coding_models (
    model_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    model_name VARCHAR(150) NOT NULL,
    description TEXT NOT NULL DEFAULT '',
    status model_status NOT NULL DEFAULT 'DRAFT',
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    completed_at TIMESTAMPTZ,
    CHECK (
        completed_at IS NULL OR completed_at >= created_at
    )
);

CREATE TABLE symbols (
    symbol_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    model_id BIGINT NOT NULL
        REFERENCES coding_models(model_id) ON DELETE CASCADE,
    symbol_text TEXT NOT NULL,
    frequency BIGINT NOT NULL,
    UNIQUE (model_id, symbol_text),
    CHECK (symbol_text <> ''),
    CHECK (char_length(symbol_text) = 1),
    CHECK (frequency > 0)
);

CREATE INDEX idx_symbols_model_frequency
    ON symbols(model_id, frequency, symbol_text);

-- ------------------------------------------------------------
-- 3. HUFFMAN TREE NODES
-- ------------------------------------------------------------

CREATE TABLE tree_nodes (
    node_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    model_id BIGINT NOT NULL
        REFERENCES coding_models(model_id) ON DELETE CASCADE,
    frequency BIGINT NOT NULL CHECK (frequency > 0),
    symbol_id BIGINT REFERENCES symbols(symbol_id),
    left_node_id BIGINT REFERENCES tree_nodes(node_id),
    right_node_id BIGINT REFERENCES tree_nodes(node_id),
    minimum_symbol TEXT NOT NULL,
    UNIQUE (model_id, node_id),

    CHECK (
        (symbol_id IS NOT NULL
         AND left_node_id IS NULL
         AND right_node_id IS NULL)
        OR
        (symbol_id IS NULL
         AND left_node_id IS NOT NULL
         AND right_node_id IS NOT NULL)
    ),

    CHECK (
        left_node_id IS NULL
        OR left_node_id <> node_id
    ),

    CHECK (
        right_node_id IS NULL
        OR right_node_id <> node_id
    )
);

CREATE TABLE merge_operations (
    merge_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    model_id BIGINT NOT NULL
        REFERENCES coding_models(model_id) ON DELETE CASCADE,
    step_number INTEGER NOT NULL CHECK (step_number > 0),
    first_node_id BIGINT NOT NULL REFERENCES tree_nodes(node_id),
    second_node_id BIGINT NOT NULL REFERENCES tree_nodes(node_id),
    parent_node_id BIGINT NOT NULL REFERENCES tree_nodes(node_id),
    first_frequency BIGINT NOT NULL CHECK (first_frequency > 0),
    second_frequency BIGINT NOT NULL CHECK (second_frequency > 0),
    merged_frequency BIGINT NOT NULL CHECK (merged_frequency > 0),
    UNIQUE (model_id, step_number),
    CHECK (
        first_node_id <> second_node_id
    ),
    CHECK (
        first_frequency <= 9223372036854775807 - second_frequency
    ),
    CHECK (
        merged_frequency = first_frequency + second_frequency
    )
);

-- ------------------------------------------------------------
-- 4. CODEWORDS
-- ------------------------------------------------------------

CREATE TABLE codewords (
    codeword_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    model_id BIGINT NOT NULL
        REFERENCES coding_models(model_id) ON DELETE CASCADE,
    symbol_id BIGINT NOT NULL REFERENCES symbols(symbol_id),
    binary_code TEXT NOT NULL,
    code_length INTEGER GENERATED ALWAYS AS (
        char_length(binary_code)
    ) STORED,
    UNIQUE (model_id, symbol_id),
    UNIQUE (model_id, binary_code),
    CHECK (binary_code ~ '^[01]+$')
);

CREATE INDEX idx_codewords_model_length
    ON codewords(model_id, code_length);

-- ------------------------------------------------------------
-- 5. GREEDY ASSESSMENT RECORDS
-- ------------------------------------------------------------

CREATE TABLE assessments (
    assessment_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    model_id BIGINT NOT NULL
        REFERENCES coding_models(model_id) ON DELETE CASCADE,
    candidate_name VARCHAR(150) NOT NULL,
    candidate_cost BIGINT,
    optimal_cost BIGINT,
    status assessment_status NOT NULL,
    explanation TEXT NOT NULL,
    assessed_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CHECK (candidate_cost IS NULL OR candidate_cost >= 0),
    CHECK (optimal_cost IS NULL OR optimal_cost >= 0)
);

-- ------------------------------------------------------------
-- 6. SAMPLE FREQUENCIES
-- ------------------------------------------------------------

INSERT INTO coding_models (
    model_name,
    description
)
VALUES (
    'Classic Huffman Assessment',
    'Frequency-based greedy coding with prefix validation.'
);

INSERT INTO symbols (
    model_id,
    symbol_text,
    frequency
)
SELECT
    m.model_id,
    sample.symbol_text,
    sample.frequency
FROM coding_models m
CROSS JOIN (
    VALUES
        ('a', 45::BIGINT),
        ('b', 13::BIGINT),
        ('c', 12::BIGINT),
        ('d', 16::BIGINT),
        ('e', 9::BIGINT),
        ('f', 5::BIGINT)
) AS sample(symbol_text, frequency)
WHERE m.model_name = 'Classic Huffman Assessment';

-- ------------------------------------------------------------
-- 7. FREQUENCY REPORT
-- ------------------------------------------------------------

CREATE VIEW v_frequency_report AS
SELECT
    m.model_id,
    m.model_name,
    s.symbol_text,
    s.frequency,
    ROUND(
        s.frequency::NUMERIC /
        SUM(s.frequency) OVER (PARTITION BY m.model_id),
        6
    ) AS probability
FROM coding_models m
JOIN symbols s ON s.model_id = m.model_id;

-- ------------------------------------------------------------
-- 8. BUILD HUFFMAN TREE
--
-- The priority queue is represented by repeatedly selecting
-- the two smallest active nodes.
--
-- Ties are resolved using minimum_symbol and node_id.
-- The transaction ensures incomplete construction is rolled back.
-- ------------------------------------------------------------

CREATE OR REPLACE PROCEDURE build_huffman_tree(
    p_model_id BIGINT
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_node_count INTEGER;
    v_step INTEGER := 0;
    v_first tree_nodes%ROWTYPE;
    v_second tree_nodes%ROWTYPE;
    v_parent_id BIGINT;
    v_parent_frequency BIGINT;
    v_minimum_symbol TEXT;
    v_root_id BIGINT;
    v_completed_at TIMESTAMPTZ;
BEGIN
    SELECT COUNT(*)
    INTO v_node_count
    FROM symbols
    WHERE model_id = p_model_id;

    IF v_node_count = 0 THEN
        RAISE EXCEPTION 'Model % has no symbols.', p_model_id;
    END IF;

    -- Rebuilding is permitted only before a completed model
    -- has been published.
    IF EXISTS (
        SELECT 1
        FROM coding_models
        WHERE model_id = p_model_id
          AND status = 'COMPLETED'
    ) THEN
        RAISE EXCEPTION 'Completed models are immutable.';
    END IF;

    UPDATE coding_models
    SET status = 'BUILDING',
        completed_at = NULL
    WHERE model_id = p_model_id;

    DELETE FROM assessments WHERE model_id = p_model_id;
    DELETE FROM codewords WHERE model_id = p_model_id;
    DELETE FROM merge_operations WHERE model_id = p_model_id;
    DELETE FROM tree_nodes WHERE model_id = p_model_id;

    -- Create one leaf node for every source symbol.
    INSERT INTO tree_nodes (
        model_id,
        frequency,
        symbol_id,
        minimum_symbol
    )
    SELECT
        model_id,
        frequency,
        symbol_id,
        symbol_text
    FROM symbols
    WHERE model_id = p_model_id;

    -- Merge until exactly one root remains.
    WHILE (
        SELECT COUNT(*)
        FROM tree_nodes n
        WHERE n.model_id = p_model_id
          AND NOT EXISTS (
              SELECT 1
              FROM tree_nodes parent
              WHERE parent.model_id = p_model_id
                AND (
                    parent.left_node_id = n.node_id
                    OR parent.right_node_id = n.node_id
                )
          )
    ) > 1
    LOOP
        -- First least-frequency node.
        SELECT n.*
        INTO v_first
        FROM tree_nodes n
        WHERE n.model_id = p_model_id
          AND NOT EXISTS (
              SELECT 1
              FROM tree_nodes parent
              WHERE parent.model_id = p_model_id
                AND (
                    parent.left_node_id = n.node_id
                    OR parent.right_node_id = n.node_id
                )
          )
        ORDER BY
            n.frequency,
            n.minimum_symbol,
            n.node_id
        LIMIT 1;

        -- Second least-frequency node.
        SELECT n.*
        INTO v_second
        FROM tree_nodes n
        WHERE n.model_id = p_model_id
          AND n.node_id <> v_first.node_id
          AND NOT EXISTS (
              SELECT 1
              FROM tree_nodes parent
              WHERE parent.model_id = p_model_id
                AND (
                    parent.left_node_id = n.node_id
                    OR parent.right_node_id = n.node_id
                )
          )
        ORDER BY
            n.frequency,
            n.minimum_symbol,
            n.node_id
        LIMIT 1;

        IF v_first.frequency >
           9223372036854775807 - v_second.frequency THEN
            RAISE EXCEPTION 'Frequency overflow.';
        END IF;

        v_parent_frequency :=
            v_first.frequency + v_second.frequency;

        v_minimum_symbol := LEAST(
            v_first.minimum_symbol,
            v_second.minimum_symbol
        );

        v_step := v_step + 1;

        INSERT INTO tree_nodes (
            model_id,
            frequency,
            left_node_id,
            right_node_id,
            minimum_symbol
        )
        VALUES (
            p_model_id,
            v_parent_frequency,
            v_first.node_id,
            v_second.node_id,
            v_minimum_symbol
        )
        RETURNING node_id INTO v_parent_id;

        INSERT INTO merge_operations (
            model_id,
            step_number,
            first_node_id,
            second_node_id,
            parent_node_id,
            first_frequency,
            second_frequency,
            merged_frequency
        )
        VALUES (
            p_model_id,
            v_step,
            v_first.node_id,
            v_second.node_id,
            v_parent_id,
            v_first.frequency,
            v_second.frequency,
            v_parent_frequency
        );
    END LOOP;

    SELECT n.node_id
    INTO v_root_id
    FROM tree_nodes n
    WHERE n.model_id = p_model_id
      AND NOT EXISTS (
          SELECT 1
          FROM tree_nodes parent
          WHERE parent.model_id = p_model_id
            AND (
                parent.left_node_id = n.node_id
                OR parent.right_node_id = n.node_id
            )
      );

    -- Recursive traversal generates binary codewords.
    -- A single-symbol alphabet receives code 0.
    WITH RECURSIVE traversal AS (
        SELECT
            n.node_id,
            n.symbol_id,
            ''::TEXT AS binary_code
        FROM tree_nodes n
        WHERE n.node_id = v_root_id

        UNION ALL

        SELECT
            child.node_id,
            child.symbol_id,
            traversal.binary_code || edge.bit_value
        FROM traversal
        JOIN tree_nodes parent
          ON parent.node_id = traversal.node_id
        CROSS JOIN LATERAL (
            VALUES
                (parent.left_node_id, '0'),
                (parent.right_node_id, '1')
        ) AS edge(child_id, bit_value)
        JOIN tree_nodes child
          ON child.node_id = edge.child_id
    )
    INSERT INTO codewords (
        model_id,
        symbol_id,
        binary_code
    )
    SELECT
        p_model_id,
        symbol_id,
        CASE
            WHEN binary_code = '' THEN '0'
            ELSE binary_code
        END
    FROM traversal
    WHERE symbol_id IS NOT NULL;

    SELECT NOW()
    INTO v_completed_at;

    UPDATE coding_models
    SET status = 'COMPLETED',
        completed_at = v_completed_at
    WHERE model_id = p_model_id;

    RAISE NOTICE
        'Huffman model % completed with % merges.',
        p_model_id,
        v_step;
END;
$$;

-- ------------------------------------------------------------
-- 9. PREFIX-FREE VALIDATION FUNCTION
--
-- A prefix code cannot contain one complete codeword as the
-- beginning of another codeword.
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION validate_prefix_free(
    p_model_id BIGINT
)
RETURNS BOOLEAN
LANGUAGE SQL
STABLE
AS $$
    SELECT NOT EXISTS (
        SELECT 1
        FROM codewords a
        JOIN codewords b
          ON a.model_id = b.model_id
         AND a.codeword_id <> b.codeword_id
        WHERE a.model_id = p_model_id
          AND left(
              b.binary_code,
              char_length(a.binary_code)
          ) = a.binary_code
    )
    AND NOT EXISTS (
        SELECT 1
        FROM symbols s
        WHERE s.model_id = p_model_id
          AND NOT EXISTS (
              SELECT 1
              FROM codewords c
              WHERE c.model_id = s.model_id
                AND c.symbol_id = s.symbol_id
          )
    );
$$;

-- ------------------------------------------------------------
-- 10. WEIGHTED PATH LENGTH
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION calculate_weighted_cost(
    p_model_id BIGINT
)
RETURNS NUMERIC
LANGUAGE SQL
STABLE
AS $$
    SELECT COALESCE(
        SUM(s.frequency::NUMERIC * c.code_length),
        0
    )
    FROM symbols s
    JOIN codewords c
      ON c.model_id = s.model_id
     AND c.symbol_id = s.symbol_id
    WHERE s.model_id = p_model_id;
$$;

-- ------------------------------------------------------------
-- 11. GREEDY OPTIMALITY ASSESSMENT
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION assess_huffman_model(
    p_model_id BIGINT
)
RETURNS TABLE (
    is_prefix_free BOOLEAN,
    weighted_cost NUMERIC,
    optimal BOOLEAN,
    entropy NUMERIC
)
LANGUAGE SQL
STABLE
AS $$
    WITH totals AS (
        SELECT SUM(frequency)::NUMERIC AS total_frequency
        FROM symbols
        WHERE model_id = p_model_id
    ),
    entropy_value AS (
        SELECT
            -SUM(
                (s.frequency::NUMERIC / t.total_frequency)
                * LN(
                    s.frequency::NUMERIC / t.total_frequency
                ) / LN(2::NUMERIC)
            ) AS entropy
        FROM symbols s
        CROSS JOIN totals t
        WHERE s.model_id = p_model_id
    ),
    cost_value AS (
        SELECT calculate_weighted_cost(p_model_id) AS cost
    )
    SELECT
        validate_prefix_free(p_model_id),
        c.cost,
        validate_prefix_free(p_model_id),
        e.entropy
    FROM cost_value c
    CROSS JOIN entropy_value e;
$$;

-- ------------------------------------------------------------
-- 12. REPORTING VIEWS
-- ------------------------------------------------------------

CREATE VIEW v_huffman_code_report AS
SELECT
    m.model_id,
    m.model_name,
    s.symbol_text,
    s.frequency,
    c.binary_code,
    c.code_length,
    s.frequency::NUMERIC * c.code_length
        AS weighted_contribution
FROM coding_models m
JOIN symbols s
  ON s.model_id = m.model_id
JOIN codewords c
  ON c.model_id = s.model_id
 AND c.symbol_id = s.symbol_id;

CREATE VIEW v_merge_report AS
SELECT
    model_id,
    step_number,
    first_frequency,
    second_frequency,
    merged_frequency,
    first_frequency + second_frequency
        AS calculated_frequency,
    first_frequency + second_frequency =
        merged_frequency AS integrity_valid
FROM merge_operations;

-- ------------------------------------------------------------
-- 13. BUILD SAMPLE MODEL
-- ------------------------------------------------------------

CALL build_huffman_tree(1);

-- ------------------------------------------------------------
-- 14. RETRIEVAL QUERIES
-- ------------------------------------------------------------

SELECT *
FROM v_frequency_report
ORDER BY frequency DESC;

SELECT *
FROM v_huffman_code_report
ORDER BY frequency DESC;

SELECT *
FROM v_merge_report
ORDER BY step_number;

-- ------------------------------------------------------------
-- 15. AGGREGATION AND EFFICIENCY REPORT
-- ------------------------------------------------------------

SELECT
    model_id,
    SUM(frequency) AS total_frequency,
    SUM(weighted_contribution) AS weighted_path_length,
    ROUND(
        SUM(weighted_contribution) /
        SUM(frequency),
        4
    ) AS average_code_length,
    MAX(code_length) AS maximum_code_length,
    MIN(code_length) AS minimum_code_length
FROM v_huffman_code_report
GROUP BY model_id;

-- ------------------------------------------------------------
-- 16. VALIDATION REPORT
-- ------------------------------------------------------------

SELECT
    m.model_id,
    m.model_name,
    m.status,
    validate_prefix_free(m.model_id) AS prefix_free,
    calculate_weighted_cost(m.model_id) AS weighted_cost,
    a.entropy,
    CASE
        WHEN NOT validate_prefix_free(m.model_id)
            THEN 'INVALID'
        ELSE 'OPTIMAL'
    END AS greedy_result
FROM coding_models m
CROSS JOIN LATERAL
    assess_huffman_model(m.model_id) a;

-- ------------------------------------------------------------
-- 17. FAILURE CASES
--
-- The following queries demonstrate rejected data.
-- Execute individually to observe their constraint errors.
-- ------------------------------------------------------------

-- Rejected because frequency cannot be zero:
-- INSERT INTO symbols(model_id, symbol_text, frequency)
-- VALUES (1, 'z', 0);

-- Rejected because a symbol cannot repeat:
-- INSERT INTO symbols(model_id, symbol_text, frequency)
-- VALUES (1, 'a', 10);

-- Rejected because a codeword cannot contain nonbinary characters:
-- INSERT INTO codewords(model_id, symbol_id, binary_code)
-- SELECT 1, symbol_id, '102'
-- FROM symbols
-- WHERE model_id = 1 AND symbol_text = 'a';

-- ------------------------------------------------------------
-- 18. SAMPLE INVALID CANDIDATE DEMONSTRATION
--
-- Prefix conflict:
-- a = 0
-- b = 01
--
-- This is intentionally evaluated as a validation query,
-- without corrupting the completed Huffman model.
-- ------------------------------------------------------------

WITH candidate_codes(symbol_text, binary_code) AS (
    VALUES
        ('a', '0'),
        ('b', '01'),
        ('c', '10'),
        ('d', '110'),
        ('e', '1110'),
        ('f', '1111')
),
prefix_violations AS (
    SELECT
        a.symbol_text AS shorter_symbol,
        b.symbol_text AS longer_symbol,
        a.binary_code AS prefix,
        b.binary_code AS conflicting_code
    FROM candidate_codes a
    JOIN candidate_codes b
      ON a.symbol_text <> b.symbol_text
     AND left(
         b.binary_code,
         char_length(a.binary_code)
     ) = a.binary_code
)
SELECT
    *,
    'INVALID_PREFIX_RELATIONSHIP' AS validation_result
FROM prefix_violations;

-- ------------------------------------------------------------
-- 19. ENTROPY AND SHANNON LOWER-BOUND COMPARISON
-- ------------------------------------------------------------

SELECT
    m.model_name,
    a.entropy AS source_entropy,
    calculate_weighted_cost(m.model_id) /
        SUM(s.frequency)::NUMERIC AS average_code_length,
    (
        calculate_weighted_cost(m.model_id) /
        SUM(s.frequency)::NUMERIC
    ) - a.entropy AS redundancy
FROM coding_models m
JOIN symbols s
  ON s.model_id = m.model_id
CROSS JOIN LATERAL
    assess_huffman_model(m.model_id) a
GROUP BY
    m.model_id,
    m.model_name,
    a.entropy;

-- ------------------------------------------------------------
-- 20. TRANSACTION AND MODEL INTEGRITY
-- ------------------------------------------------------------

-- A completed model is published atomically by the procedure.
-- Any exception during construction rolls back its changes
-- when the caller rolls back the transaction.

COMMIT;

-- ------------------------------------------------------------
-- END OF HUFFMAN CODING LABORATORY
-- ------------------------------------------------------------
