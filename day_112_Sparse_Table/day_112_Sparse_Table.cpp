#include <algorithm>
#include <iostream>
#include <stdexcept>
#include <vector>
using namespace std;
// Sparse Table for static RMQ. Compile: g++ -std=c++17 -O2 day_112_Sparse_Table.cpp
class SparseTable{
    int n;vector<int> lg;vector<vector<long long>> st;
public:
    explicit SparseTable(const vector<long long>&a):n((int)a.size()),lg(n+1,0){
        for(int i=2;i<=n;i++)lg[i]=lg[i/2]+1;
        if(n)st.push_back(a);
        for(int k=1;(1<<k)<=n;k++){
            int span=1<<k,half=span/2;vector<long long> row;
            for(int i=0;i+span<=n;i++)row.push_back(min(st[k-1][i],st[k-1][i+half]));
            st.push_back(row);
        }
    }
    long long queryMin(int l,int r)const{
        if(l<0||l>r||r>=n)throw out_of_range("invalid query");
        int len=r-l+1,k=lg[len],span=1<<k;
        return min(st[k][l],st[k][r-span+1]);
    }
};
int main(){SparseTable s({7,2,3,0,5,10,3,12,18});if(s.queryMin(0,4)!=0||s.queryMin(1,6)!=0||s.queryMin(5,7)!=3||s.queryMin(8,8)!=18)return 1;cout<<"Minimum in [5,7]: "<<s.queryMin(5,7)<<"\\nAll Day 112 checks passed.\\n";}
