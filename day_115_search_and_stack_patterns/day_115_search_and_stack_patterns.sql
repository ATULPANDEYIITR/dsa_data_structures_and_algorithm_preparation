-- Day 115: PostgreSQL examples for binary search, monotonic stacks, and frequency ranking.
-- Lower-bound illustration: first zero-based position whose value is >= target.
WITH sorted_values AS (
    SELECT value,row_number() OVER(ORDER BY value,ordinality) AS position
    FROM unnest(ARRAY[1,2,2,4,7]::INTEGER[]) WITH ORDINALITY AS t(value,ordinality)
)
SELECT min(position)-1 AS lower_bound_zero_based
FROM sorted_values
WHERE value>=2;

-- Binary search on the answer: find the smallest rate whose total hours fit.
CREATE OR REPLACE FUNCTION minimum_processing_rate(piles INTEGER[],hours INTEGER)
RETURNS INTEGER LANGUAGE plpgsql IMMUTABLE AS $$
DECLARE lo INTEGER:=1;hi INTEGER;mid INTEGER;needed BIGINT;p INTEGER;
BEGIN
 IF hours<0 THEN RAISE EXCEPTION 'hours must be non-negative';END IF;
 IF COALESCE(array_length(piles,1),0)=0 THEN RETURN 0;END IF;
 FOREACH p IN ARRAY piles LOOP IF p<=0 THEN RAISE EXCEPTION 'piles must be positive';END IF;END LOOP;
 hi:=piles[1];FOREACH p IN ARRAY piles LOOP hi:=GREATEST(hi,p);END LOOP;
 IF hours<array_length(piles,1) THEN RETURN -1;END IF;
 WHILE lo<hi LOOP
   mid:=lo+(hi-lo)/2;needed:=0;
   FOREACH p IN ARRAY piles LOOP needed:=needed+(p::BIGINT+mid-1)/mid;END LOOP;
   IF needed<=hours THEN hi:=mid;ELSE lo:=mid+1;END IF;
 END LOOP;
 RETURN lo;
END;$$;
SELECT minimum_processing_rate(ARRAY[3,6,7,11],8) AS minimum_rate; -- 4

-- Monotonic-stack result using a lateral search: first strictly larger value to the right.
WITH sample_values AS (
    SELECT * FROM unnest(ARRAY[2,1,2,4,3]) WITH ORDINALITY AS t(value,pos)
)
SELECT a.pos,a.value,
       (SELECT b.value FROM sample_values b
        WHERE b.pos>a.pos AND b.value>a.value ORDER BY b.pos LIMIT 1) AS next_greater
FROM sample_values a ORDER BY a.pos;

-- Top-K frequent values with deterministic tie-breaking.
WITH frequency_values AS (
    SELECT unnest(ARRAY[1,1,1,2,2,3]) AS value
), frequencies AS (
    SELECT value,count(*) AS frequency FROM frequency_values GROUP BY value
)
SELECT value,frequency
FROM frequencies
ORDER BY frequency DESC,value ASC
LIMIT 2;
