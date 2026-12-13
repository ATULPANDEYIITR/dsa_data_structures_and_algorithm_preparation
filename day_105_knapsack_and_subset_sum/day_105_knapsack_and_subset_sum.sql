/*
 * KNAPSACK AND SUBSET SUM TOOLKIT
 * PostgreSQL implementation.
 *
 * Algorithms:
 * 1. 0/1 Knapsack
 * 2. Subset Sum
 * 3. Equal Partition
 * 4. Minimum Subset Sum Difference
 * 5. Target Sum
 *
 * All input arrays use PostgreSQL integer arrays.
 * Results use JSONB for structured output.
 */

CREATE SCHEMA IF NOT EXISTS dp_toolkit;

-- Validate non-negative integer arrays.
CREATE OR REPLACE FUNCTION dp_toolkit.validate_numbers(
    p_numbers INTEGER[]
)
RETURNS BOOLEAN
LANGUAGE plpgsql
IMMUTABLE
AS $$
BEGIN
    IF p_numbers IS NULL THEN
        RAISE EXCEPTION 'Input array cannot be NULL.';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM unnest(p_numbers) AS item
        WHERE item IS NULL OR item < 0
    ) THEN
        RAISE EXCEPTION
            'Array elements must be non-negative integers.';
    END IF;

    RETURN TRUE;
END;
$$;


-- 1. 0/1 Knapsack
CREATE OR REPLACE FUNCTION dp_toolkit.knapsack_01(
    p_weights INTEGER[],
    p_values BIGINT[],
    p_capacity INTEGER
)
RETURNS JSONB
LANGUAGE plpgsql
AS $$
DECLARE
    n INTEGER;
    i INTEGER;
    c INTEGER;
    w INTEGER;
    candidate BIGINT;
    dp BIGINT[];
    decisions BOOLEAN[][];
    selected_indices INTEGER[] := ARRAY[]::INTEGER[];
    selected_weights INTEGER[] := ARRAY[]::INTEGER[];
    selected_values BIGINT[] := ARRAY[]::BIGINT[];
    remaining INTEGER;
    total_weight BIGINT := 0;
BEGIN
    PERFORM dp_toolkit.validate_numbers(p_weights);

    IF p_values IS NULL THEN
        RAISE EXCEPTION 'Values array cannot be NULL.';
    END IF;

    IF array_ndims(p_weights) > 1
       OR array_ndims(p_values) > 1 THEN
        RAISE EXCEPTION 'Only one-dimensional arrays are supported.';
    END IF;

    IF cardinality(p_weights) <> cardinality(p_values) THEN
        RAISE EXCEPTION
            'Weights and values must have equal lengths.';
    END IF;

    IF p_capacity IS NULL OR p_capacity < 0
       OR p_capacity > 100000 THEN
        RAISE EXCEPTION
            'Capacity must be between 0 and 100000.';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM unnest(p_values) AS v
        WHERE v IS NULL OR v < 0
    ) THEN
        RAISE EXCEPTION
            'Values must be non-negative.';
    END IF;

    n := cardinality(p_weights);

    dp := array_fill(0::BIGINT, ARRAY[p_capacity + 1]);

    decisions := array_fill(
        FALSE,
        ARRAY[n, p_capacity + 1]
    );

    FOR i IN 1..n LOOP
        w := p_weights[i];

        FOR c IN REVERSE p_capacity..w LOOP
            candidate := dp[c - w + 1] + p_values[i];

            IF candidate > dp[c + 1] THEN
                dp[c + 1] := candidate;
                decisions[i][c + 1] := TRUE;
            END IF;
        END LOOP;
    END LOOP;

    remaining := p_capacity;

    FOR i IN REVERSE n..1 LOOP
        IF decisions[i][remaining + 1] THEN
            selected_indices :=
                array_prepend(i, selected_indices);

            selected_weights :=
                array_prepend(
                    p_weights[i],
                    selected_weights
                );

            selected_values :=
                array_prepend(
                    p_values[i],
                    selected_values
                );

            total_weight := total_weight + p_weights[i];
            remaining := remaining - p_weights[i];
        END IF;
    END LOOP;

    RETURN jsonb_build_object(
        'maximum_value', dp[p_capacity + 1],
        'selected_indices', to_jsonb(selected_indices),
        'selected_weights', to_jsonb(selected_weights),
        'selected_values', to_jsonb(selected_values),
        'total_weight', total_weight
    );
