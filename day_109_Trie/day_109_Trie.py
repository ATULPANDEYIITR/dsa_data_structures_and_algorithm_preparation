#!/usr/bin/env python3
"""Day 109: Trie - insert, exact search, prefix search, delete and autocomplete."""
class Node:
    def __init__(self):
        self.children = {}
        self.terminal = False

class Trie:
    def __init__(self): self.root = Node()

    def insert(self, word):
        node = self.root
        for ch in word:
            node = node.children.setdefault(ch, Node())
        node.terminal = True

    def _find(self, text):
        node = self.root
        for ch in text:
            if ch not in node.children: return None
            node = node.children[ch]
        return node

    def search(self, word):
        node = self._find(word)
        return node is not None and node.terminal

    def starts_with(self, prefix): return self._find(prefix) is not None

    def delete(self, word):
        if not self.search(word): return False
        def prune(node, i):
            if i == len(word):
                node.terminal = False
            else:
                ch = word[i]
                if prune(node.children[ch], i + 1): del node.children[ch]
            return not node.terminal and not node.children
        prune(self.root, 0)
        return True

    def autocomplete(self, prefix, limit=10):
        if limit < 0: raise ValueError("limit must be non-negative")
        node = self._find(prefix)
        if node is None or limit == 0: return []
        output = []
        def visit(current, text):
            if len(output) >= limit: return
            if current.terminal: output.append(text)
            for ch in sorted(current.children):
                visit(current.children[ch], text + ch)
                if len(output) >= limit: break
        visit(node, prefix)
        return output

def main():
    trie = Trie()
    for word in ("car", "card", "care", "careful", "cat", "dog"): trie.insert(word)
    assert trie.search("car") and not trie.search("ca")
    assert trie.starts_with("ca") and not trie.starts_with("z")
    assert trie.autocomplete("car") == ["car", "card", "care", "careful"]
    assert trie.delete("care") and not trie.search("care") and trie.search("careful")
    assert not trie.delete("missing")
    print("Autocomplete:", trie.autocomplete("ca", 5))
    print("All Day 109 checks passed.")

if __name__ == "__main__": main()
