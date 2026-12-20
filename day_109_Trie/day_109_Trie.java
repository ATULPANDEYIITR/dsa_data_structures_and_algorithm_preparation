import java.util.*;
// Day 109: Trie. Compile: javac day_109_Trie.java && java Main
class TrieNode {
    Map<Character, TrieNode> children = new TreeMap<>();
    boolean terminal = false;
}
class Trie {
    private final TrieNode root = new TrieNode();
    void insert(String word) {
        TrieNode node=root;
        for(char ch:word.toCharArray()) node=node.children.computeIfAbsent(ch,k->new TrieNode());
        node.terminal=true;
    }
    private TrieNode find(String text) {
        TrieNode node=root;
        for(char ch:text.toCharArray()) { node=node.children.get(ch); if(node==null) return null; }
        return node;
    }
    boolean search(String word) { TrieNode n=find(word); return n!=null&&n.terminal; }
    boolean startsWith(String prefix) { return find(prefix)!=null; }
    private boolean prune(TrieNode node,String word,int i) {
        if(i==word.length()) node.terminal=false;
        else {
            char ch=word.charAt(i); TrieNode child=node.children.get(ch);
            if(prune(child,word,i+1)) node.children.remove(ch);
        }
        return !node.terminal&&node.children.isEmpty();
    }
    boolean delete(String word) { if(!search(word)) return false; prune(root,word,0); return true; }
    private void collect(TrieNode node,String prefix,List<String> out,int limit) {
        if(out.size()>=limit) return;
        if(node.terminal) out.add(prefix);
        for(Map.Entry<Character,TrieNode> e:node.children.entrySet()) {
            collect(e.getValue(),prefix+e.getKey(),out,limit);
            if(out.size()>=limit) break;
        }
    }
    List<String> autocomplete(String prefix,int limit) {
        if(limit<0) throw new IllegalArgumentException("limit must be non-negative");
        TrieNode node=find(prefix); List<String> out=new ArrayList<>();
        if(node!=null&&limit>0) collect(node,prefix,out,limit);
        return out;
    }
}
class Main {
    public static void main(String[] args) {
        Trie t=new Trie(); for(String w:new String[]{"car","card","care","careful","cat","dog"}) t.insert(w);
        if(!t.search("car")||t.search("ca")||!t.startsWith("ca")||!t.delete("care")||t.search("care")||!t.search("careful"))
            throw new AssertionError("Trie test failed");
        System.out.println("Autocomplete: "+t.autocomplete("ca",5));
        System.out.println("All Day 109 checks passed.");
    }
}
