"use strict";
// Day 109: Trie. Run: node day_109_Trie.js
class Node {
    constructor() { this.children = new Map(); this.terminal = false; }
}
class Trie {
    constructor() { this.root = new Node(); }
    insert(word) {
        let node = this.root;
        for (const ch of word) {
            if (!node.children.has(ch)) node.children.set(ch, new Node());
            node = node.children.get(ch);
        }
        node.terminal = true;
    }
    find(text) {
        let node = this.root;
        for (const ch of text) {
            if (!node.children.has(ch)) return null;
            node = node.children.get(ch);
        }
        return node;
    }
    search(word) { const n = this.find(word); return n !== null && n.terminal; }
    startsWith(prefix) { return this.find(prefix) !== null; }
    delete(word) {
        if (!this.search(word)) return false;
        const prune = (node, i) => {
            if (i === word.length) node.terminal = false;
            else {
                const ch = word[i], child = node.children.get(ch);
                if (prune(child, i + 1)) node.children.delete(ch);
            }
            return !node.terminal && node.children.size === 0;
        };
        prune(this.root, 0);
        return true;
    }
    autocomplete(prefix, limit = 10) {
        if (!Number.isInteger(limit) || limit < 0) throw new RangeError("invalid limit");
        const start = this.find(prefix), result = [];
        if (!start || !limit) return result;
        const visit = (node, word) => {
            if (result.length >= limit) return;
            if (node.terminal) result.push(word);
            for (const ch of [...node.children.keys()].sort()) {
                visit(node.children.get(ch), word + ch);
                if (result.length >= limit) break;
            }
        };
        visit(start, prefix);
        return result;
    }
}
const trie = new Trie();
["car","card","care","careful","cat","dog"].forEach(w => trie.insert(w));
console.assert(trie.search("car") && !trie.search("ca"));
console.assert(trie.startsWith("ca") && !trie.startsWith("z"));
console.assert(JSON.stringify(trie.autocomplete("car")) === JSON.stringify(["car","card","care","careful"]));
console.assert(trie.delete("care") && !trie.search("care") && trie.search("careful"));
console.log("Autocomplete:", trie.autocomplete("ca", 5));
console.log("All Day 109 checks passed.");
