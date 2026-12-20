#include <algorithm>
#include <iostream>
#include <numeric>
#include <stdexcept>
#include <vector>
using namespace std;
// Day 113: DSU and O(n log n) inversion counting using coordinate compression.
class DSU{
    vector<int> p,sz;int components;
public:
    explicit DSU(int n):p(n),sz(n,1),components(n){iota(p.begin(),p.end(),0);}
    int find(int x){if(x<0||x>=(int)p.size())throw out_of_range("vertex out of range");while(x!=p[x]){p[x]=p[p[x]];x=p[x];}return x;}
    bool unite(int a,int b){a=find(a);b=find(b);if(a==b)return false;if(sz[a]<sz[b])swap(a,b);p[b]=a;sz[a]+=sz[b];components--;return true;}
    bool connected(int a,int b){return find(a)==find(b);}int count()const{return components;}
};
class Fenwick{
    vector<int> bit;
public:
    explicit Fenwick(int n):bit(n+1,0){}
    void add(int i){for(;i<(int)bit.size();i+=i&-i)bit[i]++;}
    int prefix(int i)const{int s=0;for(;i>0;i-=i&-i)s+=bit[i];return s;}
};
long long countInversions(const vector<long long>& a){
    vector<long long> sorted=a;sort(sorted.begin(),sorted.end());
    sorted.erase(unique(sorted.begin(),sorted.end()),sorted.end());
    Fenwick bit((int)sorted.size());long long answer=0;
    for(int seen=0;seen<(int)a.size();seen++){
        int r=(int)(lower_bound(sorted.begin(),sorted.end(),a[seen])-sorted.begin())+1;
        answer+=seen-bit.prefix(r);bit.add(r);
    }
    return answer;
}
int main(){
    DSU d(5);d.unite(0,1);d.unite(1,2);
    if(!d.connected(0,2)||d.connected(0,4)||d.count()!=3)return 1;
    if(countInversions({2,4,1,3,5})!=3||countInversions({1,1,1})!=0)return 1;
    cout<<"Components: "<<d.count()<<" Inversions: "<<countInversions({2,4,1,3,5})<<"\nAll Day 113 checks passed.\n";
}
