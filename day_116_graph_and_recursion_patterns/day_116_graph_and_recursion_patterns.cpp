#include <algorithm>
#include <iostream>
#include <queue>
#include <stdexcept>
#include <vector>
using namespace std;
// Day 116: BFS, DFS, Kahn topological sort and backtracking subsets.
using Graph=vector<vector<int>>;
void validate(const Graph&g){for(const auto&row:g)for(int v:row)if(v<0||v>=(int)g.size())throw invalid_argument("invalid edge");}
vector<int> bfs(const Graph&g,int s){validate(g);if(s<0||s>=(int)g.size())throw out_of_range("start");vector<int>d(g.size(),-1);queue<int>q;d[s]=0;q.push(s);while(!q.empty()){int u=q.front();q.pop();for(int v:g[u])if(d[v]==-1){d[v]=d[u]+1;q.push(v);}}return d;}
vector<int> dfs(const Graph&g,int s){validate(g);if(s<0||s>=(int)g.size())throw out_of_range("start");vector<int>seen(g.size()),out,st={s};while(!st.empty()){int u=st.back();st.pop_back();if(seen[u])continue;seen[u]=1;out.push_back(u);for(auto it=g[u].rbegin();it!=g[u].rend();++it)if(!seen[*it])st.push_back(*it);}return out;}
vector<int> topo(const Graph&g){validate(g);vector<int>deg(g.size(),0);for(auto&r:g)for(int v:r)deg[v]++;queue<int>q;for(int i=0;i<(int)g.size();i++)if(!deg[i])q.push(i);vector<int>out;while(!q.empty()){int u=q.front();q.pop();out.push_back(u);for(int v:g[u])if(--deg[v]==0)q.push(v);}if(out.size()!=g.size())throw invalid_argument("directed cycle");return out;}
void genSubsets(const vector<int>&a,int i,vector<int>&cur,vector<vector<int>>&out){if(i==(int)a.size()){out.push_back(cur);return;}genSubsets(a,i+1,cur,out);cur.push_back(a[i]);genSubsets(a,i+1,cur,out);cur.pop_back();}
int main(){Graph g={{1,2},{0,3},{0,3},{1,2,4},{3},{}};if(bfs(g,0)!=vector<int>({0,1,1,2,3,-1}))return 1;Graph dag={{1,2},{3},{3},{}};auto order=topo(dag);vector<int>pos(4);for(int i=0;i<4;i++)pos[order[i]]=i;for(int u=0;u<4;u++)for(int v:dag[u])if(pos[u]>=pos[v])return 1;vector<vector<int>>out;vector<int>cur;genSubsets({1,2,3},0,cur,out);if(out.size()!=8)return 1;bool caught=false;try{topo({{1},{0}});}catch(const exception&){caught=true;}if(!caught)return 1;cout<<"BFS distances:";for(int x:bfs(g,0))cout<<" "<<x;cout<<"\\nSubsets: "<<out.size()<<"\\nAll Day 116 checks passed.\\n";}