END;
$$;


-- 2. Subset Sum
CREATE OR REPLACE FUNCTION dp_toolkit.subset_sum(
    p_numbers INTEGER[],
    p_target INTEGER
)
RETURNS JSONB
LANGUAGE plpgsql
AS $$
DECLARE
    n INTEGER;
    i INTEGER;
    current_sum INTEGER;
    reachable BOOLEAN[];
    parent_sum INTEGER[];
    parent_index INTEGER[];
    selected_indices INTEGER[] := ARRAY[]::INTEGER[];
    selected_values INTEGER[] := ARRAY[]::INTEGER[];
    total BIGINT;
BEGIN
    PERFORM dp_toolkit.validate_numbers(p_numbers);

    IF p_target IS NULL OR p_target < 0
       OR p_target > 100000 THEN
        RAISE EXCEPTION
            'Target must be between 0 and 100000.';
    END IF;

    n := cardinality(p_numbers);

    SELECT COALESCE(SUM(x), 0)
    INTO total
    FROM unnest(p_numbers) AS x;

    IF total < p_target THEN
        RETURN jsonb_build_object(
            'exists', FALSE,
            'selected_indices', '[]'::JSONB
        );
    END IF;

    reachable := array_fill(
        FALSE, ARRAY[p_target + 1]
    );

    parent_sum := array_fill(
        -1, ARRAY[p_target + 1]
    );

    parent_index := array_fill(
        -1, ARRAY[p_target + 1]
    );

    reachable[1] := TRUE;

    FOR i IN 1..n LOOP
        FOR current_sum IN REVERSE p_target..p_numbers[i] LOOP
            IF NOT reachable[current_sum + 1]
               AND reachable[current_sum - p_numbers[i] + 1] THEN

                reachable[current_sum + 1] := TRUE;
                parent_sum[current_sum + 1] :=
                    current_sum - p_numbers[i];

                parent_index[current_sum + 1] := i;
            END IF;
        END LOOP;
    END LOOP;

    IF NOT reachable[p_target + 1] THEN
        RETURN jsonb_build_object(
            'exists', FALSE,
            'selected_indices', '[]'::JSONB
        );
    END IF;

    current_sum := p_target;

    WHILE current_sum > 0 LOOP
        i := parent_index[current_sum + 1];

        IF i < 1 THEN
            RAISE EXCEPTION
                'Subset reconstruction failed.';
        END IF;

        selected_indices :=
            array_prepend(i, selected_indices);

        selected_values :=
            array_prepend(p_numbers[i], selected_values);

        current_sum := parent_sum[current_sum + 1];
    END LOOP;

    RETURN jsonb_build_object(
        'exists', TRUE,
        'selected_indices', to_jsonb(selected_indices),
        'selected_values', to_jsonb(selected_values),
        'sum', p_target
    );
END;
$$;


-- 3. Equal Partition
CREATE OR REPLACE FUNCTION dp_toolkit.equal_partition(
    p_numbers INTEGER[]
)
RETURNS JSONB
LANGUAGE plpgsql
AS $$
DECLARE
    total BIGINT;
    result JSONB;
    indices INTEGER[];
    first_partition INTEGER[] := ARRAY[]::INTEGER[];
    second_partition INTEGER[] := ARRAY[]::INTEGER[];
    i INTEGER;
BEGIN
    PERFORM dp_toolkit.validate_numbers(p_numbers);

    SELECT COALESCE(SUM(x), 0)
    INTO total
    FROM unnest(p_numbers) AS x;

    IF total % 2 <> 0 THEN
        RETURN jsonb_build_object(
            'can_partition', FALSE,
            'partition', NULL
        );
    END IF;

    IF total / 2 > 100000 THEN
        RAISE EXCEPTION
            'Partition target exceeds supported capacity.';
    END IF;

    result := dp_toolkit.subset_sum(
        p_numbers,
        (total / 2)::INTEGER
    );

    IF NOT (result->>'exists')::BOOLEAN THEN
        RETURN jsonb_build_object(
            'can_partition', FALSE,
            'partition', NULL
        );
    END IF;

    SELECT ARRAY(
        SELECT jsonb_array_elements_text(
            result->'selected_indices'
        )::INTEGER
    )
    INTO indices;

    FOR i IN 1..cardinality(p_numbers) LOOP
        IF i = ANY(indices) THEN
            first_partition :=
                array_append(first_partition, p_numbers[i]);
        ELSE
            second_partition :=
                array_append(second_partition, p_numbers[i]);
        END IF;
    END LOOP;

    RETURN jsonb_build_object(
        'can_partition', TRUE,
        'partition', jsonb_build_array(
            to_jsonb(first_partition),
            to_jsonb(second_partition)
        )
    );
