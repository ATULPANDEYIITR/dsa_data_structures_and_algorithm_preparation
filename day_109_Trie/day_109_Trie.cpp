#include <iostream>
#include <map>
#include <string>
#include <vector>
using namespace std;
// Day 109: Trie. Compile: g++ -std=c++17 -O2 day_109_Trie.cpp
struct Node { map<char, Node> child; bool terminal=false; };
class Trie {
    Node root;
    bool prune(Node& node,const string& word,size_t i) {
        if(i==word.size()) node.terminal=false;
        else {
            char ch=word[i]; auto it=node.child.find(ch);
            if(it==node.child.end()) return false;
            if(prune(it->second,word,i+1)) node.child.erase(it);
        }
        return !node.terminal && node.child.empty();
    }
    void collect(const Node& node,const string& prefix,vector<string>& out,size_t limit) const {
        if(out.size()>=limit) return;
        if(node.terminal) out.push_back(prefix);
        for(const auto& [ch,next]:node.child) {
            collect(next,prefix+ch,out,limit);
            if(out.size()>=limit) break;
        }
    }
public:
    void insert(const string& word) {
        Node* node=&root;
        for(char ch:word) node=&node->child[ch];
        node->terminal=true;
    }
    bool search(const string& word) const {
        const Node* node=&root;
        for(char ch:word) { auto it=node->child.find(ch); if(it==node->child.end()) return false; node=&it->second; }
        return node->terminal;
    }
    bool startsWith(const string& prefix) const {
        const Node* node=&root;
        for(char ch:prefix) { auto it=node->child.find(ch); if(it==node->child.end()) return false; node=&it->second; }
        return true;
    }
    bool erase(const string& word) { if(!search(word)) return false; prune(root,word,0); return true; }
    vector<string> autocomplete(const string& prefix,size_t limit=10) const {
        const Node* node=&root;
        for(char ch:prefix) { auto it=node->child.find(ch); if(it==node->child.end()) return {}; node=&it->second; }
        vector<string> out; collect(*node,prefix,out,limit); return out;
    }
};
int main() {
    Trie t; for(string w:{"car","card","care","careful","cat","dog"}) t.insert(w);
    if(!t.search("car")||t.search("ca")||!t.startsWith("ca")||!t.erase("care")||t.search("care")||!t.search("careful")) return 1;
    for(const auto& w:t.autocomplete("ca",5)) cout<<w<<" ";
    cout<<"\\nAll Day 109 checks passed.\\n";
}
