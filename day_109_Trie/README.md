# Trie

## 1. Learning objective

A Trie (prefix tree) stores words by sharing their common prefixes. It is useful when a workload contains many exact-word checks and prefix queries, such as dictionary lookup and autocomplete.

## 2. Node model

Each node contains a character-to-child mapping and a terminal flag. A node may be both a complete word and a prefix of a longer word. For example, inserting car and care makes the node after r terminal while retaining a child for e.

## 3. Operations

| Operation | Expected time | Explanation |
|---|---:|---|
| Insert | O(L) | Follow or create one edge per character |
| Exact search | O(L) | Check the complete path and terminal flag |
| Prefix search | O(L) | Check that every prefix edge exists |
| Delete | O(L) | Unmark the word and prune unused nodes |
| Autocomplete | O(L + output) | Reach the prefix node and enumerate matches |

L is the number of characters. Memory depends on the number of distinct prefix nodes. The code uses maps, so it is not restricted to lowercase English letters.

## 4. Correctness points

- A prefix is not necessarily a stored word.
- Removing a shorter word must preserve nodes used by longer words.
- Repeated insertion must not create duplicate results.
- The root represents the empty prefix.
- Autocomplete has a limit to avoid producing an unbounded response.

## 5. Run

- Python: python day_109_Trie.py
- JavaScript: node day_109_Trie.js
- C++17: g++ -std=c++17 -O2 day_109_Trie.cpp -o trie && ./trie
- Java 17: javac day_109_Trie.java && java Main
- PostgreSQL: psql -d your_database -f day_109_Trie.sql

The SQL file implements the same dictionary operations with a normalized word table and an index suited to prefix lookups. It is a relational database analogue, not an in-memory pointer Trie. Escape LIKE wildcard characters when prefixes come from untrusted input.

## 6. Practice extensions

Add wildcard search where a dot matches one character, count words below a node, and compare a Trie with a hash set when prefix queries are frequent.
