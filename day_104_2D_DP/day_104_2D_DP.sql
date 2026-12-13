-- ============================================================
-- 2D DYNAMIC PROGRAMMING TOOLKIT
-- PostgreSQL implementation
--
-- Supported operations:
-- UNIQUE_PATHS
-- MIN_PATH_COST
-- MAX_COLLECTION
--
-- Movement: Right and Down.
-- Uses NUMERIC to prevent integer overflow.
-- ============================================================

CREATE OR REPLACE FUNCTION grid_dynamic_programming(
    p_mode TEXT,
    p_grid BIGINT[][]
)
RETURNS NUMERIC
LANGUAGE plpgsql
IMMUTABLE
STRICT
AS $$
DECLARE
    v_rows INTEGER;
    v_cols INTEGER;

    v_row INTEGER;
    v_col INTEGER;

    v_current NUMERIC;
    v_previous NUMERIC;

    v_dp NUMERIC[];

BEGIN
    -- Validate operation.
    IF p_mode NOT IN (
        'UNIQUE_PATHS',
        'MIN_PATH_COST',
        'MAX_COLLECTION'
    ) THEN
        RAISE EXCEPTION
            'Unsupported operation: %', p_mode;
    END IF;

    -- Validate array dimensions.
    IF array_ndims(p_grid) <> 2 THEN
        RAISE EXCEPTION
            'Grid must be a two-dimensional array.';
    END IF;

    v_rows := array_length(p_grid, 1);
    v_cols := array_length(p_grid, 2);

    IF v_rows IS NULL OR v_cols IS NULL
       OR v_rows <= 0 OR v_cols <= 0 THEN
        RAISE EXCEPTION
            'Grid must not be empty.';
    END IF;

    IF v_rows::BIGINT * v_cols::BIGINT > 1000000 THEN
        RAISE EXCEPTION
            'Grid exceeds maximum supported size.';
    END IF;

    IF array_position(p_grid, NULL) IS NOT NULL THEN
        RAISE EXCEPTION
            'Grid cannot contain NULL values.';
    END IF;

    -- Validate binary obstacle matrix.
    IF p_mode = 'UNIQUE_PATHS' THEN
        FOR v_row IN
            array_lower(p_grid, 1)..array_upper(p_grid, 1)
        LOOP
            FOR v_col IN
                array_lower(p_grid, 2)..array_upper(p_grid, 2)
            LOOP
                IF p_grid[v_row][v_col] NOT IN (0, 1) THEN
                    RAISE EXCEPTION
                        'Unique paths accepts only 0 and 1.';
                END IF;
            END LOOP;
        END LOOP;
    END IF;

    -- Initialize one-dimensional DP array.
    v_dp := array_fill(
        0::NUMERIC,
        ARRAY[v_cols]
    );

    IF p_mode = 'UNIQUE_PATHS' THEN
        v_dp[1] := 1;

        FOR v_row IN
            array_lower(p_grid, 1)..array_upper(p_grid, 1)
        LOOP
            FOR v_col IN
                array_lower(p_grid, 2)..array_upper(p_grid, 2)
            LOOP
                IF p_grid[v_row][v_col] = 1 THEN
                    v_dp[v_col - array_lower(p_grid, 2) + 1] := 0;

                ELSIF v_col > array_lower(p_grid, 2) THEN
                    v_dp[v_col - array_lower(p_grid, 2) + 1] :=
                        v_dp[v_col - array_lower(p_grid, 2) + 1]
                        +
                        v_dp[v_col - array_lower(p_grid, 2)];
                END IF;
            END LOOP;
        END LOOP;

    ELSIF p_mode = 'MIN_PATH_COST' THEN

        FOR v_row IN
            array_lower(p_grid, 1)..array_upper(p_grid, 1)
        LOOP
            FOR v_col IN
                array_lower(p_grid, 2)..array_upper(p_grid, 2)
            LOOP
                v_current := p_grid[v_row][v_col];
                v_col := v_col;

                IF v_row = array_lower(p_grid, 1)
                   AND v_col = array_lower(p_grid, 2) THEN

                    v_dp[1] := v_current;

                ELSIF v_row = array_lower(p_grid, 1) THEN

                    v_dp[v_col - array_lower(p_grid, 2) + 1] :=
                        v_dp[v_col - array_lower(p_grid, 2)]
                        + v_current;

                ELSIF v_col = array_lower(p_grid, 2) THEN

                    v_dp[1] := v_dp[1] + v_current;

                ELSE
                    v_col := v_col;

                    v_previous := LEAST(
                        v_dp[v_col - array_lower(p_grid, 2) + 1],
                        v_dp[v_col - array_lower(p_grid, 2)]
                    );

                    v_dp[v_col - array_lower(p_grid, 2) + 1] :=
                        v_previous + v_current;
                END IF;
            END LOOP;
        END LOOP;

    ELSE

        FOR v_row IN
            array_lower(p_grid, 1)..array_upper(p_grid, 1)
        LOOP
            FOR v_col IN
                array_lower(p_grid, 2)..array_upper(p_grid, 2)
            LOOP
                v_current := p_grid[v_row][v_col];

                IF v_row = array_lower(p_grid, 1)
                   AND v_col = array_lower(p_grid, 2) THEN

                    v_dp[1] := v_current;

                ELSIF v_row = array_lower(p_grid, 1) THEN

                    v_dp[v_col - array_lower(p_grid, 2) + 1] :=
                        v_dp[v_col - array_lower(p_grid, 2)]
                        + v_current;

                ELSIF v_col = array_lower(p_grid, 2) THEN

                    v_dp[1] := v_dp[1] + v_current;

                ELSE
                    v_previous := GREATEST(
                        v_dp[v_col - array_lower(p_grid, 2) + 1],
                        v_dp[v_col - array_lower(p_grid, 2)]
                    );

                    v_dp[v_col - array_lower(p_grid, 2) + 1] :=
                        v_previous + v_current;
                END IF;
            END LOOP;
        END LOOP;

    END IF;

    RETURN v_dp[v_cols];
