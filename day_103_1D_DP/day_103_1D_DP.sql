/*
    1D Dynamic Programming Practice
    PostgreSQL 14+

    Problems:
    1. Fibonacci
    2. Climbing Stairs
    3. House Robber
    4. Maximum Non-Adjacent Sum

    All calculations use NUMERIC to avoid BIGINT overflow.
*/

CREATE SCHEMA IF NOT EXISTS dp_practice;

-- Fibonacci using iterative dynamic programming.
CREATE OR REPLACE FUNCTION dp_practice.fibonacci(p_n INTEGER)
RETURNS NUMERIC
LANGUAGE plpgsql
IMMUTABLE
STRICT
PARALLEL SAFE
AS $$
DECLARE
    v_previous NUMERIC := 0;
    v_current NUMERIC := 1;
    v_next NUMERIC;
    v_i INTEGER;
BEGIN
    IF p_n < 0 THEN
        RAISE EXCEPTION 'n cannot be negative.';
    END IF;

    IF p_n > 100000 THEN
        RAISE EXCEPTION 'n exceeds the supported limit.';
    END IF;

    FOR v_i IN 1..p_n LOOP
        v_next := v_previous + v_current;
        v_previous := v_current;
        v_current := v_next;
    END LOOP;

    RETURN v_previous;
END;
$$;


-- Number of ways to climb stairs using 1 or 2 steps.
CREATE OR REPLACE FUNCTION dp_practice.climbing_stairs(p_n INTEGER)
RETURNS NUMERIC
LANGUAGE plpgsql
IMMUTABLE
STRICT
PARALLEL SAFE
AS $$
DECLARE
    v_previous NUMERIC := 1;
    v_current NUMERIC := 1;
    v_next NUMERIC;
    v_i INTEGER;
BEGIN
    IF p_n < 0 THEN
        RAISE EXCEPTION 'Number of stairs cannot be negative.';
    END IF;

    IF p_n > 100000 THEN
        RAISE EXCEPTION 'Number of stairs exceeds the supported limit.';
    END IF;

    IF p_n <= 1 THEN
        RETURN 1;
    END IF;

    FOR v_i IN 2..p_n LOOP
        v_next := v_previous + v_current;
        v_previous := v_current;
        v_current := v_next;
    END LOOP;

    RETURN v_current;
END;
$$;


-- Maximum sum of non-adjacent array elements.
-- Empty selection is permitted.
CREATE OR REPLACE FUNCTION dp_practice.maximum_non_adjacent_sum(
    p_numbers NUMERIC[]
)
RETURNS NUMERIC
LANGUAGE plpgsql
IMMUTABLE
PARALLEL SAFE
AS $$
DECLARE
    v_previous_two NUMERIC := 0;
    v_previous_one NUMERIC := 0;
    v_current NUMERIC;
    v_value NUMERIC;
    v_index INTEGER;
BEGIN
    IF p_numbers IS NULL THEN
        RAISE EXCEPTION 'Input array cannot be NULL.';
    END IF;

    IF COALESCE(array_length(p_numbers, 1), 0) > 1000000 THEN
        RAISE EXCEPTION 'Array exceeds the supported size.';
    END IF;

    FOREACH v_value IN ARRAY p_numbers LOOP
        IF v_value IS NULL THEN
            RAISE EXCEPTION 'Array cannot contain NULL elements.';
        END IF;

        v_current := GREATEST(
            v_previous_one,
            v_previous_two + v_value
        );

        v_previous_two := v_previous_one;
        v_previous_one := v_current;
    END LOOP;

    RETURN v_previous_one;
END;
$$;


-- House Robber: maximum money without robbing adjacent houses.
-- Negative house values are invalid.
CREATE OR REPLACE FUNCTION dp_practice.house_robber(
    p_houses NUMERIC[]
)
RETURNS NUMERIC
LANGUAGE plpgsql
IMMUTABLE
PARALLEL SAFE
AS $$
DECLARE
    v_value NUMERIC;
BEGIN
    IF p_houses IS NULL THEN
        RAISE EXCEPTION 'House array cannot be NULL.';
    END IF;

    IF COALESCE(array_length(p_houses, 1), 0) > 1000000 THEN
        RAISE EXCEPTION 'House array exceeds the supported size.';
    END IF;

    FOREACH v_value IN ARRAY p_houses LOOP
        IF v_value IS NULL THEN
            RAISE EXCEPTION 'House values cannot contain NULL.';
        END IF;

        IF v_value < 0 THEN
            RAISE EXCEPTION 'House values cannot be negative.';
        END IF;
    END LOOP;

    RETURN dp_practice.maximum_non_adjacent_sum(p_houses);
END;
$$;


-- Built-in verification.
DO $$
BEGIN
    ASSERT dp_practice.fibonacci(0) = 0;
    ASSERT dp_practice.fibonacci(1) = 1;
    ASSERT dp_practice.fibonacci(7) = 13;

    ASSERT dp_practice.climbing_stairs(0) = 1;
    ASSERT dp_practice.climbing_stairs(3) = 3;
    ASSERT dp_practice.climbing_stairs(5) = 8;

    ASSERT dp_practice.maximum_non_adjacent_sum(
        ARRAY[2, 7, 9, 3, 1]::NUMERIC[]
    ) = 12;

    ASSERT dp_practice.maximum_non_adjacent_sum(
        ARRAY[3, 2, 5, 10, 7]::NUMERIC[]
    ) = 15;

    ASSERT dp_practice.maximum_non_adjacent_sum(
        ARRAY[-5, -2, -8]::NUMERIC[]
    ) = 0;

    ASSERT dp_practice.maximum_non_adjacent_sum(
        ARRAY[]::NUMERIC[]
    ) = 0;

    ASSERT dp_practice.house_robber(
        ARRAY[1, 2, 3, 1]::NUMERIC[]
    ) = 4;

    ASSERT dp_practice.house_robber(
        ARRAY[2, 7, 9, 3, 1]::NUMERIC[]
    ) = 12;

    RAISE NOTICE 'All PostgreSQL DP tests passed.';
END;
$$;


-- Demonstration queries.
SELECT dp_practice.fibonacci(10) AS fibonacci_10;

SELECT dp_practice.climbing_stairs(5) AS climbing_stairs_5;

SELECT dp_practice.house_robber(
    ARRAY[2, 7, 9, 3, 1]::NUMERIC[]
) AS maximum_house_robber_profit;

SELECT dp_practice.maximum_non_adjacent_sum(
    ARRAY[3, 2, 5, 10, 7]::NUMERIC[]
) AS maximum_non_adjacent_sum;