END;
$$;


-- 4. Minimum Subset Sum Difference
CREATE OR REPLACE FUNCTION dp_toolkit.minimum_subset_difference(
    p_numbers INTEGER[]
)
RETURNS JSONB
LANGUAGE plpgsql
AS $$
DECLARE
    total BIGINT;
    half INTEGER;
    reachable BOOLEAN[];
    number INTEGER;
    current_sum INTEGER;
    best INTEGER := 0;
BEGIN
    PERFORM dp_toolkit.validate_numbers(p_numbers);

    SELECT COALESCE(SUM(x), 0)
    INTO total
    FROM unnest(p_numbers) AS x;

    half := (total / 2)::INTEGER;

    IF half > 100000 THEN
        RAISE EXCEPTION
            'DP target exceeds supported capacity.';
    END IF;

    reachable := array_fill(
        FALSE, ARRAY[half + 1]
    );

    reachable[1] := TRUE;

    FOREACH number IN ARRAY p_numbers LOOP
        FOR current_sum IN REVERSE half..number LOOP
            IF reachable[current_sum - number + 1] THEN
                reachable[current_sum + 1] := TRUE;
            END IF;
        END LOOP;
    END LOOP;

    FOR current_sum IN REVERSE half..0 LOOP
        IF reachable[current_sum + 1] THEN
            best := current_sum;
            EXIT;
        END IF;
    END LOOP;

    RETURN jsonb_build_object(
        'minimum_difference', total - 2 * best,
        'subset_sum', best
    );
END;
$$;


-- 5. Target Sum
CREATE OR REPLACE FUNCTION dp_toolkit.target_sum(
    p_numbers INTEGER[],
    p_target BIGINT
)
RETURNS JSONB
LANGUAGE plpgsql
AS $$
DECLARE
    total BIGINT;
    required BIGINT;
    number INTEGER;
    current_sum INTEGER;
    dp NUMERIC[];
BEGIN
    PERFORM dp_toolkit.validate_numbers(p_numbers);

    IF p_target IS NULL THEN
        RAISE EXCEPTION 'Target cannot be NULL.';
    END IF;

    SELECT COALESCE(SUM(x), 0)
    INTO total
    FROM unnest(p_numbers) AS x;

    IF p_target < -total OR p_target > total THEN
        RETURN jsonb_build_object('ways', 0);
    END IF;

    IF (total + p_target) % 2 <> 0 THEN
        RETURN jsonb_build_object('ways', 0);
    END IF;

    required := (total + p_target) / 2;

    IF required > 100000 THEN
        RAISE EXCEPTION
            'Target DP capacity exceeds supported limit.';
    END IF;

    dp := array_fill(
        0::NUMERIC,
        ARRAY[required::INTEGER + 1]
    );

    dp[1] := 1;

    FOREACH number IN ARRAY p_numbers LOOP
        FOR current_sum IN
            REVERSE required::INTEGER..number
        LOOP
            dp[current_sum + 1] :=
                dp[current_sum + 1] +
                dp[current_sum - number + 1];
        END LOOP;
    END LOOP;

    RETURN jsonb_build_object(
        'ways', dp[required::INTEGER + 1]
    );
END;
$$;


-- Example execution

SELECT dp_toolkit.knapsack_01(
    ARRAY[1, 3, 4, 5],
    ARRAY[1, 4, 5, 7]::BIGINT[],
    7
);

SELECT dp_toolkit.subset_sum(
    ARRAY[3, 34, 4, 12, 5, 2],
    9
);

SELECT dp_toolkit.equal_partition(
    ARRAY[1, 5, 11, 5]
);

SELECT dp_toolkit.minimum_subset_difference(
    ARRAY[1, 6, 11, 5]
);

SELECT dp_toolkit.target_sum(
    ARRAY[1, 1, 1, 1, 1],
    3
);
