-- Fenwick Tree in PostgreSQL. All positions are 1-based.
CREATE OR REPLACE FUNCTION fenwick_update(t BIGINT[],n INTEGER,pos INTEGER,delta BIGINT)
RETURNS BIGINT[] LANGUAGE plpgsql IMMUTABLE AS $$
DECLARE i INTEGER;
BEGIN
 IF pos<1 OR pos>n THEN RAISE EXCEPTION 'position must be in 1..n'; END IF;
 i:=pos; WHILE i<=n LOOP t[i]:=t[i]+delta; i:=i+(i & -i); END LOOP;
 RETURN t;
END; $$;
CREATE OR REPLACE FUNCTION fenwick_build(values BIGINT[])
RETURNS BIGINT[] LANGUAGE plpgsql IMMUTABLE AS $$
DECLARE n INTEGER;i INTEGER;t BIGINT[];
BEGIN
 IF values IS NULL THEN RAISE EXCEPTION 'values cannot be NULL'; END IF;
 n:=COALESCE(array_length(values,1),0);IF n=0 THEN RETURN ARRAY[]::BIGINT[];END IF;
 t:=array_fill(0::BIGINT,ARRAY[n]);
 FOR i IN 1..n LOOP t:=fenwick_update(t,n,i,values[i]);END LOOP;
 RETURN t;
END; $$;
CREATE OR REPLACE FUNCTION fenwick_prefix_sum(t BIGINT[],n INTEGER,pos INTEGER)
RETURNS BIGINT LANGUAGE plpgsql IMMUTABLE AS $$
DECLARE i INTEGER;s BIGINT:=0;
BEGIN
 IF pos<0 OR pos>n THEN RAISE EXCEPTION 'prefix position must be in 0..n';END IF;
 i:=pos;WHILE i>0 LOOP s:=s+t[i];i:=i-(i & -i);END LOOP;RETURN s;
END; $$;
CREATE OR REPLACE FUNCTION fenwick_range_sum(t BIGINT[],n INTEGER,l INTEGER,r INTEGER)
RETURNS BIGINT LANGUAGE plpgsql IMMUTABLE AS $$
BEGIN
 IF l<1 OR l>r OR r>n THEN RAISE EXCEPTION 'invalid range';END IF;
 RETURN fenwick_prefix_sum(t,n,r)-fenwick_prefix_sum(t,n,l-1);
END; $$;
DO $$ DECLARE t BIGINT[];BEGIN
 t:=fenwick_build(ARRAY[2,1,5,3,4]::BIGINT[]);
 IF fenwick_prefix_sum(t,5,3)<>8 OR fenwick_range_sum(t,5,2,4)<>9 THEN RAISE EXCEPTION 'initial check failed';END IF;
 t:=fenwick_update(t,5,3,5);
 IF fenwick_range_sum(t,5,2,4)<>14 THEN RAISE EXCEPTION 'update check failed';END IF;
END; $$;
