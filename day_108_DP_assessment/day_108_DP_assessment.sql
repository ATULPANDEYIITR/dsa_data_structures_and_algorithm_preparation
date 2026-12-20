-- Day 108: DP assessment in PostgreSQL.
CREATE OR REPLACE FUNCTION dp_min_coins(coins INTEGER[], amount INTEGER)
RETURNS INTEGER LANGUAGE plpgsql IMMUTABLE AS $$
DECLARE dp INTEGER[]; x INTEGER; i INTEGER; c INTEGER; best INTEGER; inf CONSTANT INTEGER := 2147483000;
BEGIN
    IF amount IS NULL OR amount<0 THEN RAISE EXCEPTION 'amount must be non-negative'; END IF;
    IF coins IS NULL THEN RAISE EXCEPTION 'coins cannot be NULL'; END IF;
    FOREACH c IN ARRAY coins LOOP IF c<=0 THEN RAISE EXCEPTION 'coins must be positive'; END IF; END LOOP;
    dp := array_fill(inf,ARRAY[amount+1]); dp[1]:=0;
    FOR x IN 1..amount LOOP
        FOR i IN 1..COALESCE(array_length(coins,1),0) LOOP
            c:=coins[i];
            IF c<=x THEN
                best:=dp[x-c+1];
                IF best<inf THEN dp[x+1]:=LEAST(dp[x+1],best+1); END IF;
            END IF;
        END LOOP;
    END LOOP;
    RETURN CASE WHEN dp[amount+1]=inf THEN -1 ELSE dp[amount+1] END;
END;
$$;
CREATE OR REPLACE FUNCTION dp_unique_paths(row_count INTEGER,column_count INTEGER)
RETURNS BIGINT LANGUAGE plpgsql IMMUTABLE AS $$
DECLARE dp BIGINT[]; r INTEGER; c INTEGER;
BEGIN
    IF row_count IS NULL OR column_count IS NULL OR row_count<0 OR column_count<0 THEN RAISE EXCEPTION 'invalid dimensions'; END IF;
    IF row_count=0 OR column_count=0 THEN RETURN 0; END IF;
    dp:=array_fill(1::BIGINT,ARRAY[column_count]);
    FOR r IN 2..row_count LOOP FOR c IN 2..column_count LOOP dp[c]:=dp[c]+dp[c-1]; END LOOP; END LOOP;
    RETURN dp[column_count];
END;
$$;
CREATE OR REPLACE FUNCTION dp_lcs_length(a TEXT,b TEXT)
RETURNS INTEGER LANGUAGE plpgsql IMMUTABLE AS $$
DECLARE m INTEGER; n INTEGER; dp INTEGER[][]; i INTEGER; j INTEGER;
BEGIN
    IF a IS NULL OR b IS NULL THEN RAISE EXCEPTION 'strings cannot be NULL'; END IF;
    m:=char_length(a); n:=char_length(b); dp:=array_fill(0,ARRAY[m+1,n+1]);
    FOR i IN 1..m LOOP FOR j IN 1..n LOOP
        IF substr(a,i,1)=substr(b,j,1) THEN dp[i+1][j+1]:=dp[i][j]+1;
        ELSE dp[i+1][j+1]:=GREATEST(dp[i][j+1],dp[i+1][j]); END IF;
    END LOOP; END LOOP;
    RETURN dp[m+1][n+1];
END;
$$;
SELECT dp_min_coins(ARRAY[1,3,4],6) AS minimum_coins; -- 2
SELECT dp_min_coins(ARRAY[2],3) AS unreachable_amount; -- -1
SELECT dp_unique_paths(3,7) AS grid_paths; -- 28
SELECT dp_lcs_length('ABCBDAB','BDCABA') AS lcs_length; -- 4
