-- Day 109: indexed dictionary operations as a relational prefix-search analogue.
-- Unlike the in-memory Trie implementations, this stores complete normalized words.
CREATE TABLE IF NOT EXISTS trie_dictionary (
    word TEXT PRIMARY KEY CHECK (word = lower(word)),
    inserted_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);
CREATE INDEX IF NOT EXISTS trie_dictionary_prefix_idx
    ON trie_dictionary (word text_pattern_ops);

CREATE OR REPLACE FUNCTION trie_insert(input_word TEXT)
RETURNS VOID LANGUAGE plpgsql AS $$
BEGIN
    IF input_word IS NULL THEN RAISE EXCEPTION 'word cannot be NULL'; END IF;
    INSERT INTO trie_dictionary(word) VALUES(lower(input_word))
    ON CONFLICT(word) DO NOTHING;
END;
$$;
CREATE OR REPLACE FUNCTION trie_search(input_word TEXT)
RETURNS BOOLEAN LANGUAGE sql STABLE AS $$
    SELECT EXISTS(SELECT 1 FROM trie_dictionary WHERE word=lower(input_word));
$$;
CREATE OR REPLACE FUNCTION trie_starts_with(input_prefix TEXT)
RETURNS BOOLEAN LANGUAGE sql STABLE AS $$
    SELECT EXISTS(SELECT 1 FROM trie_dictionary WHERE word LIKE lower(input_prefix)||'%');
$$;
CREATE OR REPLACE FUNCTION trie_autocomplete(input_prefix TEXT,result_limit INTEGER DEFAULT 10)
RETURNS TABLE(match_word TEXT) LANGUAGE plpgsql STABLE AS $$
BEGIN
    IF result_limit<0 THEN RAISE EXCEPTION 'result_limit must be non-negative'; END IF;
    RETURN QUERY SELECT word FROM trie_dictionary
        WHERE word LIKE lower(input_prefix)||'%' ORDER BY word LIMIT result_limit;
END;
$$;
SELECT trie_insert('car'); SELECT trie_insert('card'); SELECT trie_insert('care');
SELECT trie_insert('careful'); SELECT trie_insert('cat'); SELECT trie_insert('dog');
SELECT trie_search('car') AS exact_match;
SELECT trie_search('ca') AS prefix_is_not_a_word;
SELECT trie_starts_with('ca') AS prefix_exists;
SELECT * FROM trie_autocomplete('car',10);
-- Escape SQL LIKE wildcard characters in user-supplied prefixes at the application boundary.
