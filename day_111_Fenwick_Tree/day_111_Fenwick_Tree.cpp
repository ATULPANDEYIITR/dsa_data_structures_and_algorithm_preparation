#include <iostream>
#include <stdexcept>
#include <vector>
using namespace std;
// Fenwick Tree; compile: g++ -std=c++17 -O2 day_111_Fenwick_Tree.cpp
class FenwickTree{
    int n;vector<long long> bit;
public:
    explicit FenwickTree(const vector<long long>&a):n((int)a.size()),bit(n+1,0){for(int i=1;i<=n;i++)add(i,a[i-1]);}
    void add(int i,long long d){if(i<1||i>n)throw out_of_range("index must be in 1..n");for(;i<=n;i+=i&-i)bit[i]+=d;}
    long long prefixSum(int i)const{if(i<0||i>n)throw out_of_range("prefix index must be in 0..n");long long s=0;for(;i;i-=i&-i)s+=bit[i];return s;}
    long long rangeSum(int l,int r)const{if(l<1||l>r||r>n)throw out_of_range("invalid range");return prefixSum(r)-prefixSum(l-1);}
};
int main(){FenwickTree b({2,1,5,3,4});if(b.prefixSum(3)!=8||b.rangeSum(2,4)!=9)return 1;b.add(3,5);if(b.rangeSum(2,4)!=14||b.prefixSum(5)!=20)return 1;cout<<"Updated range [2,4]: "<<b.rangeSum(2,4)<<"\nAll Day 111 checks passed.\n";}
