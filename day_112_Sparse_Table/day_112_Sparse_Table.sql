-- Sparse Table for static range-minimum queries in PostgreSQL.
-- First array dimension is level; second dimension is the 1-based start position.
CREATE OR REPLACE FUNCTION sparse_table_build(values BIGINT[])
RETURNS BIGINT[][] LANGUAGE plpgsql IMMUTABLE AS $$
DECLARE n INTEGER;levels INTEGER;k INTEGER;span INTEGER;half_span INTEGER;i INTEGER;st BIGINT[][];
BEGIN
 IF values IS NULL THEN RAISE EXCEPTION 'values cannot be NULL';END IF;
 n:=COALESCE(array_length(values,1),0);IF n=0 THEN RETURN ARRAY[]::BIGINT[][];END IF;
 levels:=floor(ln(n::NUMERIC)/ln(2::NUMERIC))::INTEGER+1;
 st:=array_fill(0::BIGINT,ARRAY[levels,n]);
 FOR i IN 1..n LOOP st[1][i]:=values[i];END LOOP;
 FOR k IN 2..levels LOOP
   span:=2^(k-1);half_span:=span/2;
   FOR i IN 1..(n-span+1) LOOP st[k][i]:=LEAST(st[k-1][i],st[k-1][i+half_span]);END LOOP;
 END LOOP;
 RETURN st;
END;$$;
CREATE OR REPLACE FUNCTION sparse_table_min(st BIGINT[][],left_pos INTEGER,right_pos INTEGER)
RETURNS BIGINT LANGUAGE plpgsql IMMUTABLE AS $$
DECLARE n INTEGER;len INTEGER;k INTEGER;span INTEGER;
BEGIN
 n:=array_length(st,2);
 IF n IS NULL OR left_pos<1 OR left_pos>right_pos OR right_pos>n THEN RAISE EXCEPTION 'invalid 1-based query';END IF;
 len:=right_pos-left_pos+1;k:=floor(ln(len::NUMERIC)/ln(2::NUMERIC))::INTEGER+1;span:=2^(k-1);
 RETURN LEAST(st[k][left_pos],st[k][right_pos-span+1]);
END;$$;
DO $$ DECLARE st BIGINT[][];BEGIN
 st:=sparse_table_build(ARRAY[7,2,3,0,5,10,3,12,18]::BIGINT[]);
 IF sparse_table_min(st,1,5)<>0 OR sparse_table_min(st,6,8)<>3 OR sparse_table_min(st,9,9)<>18 THEN RAISE EXCEPTION 'RMQ validation failed';END IF;
END;$$;
