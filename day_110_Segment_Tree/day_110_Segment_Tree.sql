-- Day 110: Array-backed Segment Tree in PostgreSQL; array positions are 1-based.
CREATE OR REPLACE FUNCTION seg_build_node(a BIGINT[],t BIGINT[],p INTEGER,l INTEGER,r INTEGER)
RETURNS BIGINT[] LANGUAGE plpgsql IMMUTABLE AS $$
DECLARE m INTEGER;
BEGIN
 IF l=r THEN t[p]:=a[l]; RETURN t; END IF;
 m:=(l+r)/2;
 t:=seg_build_node(a,t,p*2,l,m);
 t:=seg_build_node(a,t,p*2+1,m+1,r);
 t[p]:=t[p*2]+t[p*2+1]; RETURN t;
END; $$;
CREATE OR REPLACE FUNCTION segment_tree_build(a BIGINT[])
RETURNS BIGINT[] LANGUAGE plpgsql IMMUTABLE AS $$
DECLARE n INTEGER; t BIGINT[];
BEGIN
 IF a IS NULL THEN RAISE EXCEPTION 'input array cannot be NULL'; END IF;
 n:=COALESCE(array_length(a,1),0); IF n=0 THEN RETURN ARRAY[]::BIGINT[]; END IF;
 t:=array_fill(0::BIGINT,ARRAY[4*n]); RETURN seg_build_node(a,t,1,1,n);
END; $$;
CREATE OR REPLACE FUNCTION seg_query_node(t BIGINT[],p INTEGER,l INTEGER,r INTEGER,ql INTEGER,qr INTEGER)
RETURNS BIGINT LANGUAGE plpgsql IMMUTABLE AS $$
DECLARE m INTEGER;
BEGIN
 IF ql<=l AND r<=qr THEN RETURN t[p]; END IF;
 IF r<ql OR qr<l THEN RETURN 0; END IF;
 m:=(l+r)/2;
 RETURN seg_query_node(t,p*2,l,m,ql,qr)+seg_query_node(t,p*2+1,m+1,r,ql,qr);
END; $$;
CREATE OR REPLACE FUNCTION segment_tree_query(t BIGINT[],n INTEGER,ql INTEGER,qr INTEGER)
RETURNS BIGINT LANGUAGE plpgsql IMMUTABLE AS $$
BEGIN
 IF n<=0 OR ql<1 OR ql>qr OR qr>n THEN RAISE EXCEPTION 'invalid 1-based inclusive query'; END IF;
 RETURN seg_query_node(t,1,1,n,ql,qr);
END; $$;
CREATE OR REPLACE FUNCTION seg_update_node(t BIGINT[],p INTEGER,l INTEGER,r INTEGER,i INTEGER,v BIGINT)
RETURNS BIGINT[] LANGUAGE plpgsql IMMUTABLE AS $$
DECLARE m INTEGER;
BEGIN
 IF l=r THEN t[p]:=v; RETURN t; END IF;
 m:=(l+r)/2;
 IF i<=m THEN t:=seg_update_node(t,p*2,l,m,i,v);
 ELSE t:=seg_update_node(t,p*2+1,m+1,r,i,v); END IF;
 t[p]:=t[p*2]+t[p*2+1]; RETURN t;
END; $$;
CREATE OR REPLACE FUNCTION segment_tree_update(t BIGINT[],n INTEGER,i INTEGER,v BIGINT)
RETURNS BIGINT[] LANGUAGE plpgsql IMMUTABLE AS $$
BEGIN
 IF n<=0 OR i<1 OR i>n THEN RAISE EXCEPTION 'invalid update position'; END IF;
 RETURN seg_update_node(t,1,1,n,i,v);
END; $$;
DO $$
DECLARE a BIGINT[]:=ARRAY[2,1,5,3,4,7]; t BIGINT[];
BEGIN
 t:=segment_tree_build(a);
 IF segment_tree_query(t,6,2,5)<>13 THEN RAISE EXCEPTION 'initial query failed'; END IF;
 t:=segment_tree_update(t,6,3,10);
 IF segment_tree_query(t,6,2,5)<>18 THEN RAISE EXCEPTION 'updated query failed'; END IF;
END; $$;
