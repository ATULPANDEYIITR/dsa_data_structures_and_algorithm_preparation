-- ============================================================
-- Sequence Dynamic Programming
-- PostgreSQL implementation
-- Algorithms:
-- 1. Longest Common Subsequence
-- 2. Longest Increasing Subsequence
-- ============================================================

DROP FUNCTION IF EXISTS sequence_lcs(BIGINT[], BIGINT[]);
DROP FUNCTION IF EXISTS sequence_lis(BIGINT[]);

-- ------------------------------------------------------------
-- Longest Common Subsequence
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION sequence_lcs(
    first_seq BIGINT[],
    second_seq BIGINT[]
)
RETURNS TABLE (
    lcs_length INTEGER,
    lcs_sequence BIGINT[]
)
LANGUAGE plpgsql
IMMUTABLE
AS $$
DECLARE
    m INTEGER;
    n INTEGER;
    dp INTEGER[][];
    i INTEGER;
    j INTEGER;
    result BIGINT[] := ARRAY[]::BIGINT[];
BEGIN
    IF first_seq IS NULL OR second_seq IS NULL THEN
        RAISE EXCEPTION 'Input sequences cannot be NULL';
    END IF;

    m := COALESCE(array_length(first_seq, 1), 0);
    n := COALESCE(array_length(second_seq, 1), 0);

    IF m > 5000 OR n > 5000 THEN
        RAISE EXCEPTION 'Sequence length must not exceed 5000';
    END IF;

    dp := array_fill(0, ARRAY[m + 1, n + 1]);

    -- Build the DP table.
    FOR i IN 1..m LOOP
        FOR j IN 1..n LOOP
            IF first_seq[i] = second_seq[j] THEN
                dp[i + 1][j + 1] :=
                    dp[i][j] + 1;
            ELSE
                dp[i + 1][j + 1] :=
                    GREATEST(
                        dp[i][j + 1],
                        dp[i + 1][j]
                    );
            END IF;
        END LOOP;
    END LOOP;

    -- Reconstruct an optimal subsequence.
    i := m;
    j := n;

    WHILE i > 0 AND j > 0 LOOP
        IF first_seq[i] = second_seq[j] THEN
            result := array_append(result, first_seq[i]);
            i := i - 1;
            j := j - 1;
        ELSIF dp[i][j + 1] >= dp[i + 1][j] THEN
            i := i - 1;
        ELSE
            j := j - 1;
        END IF;
    END LOOP;

    SELECT ARRAY(
        SELECT element
        FROM unnest(result) WITH ORDINALITY AS t(element, position)
        ORDER BY position DESC
    )
    INTO result;

    lcs_length := dp[m + 1][n + 1];
    lcs_sequence := result;

    RETURN NEXT;
END;
$$;


-- ------------------------------------------------------------
-- Longest Increasing Subsequence
-- Strictly increasing subsequence using O(n log n).
-- ------------------------------------------------------------

CREATE OR REPLACE FUNCTION sequence_lis(
    input_seq BIGINT[]
)
RETURNS TABLE (
    lis_length INTEGER,
    lis_sequence BIGINT[]
)
LANGUAGE plpgsql
IMMUTABLE
AS $$
DECLARE
    n INTEGER;
    tails BIGINT[] := ARRAY[]::BIGINT[];
    tail_indices INTEGER[] := ARRAY[]::INTEGER[];
    previous INTEGER[];
    result BIGINT[] := ARRAY[]::BIGINT[];

    i INTEGER;
    left_pos INTEGER;
    right_pos INTEGER;
    mid INTEGER;
    position INTEGER;
    index_value INTEGER;
    current_length INTEGER := 0;
BEGIN
    IF input_seq IS NULL THEN
        RAISE EXCEPTION 'Input sequence cannot be NULL';
    END IF;

    n := COALESCE(array_length(input_seq, 1), 0);

    IF n > 5000 THEN
        RAISE EXCEPTION 'Sequence length must not exceed 5000';
    END IF;

    IF n = 0 THEN
        lis_length := 0;
        lis_sequence := ARRAY[]::BIGINT[];
        RETURN NEXT;
        RETURN;
    END IF;

    previous := array_fill(-1, ARRAY[n]);

    FOR i IN 1..n LOOP
        left_pos := 1;
        right_pos := current_length;

        -- Find the first tail >= current value.
        WHILE left_pos <= right_pos LOOP
            mid := left_pos + (right_pos - left_pos) / 2;

            IF tails[mid] < input_seq[i] THEN
                left_pos := mid + 1;
            ELSE
                right_pos := mid - 1;
            END IF;
        END LOOP;

        position := left_pos;

        IF position > 1 THEN
            previous[i] := tail_indices[position - 1];
        END IF;

        IF position > current_length THEN
            tails := array_append(tails, input_seq[i]);
            tail_indices := array_append(tail_indices, i);
            current_length := current_length + 1;
        ELSE
            tails[position] := input_seq[i];
            tail_indices[position] := i;
        END IF;
    END LOOP;

    -- Reconstruct LIS through predecessor indices.
    index_value := tail_indices[current_length];

    WHILE index_value <> -1 LOOP
        result := array_append(result, input_seq[index_value]);
        index_value := previous[index_value];
    END LOOP;

    SELECT ARRAY(
        SELECT element
        FROM unnest(result) WITH ORDINALITY AS t(element, position)
        ORDER BY position DESC
    )
    INTO result;

    lis_length := current_length;
    lis_sequence := result;

    RETURN NEXT;
END;
$$;


-- ------------------------------------------------------------
-- Example execution
-- ------------------------------------------------------------

DO $$
DECLARE
    first_sequence BIGINT[] := ARRAY[10, 9, 2, 5, 3, 7, 101, 18];
    second_sequence BIGINT[] := ARRAY[2, 5, 7, 18, 101];
    lcs_result RECORD;
    lis_result RECORD;
BEGIN
    SELECT * INTO lcs_result
    FROM sequence_lcs(first_sequence, second_sequence);

    RAISE NOTICE 'LCS Length: %', lcs_result.lcs_length;
    RAISE NOTICE 'LCS Sequence: %', lcs_result.lcs_sequence;

    SELECT * INTO lis_result
    FROM sequence_lis(first_sequence);

    RAISE NOTICE 'LIS Length: %', lis_result.lis_length;
    RAISE NOTICE 'LIS Sequence: %', lis_result.lis_sequence;
END;
$$;

-- Direct function calls:
-- SELECT * FROM sequence_lcs(
--     ARRAY[1, 2, 3, 4]::BIGINT[],
--     ARRAY[2, 4, 3]::BIGINT[]
-- );
--
-- SELECT * FROM sequence_lis(
--     ARRAY[10, 9, 2, 5, 3, 7, 101, 18]::BIGINT[]
-- );