END;
$$;


-- ============================================================
-- TEST 1: UNIQUE PATHS
-- 0 = available cell
-- 1 = blocked cell
-- Expected result: 2
-- ============================================================

SELECT grid_dynamic_programming(
    'UNIQUE_PATHS',
    ARRAY[
        [0, 0, 0],
        [0, 1, 0],
        [0, 0, 0]
    ]::BIGINT[][]
) AS unique_paths;


-- ============================================================
-- TEST 2: MINIMUM PATH COST
-- Expected result: 7
-- ============================================================

SELECT grid_dynamic_programming(
    'MIN_PATH_COST',
    ARRAY[
        [1, 3, 1],
        [1, 5, 1],
        [4, 2, 1]
    ]::BIGINT[][]
) AS minimum_path_cost;


-- ============================================================
-- TEST 3: MAXIMUM COLLECTION
-- Expected result: 12
-- ============================================================

SELECT grid_dynamic_programming(
    'MAX_COLLECTION',
    ARRAY[
        [1, 2, 3],
        [4, 5, 6],
        [7, 8, 9]
    ]::BIGINT[][]
) AS maximum_collection;


-- ============================================================
-- TEST 4: NEGATIVE VALUES
-- Expected result: -3
-- ============================================================

SELECT grid_dynamic_programming(
    'MAX_COLLECTION',
    ARRAY[
        [-5, -2],
        [-3, -4]
    ]::BIGINT[][]
) AS negative_collection;


-- ============================================================
-- TEST 5: SINGLE CELL
-- Expected result: 1
-- ============================================================

SELECT grid_dynamic_programming(
    'UNIQUE_PATHS',
    ARRAY[
        [0]
    ]::BIGINT[][]
) AS single_cell_paths;
