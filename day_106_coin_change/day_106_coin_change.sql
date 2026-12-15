/*
 * Coin Change using PostgreSQL.
 *
 * Calculates:
 * 1. Minimum coins.
 * 2. Number of unordered combinations.
 * 3. Number of ordered permutations.
 *
 * Uses arbitrary-precision NUMERIC for counting.
 */

DROP FUNCTION IF EXISTS coin_change_analysis(INTEGER[], INTEGER);

CREATE OR REPLACE FUNCTION coin_change_analysis(
    p_coins INTEGER[],
    p_target INTEGER
)
RETURNS TABLE (
    minimum_coins BIGINT,
    number_of_combinations NUMERIC,
    number_of_permutations NUMERIC
)
LANGUAGE plpgsql
AS $$
DECLARE
    dp_min BIGINT[];
    dp_comb NUMERIC[];
    dp_perm NUMERIC[];

    coin INTEGER;
    amount INTEGER;
    coin_count INTEGER;
    infinity_value BIGINT;
BEGIN
    -- Validate target.
    IF p_target IS NULL OR p_target < 0 OR p_target > 1000000 THEN
        RAISE EXCEPTION
            'Target must be between 0 and 1000000.';
    END IF;

    -- Validate denominations.
    IF p_coins IS NULL OR cardinality(p_coins) = 0 THEN
        RAISE EXCEPTION
            'At least one denomination is required.';
    END IF;

    IF array_position(p_coins, NULL) IS NOT NULL THEN
        RAISE EXCEPTION
            'NULL denominations are not allowed.';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM unnest(p_coins) AS c(value)
        WHERE value <= 0
    ) THEN
        RAISE EXCEPTION
            'Coin denominations must be positive.';
    END IF;

    IF (
        SELECT COUNT(*) <> COUNT(DISTINCT value)
        FROM unnest(p_coins) AS c(value)
    ) THEN
        RAISE EXCEPTION
            'Duplicate denominations are not allowed.';
    END IF;

    coin_count := cardinality(p_coins);
    infinity_value := p_target::BIGINT + 1;

    -- Initialize arrays.
    dp_min := array_fill(infinity_value, ARRAY[p_target + 1]);
    dp_comb := array_fill(0::NUMERIC, ARRAY[p_target + 1]);
    dp_perm := array_fill(0::NUMERIC, ARRAY[p_target + 1]);

    -- Index 1 represents amount zero.
    dp_min[1] := 0;
    dp_comb[1] := 1;
    dp_perm[1] := 1;

    -- Minimum coins: amount-first iteration.
    FOR amount IN 1..p_target LOOP
        FOREACH coin IN ARRAY p_coins LOOP
            IF coin <= amount THEN
                dp_min[amount + 1] := LEAST(
                    dp_min[amount + 1],
                    dp_min[amount - coin + 1] + 1
                );
            END IF;
        END LOOP;
    END LOOP;

    -- Combinations: coin-first iteration.
    FOR coin IN
        SELECT value
        FROM unnest(p_coins) AS c(value)
        ORDER BY value
    LOOP
        IF coin <= p_target THEN
            FOR amount IN coin..p_target LOOP
                dp_comb[amount + 1] :=
                    dp_comb[amount + 1] +
                    dp_comb[amount - coin + 1];
            END LOOP;
        END IF;
    END LOOP;

    -- Permutations: amount-first iteration.
    FOR amount IN 1..p_target LOOP
        FOREACH coin IN ARRAY p_coins LOOP
            IF coin <= amount THEN
                dp_perm[amount + 1] :=
                    dp_perm[amount + 1] +
                    dp_perm[amount - coin + 1];
            END IF;
        END LOOP;
    END LOOP;

    RETURN QUERY
    SELECT
        CASE
            WHEN dp_min[p_target + 1] = infinity_value THEN -1
            ELSE dp_min[p_target + 1]
        END,
        dp_comb[p_target + 1],
        dp_perm[p_target + 1];

END;
$$;

-- Example execution.
SELECT *
FROM coin_change_analysis(
    ARRAY[1, 2, 5],
    5
);

-- Additional edge-case examples:
-- SELECT * FROM coin_change_analysis(ARRAY[2, 4], 3);
-- SELECT * FROM coin_change_analysis(ARRAY[1, 3, 4], 6);
-- SELECT * FROM coin_change_analysis(ARRAY[2, 3, 7], 0);
